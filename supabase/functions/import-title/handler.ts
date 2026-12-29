import { type CallerAuth, requireAdmin } from "../_shared/auth.ts";
import { handleOptions } from "../_shared/cors.ts";
import {
  errorResponse,
  HttpError,
  json,
  type Logger,
  StoreError,
} from "../_shared/http.ts";
import {
  TmdbClient,
  TmdbNotFoundError,
  type TmdbTv,
  TmdbUpstreamError,
} from "../_shared/tmdb.ts";
import {
  movieToTitleRow,
  parseInput,
  splitGenreIds,
  toEpisodeRows,
  toSeasonRows,
  tvToTitleRow,
} from "./mapping.ts";
import type { CatalogStore, EpisodeRow, SeasonRow } from "./store.ts";

export type ImportTitleDeps = {
  tmdbApiKey: string | undefined;
  fetchFn: typeof fetch;
  authFor: (authorization: string) => CallerAuth;
  storeFor: (authorization: string) => CatalogStore;
  log: Logger;
};

function mapError(error: unknown): unknown {
  if (error instanceof TmdbNotFoundError) {
    return new HttpError(404, "not_found", { reason: "tmdb_404" });
  }
  if (error instanceof TmdbUpstreamError) {
    return new HttpError(502, "upstream_failed", { reason: error.reason });
  }
  if (error instanceof StoreError) {
    return new HttpError(500, "internal_error", {
      operation: error.operation,
      pg_code: error.pgCode,
    });
  }
  return error;
}

type FetchedSeason = { row: SeasonRow; episodes: EpisodeRow[] };

async function fetchSeasons(
  tmdb: TmdbClient,
  tv: TmdbTv,
  log: Logger,
): Promise<{ seasons: FetchedSeason[]; skipped: number[] }> {
  const seasons: FetchedSeason[] = [];
  const skipped: number[] = [];
  for (const row of toSeasonRows(tv)) {
    try {
      const season = await tmdb.tvSeason(tv.id, row.season_number);
      seasons.push({ row, episodes: toEpisodeRows(season, log) });
    } catch (error) {
      if (
        !(error instanceof TmdbUpstreamError) || error.reason !== "season_404"
      ) {
        throw error;
      }
      log("season_skipped", {
        season_number: row.season_number,
        reason: error.reason,
      });
      skipped.push(row.season_number);
    }
  }
  return { seasons, skipped };
}

async function readBody(req: Request): Promise<unknown> {
  try {
    return await req.json();
  } catch {
    throw new HttpError(400, "invalid_input");
  }
}

export function createImportTitleHandler(
  deps: ImportTitleDeps,
): (req: Request) => Promise<Response> {
  return async (req) => {
    try {
      const preflight = handleOptions(req);
      if (preflight) return preflight;
      if (req.method !== "POST") {
        throw new HttpError(405, "method_not_allowed");
      }
      const authorization = await requireAdmin(req, deps.authFor);
      const input = parseInput(await readBody(req));
      if (!deps.tmdbApiKey) {
        throw new HttpError(500, "internal_error", {
          reason: "tmdb_api_key_missing",
        });
      }
      const tmdb = new TmdbClient(deps.tmdbApiKey, deps.fetchFn);
      const store = deps.storeFor(authorization);
      const { tmdbId, type } = input;

      const movie = type === "movie" ? await tmdb.movie(tmdbId) : null;
      const tv = type === "series" ? await tmdb.tv(tmdbId) : null;
      const titleRow = movie ? movieToTitleRow(movie) : tvToTitleRow(tv!);
      const genres = movie ? movie.genres : tv!.genres;
      const { seasons, skipped } = tv
        ? await fetchSeasons(tmdb, tv, deps.log)
        : { seasons: [], skipped: [] };

      const titleId = await store.upsertTitle(titleRow);

      const { keep, unknown } = splitGenreIds(
        genres,
        await store.knownGenreIds(),
      );
      if (unknown.length > 0) {
        deps.log("unknown_genre_ids", { tmdb_id: tmdbId, type, ids: unknown });
      }
      await store.setTitleGenres(titleId, keep);

      let episodes = 0;
      const seasonIds = await store.upsertSeasons(
        titleId,
        seasons.map((s) => s.row),
      );
      for (const season of seasons) {
        episodes += await store.upsertEpisodes(
          seasonIds.get(season.row.season_number)!,
          season.episodes,
        );
      }

      const data = {
        title_id: titleId,
        seasons: seasons.length,
        episodes,
        skipped_seasons: skipped,
      };
      deps.log("imported", { tmdb_id: tmdbId, type, ...data });
      return json({ data });
    } catch (error) {
      return errorResponse(mapError(error), deps.log);
    }
  };
}
