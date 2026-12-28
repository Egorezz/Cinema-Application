import { HttpError, type Logger } from "../_shared/http.ts";
import type {
  TmdbGenre,
  TmdbMovie,
  TmdbSeason,
  TmdbTv,
} from "../_shared/tmdb.ts";
import type { EpisodeRow, SeasonRow, TitleRow } from "./store.ts";

export type ImportInput = { tmdbId: number; type: "movie" | "series" };

export type SeasonPlan = { rows: SeasonRow[]; fetchSeasonNumbers: number[] };

const maxInt = 2147483647;
const maxSmallint = 32767;
const datePattern = /^\d{4}-\d{2}-\d{2}$/;

const statusMap: Record<string, string> = {
  "Rumored": "rumored",
  "Planned": "planned",
  "Pilot": "pilot",
  "In Production": "in_production",
  "Post Production": "post_production",
  "Released": "released",
  "Returning Series": "returning",
  "Ended": "ended",
  "Canceled": "canceled",
};

function isIntIn(value: unknown, min: number, max: number): value is number {
  return Number.isInteger(value) && (value as number) >= min &&
    (value as number) <= max;
}

function trimmedOrNull(value: unknown): string | null {
  if (typeof value !== "string") return null;
  const trimmed = value.trim();
  return trimmed === "" ? null : trimmed;
}

function pathOrNull(value: unknown): string | null {
  return typeof value === "string" && value !== "" ? value : null;
}

function dateOrNull(value: unknown): string | null {
  return typeof value === "string" && datePattern.test(value) ? value : null;
}

function yearOf(date: string | null): number | null {
  if (date === null || !datePattern.test(date)) return null;
  const year = Number(date.slice(0, 4));
  return year >= 1888 && year <= 2100 ? year : null;
}

function ratingOf(
  voteAverage: number | null,
  voteCount: number | null,
): number | null {
  if (voteCount === null || !(voteCount > 0)) return null;
  if (
    voteAverage === null || !Number.isFinite(voteAverage) || voteAverage < 0 ||
    voteAverage > 10
  ) {
    return null;
  }
  return Math.round(voteAverage * 10) / 10;
}

function titleOf(name: string, originalName: string | null): string {
  const title = trimmedOrNull(name) ?? trimmedOrNull(originalName);
  if (title === null) {
    throw new HttpError(502, "upstream_failed", { reason: "empty_title" });
  }
  return title;
}

export function mapStatus(status: string | null): string | null {
  if (status === null) return null;
  return Object.hasOwn(statusMap, status) ? statusMap[status] : null;
}

export function parseInput(body: unknown): ImportInput {
  if (typeof body !== "object" || body === null || Array.isArray(body)) {
    throw new HttpError(400, "invalid_input");
  }
  const { tmdb_id: tmdbId, type } = body as Record<string, unknown>;
  if (!isIntIn(tmdbId, 1, maxInt)) throw new HttpError(400, "invalid_input");
  if (type !== "movie" && type !== "series") {
    throw new HttpError(400, "invalid_input");
  }
  return { tmdbId, type };
}

export function movieToTitleRow(movie: TmdbMovie): TitleRow {
  return {
    tmdb_id: movie.id,
    type: "movie",
    title: titleOf(movie.title, movie.original_title),
    original_title: trimmedOrNull(movie.original_title),
    overview: trimmedOrNull(movie.overview),
    poster_path: pathOrNull(movie.poster_path),
    backdrop_path: pathOrNull(movie.backdrop_path),
    year: yearOf(movie.release_date),
    rating: ratingOf(movie.vote_average, movie.vote_count),
    status: mapStatus(movie.status),
  };
}

export function tvToTitleRow(tv: TmdbTv): TitleRow {
  return {
    tmdb_id: tv.id,
    type: "series",
    title: titleOf(tv.name, tv.original_name),
    original_title: trimmedOrNull(tv.original_name),
    overview: trimmedOrNull(tv.overview),
    poster_path: pathOrNull(tv.poster_path),
    backdrop_path: pathOrNull(tv.backdrop_path),
    year: yearOf(tv.first_air_date),
    rating: ratingOf(tv.vote_average, tv.vote_count),
    status: mapStatus(tv.status),
  };
}

export function toSeasonPlan(tv: TmdbTv): SeasonPlan {
  const byNumber = new Map<number, { row: SeasonRow; fetch: boolean }>();
  for (const season of tv.seasons) {
    if (typeof season !== "object" || season === null) continue;
    const number = season.season_number;
    if (!isIntIn(number, 0, maxSmallint) || byNumber.has(number)) continue;
    byNumber.set(number, {
      row: {
        season_number: number,
        name: trimmedOrNull(season.name),
        poster_path: pathOrNull(season.poster_path),
      },
      fetch: isIntIn(season.episode_count, 1, Number.MAX_SAFE_INTEGER),
    });
  }
  const sorted = [...byNumber.values()].sort((a, b) =>
    a.row.season_number - b.row.season_number
  );
  return {
    rows: sorted.map((s) => s.row),
    fetchSeasonNumbers: sorted.filter((s) => s.fetch).map((s) =>
      s.row.season_number
    ),
  };
}

export function toEpisodeRows(season: TmdbSeason, log: Logger): EpisodeRow[] {
  const rows: EpisodeRow[] = [];
  const seen = new Set<number>();
  for (const episode of season.episodes) {
    const valid = typeof episode === "object" && episode !== null;
    const episodeNumber = valid ? episode.episode_number : null;
    if (
      !valid || !isIntIn(episode.episode_number, 1, maxSmallint) ||
      !isIntIn(episode.id, 1, maxInt)
    ) {
      log("episode_skipped", {
        season_number: season.season_number,
        episode_number: episodeNumber ?? null,
      });
      continue;
    }
    if (seen.has(episode.episode_number)) {
      log("duplicate_episode", {
        season_number: season.season_number,
        episode_number: episode.episode_number,
      });
      continue;
    }
    seen.add(episode.episode_number);
    rows.push({
      episode_number: episode.episode_number,
      name: trimmedOrNull(episode.name),
      overview: trimmedOrNull(episode.overview),
      air_date: dateOrNull(episode.air_date),
      still_path: pathOrNull(episode.still_path),
      runtime: isIntIn(episode.runtime, 1, maxSmallint)
        ? episode.runtime
        : null,
      tmdb_episode_id: episode.id,
    });
  }
  return rows;
}

export function splitGenreIds(
  genres: TmdbGenre[],
  known: Set<number>,
): { keep: number[]; unknown: number[] } {
  const keep: number[] = [];
  const unknown: number[] = [];
  const seen = new Set<number>();
  for (const genre of genres) {
    if (typeof genre !== "object" || genre === null) continue;
    const id = genre.id;
    if (!Number.isInteger(id) || seen.has(id)) continue;
    seen.add(id);
    (known.has(id) ? keep : unknown).push(id);
  }
  return { keep, unknown };
}
