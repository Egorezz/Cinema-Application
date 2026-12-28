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
  TmdbUpstreamError,
} from "../_shared/tmdb.ts";
import {
  movieToTitleRow,
  parseInput,
  splitGenreIds,
  toEpisodeRows,
  toSeasonPlan,
  tvToTitleRow,
} from "./mapping.ts";
import type { CatalogStore } from "./store.ts";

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

      const titleId = await store.upsertTitle(titleRow);

      const { keep, unknown } = splitGenreIds(
        genres,
        await store.knownGenreIds(),
      );
      if (unknown.length > 0) {
        deps.log("unknown_genre_ids", { tmdb_id: tmdbId, type, ids: unknown });
      }
      await store.setTitleGenres(titleId, keep);

      let seasons = 0;
      let episodes = 0;
      if (tv) {
        const plan = toSeasonPlan(tv);
        const seasonIds = await store.upsertSeasons(titleId, plan.rows);
        seasons = plan.rows.length;
        for (const seasonNumber of plan.fetchSeasonNumbers) {
          const season = await tmdb.tvSeason(tmdbId, seasonNumber);
          episodes += await store.upsertEpisodes(
            seasonIds.get(seasonNumber)!,
            toEpisodeRows(season, deps.log),
          );
        }
      }

      deps.log("imported", {
        tmdb_id: tmdbId,
        type,
        title_id: titleId,
        seasons,
        episodes,
      });
      return json({ data: { title_id: titleId, seasons, episodes } });
    } catch (error) {
      return errorResponse(mapError(error), deps.log);
    }
  };
}
