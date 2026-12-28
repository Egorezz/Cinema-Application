export type TmdbGenre = { id: number; name: string };

export type TmdbMovie = {
  id: number;
  title: string;
  original_title: string | null;
  overview: string | null;
  poster_path: string | null;
  backdrop_path: string | null;
  release_date: string | null;
  genres: TmdbGenre[];
  vote_average: number | null;
  vote_count: number | null;
  status: string | null;
};

export type TmdbSeasonSummary = {
  season_number: number;
  name: string | null;
  poster_path: string | null;
  episode_count: number;
};

export type TmdbTv = {
  id: number;
  name: string;
  original_name: string | null;
  overview: string | null;
  poster_path: string | null;
  backdrop_path: string | null;
  first_air_date: string | null;
  genres: TmdbGenre[];
  vote_average: number | null;
  vote_count: number | null;
  status: string | null;
  seasons: TmdbSeasonSummary[];
};

export type TmdbEpisode = {
  id: number;
  episode_number: number;
  name: string | null;
  overview: string | null;
  air_date: string | null;
  still_path: string | null;
  runtime: number | null;
};

export type TmdbSeason = { season_number: number; episodes: TmdbEpisode[] };

export class TmdbNotFoundError extends Error {
  constructor() {
    super("tmdb_not_found");
    this.name = "TmdbNotFoundError";
  }
}

export class TmdbUpstreamError extends Error {
  constructor(readonly reason: string) {
    super(`tmdb_upstream_failed: ${reason}`);
    this.name = "TmdbUpstreamError";
  }
}

const baseUrl = "https://api.themoviedb.org/3";
const timeoutMs = 10_000;

type JsonObject = Record<string, unknown>;

function stringOrNull(value: unknown): string | null {
  return typeof value === "string" ? value : null;
}

function numberOrNull(value: unknown): number | null {
  return typeof value === "number" ? value : null;
}

function arrayOrEmpty<T>(value: unknown): T[] {
  return Array.isArray(value) ? (value as T[]) : [];
}

function invalidBody(): TmdbUpstreamError {
  return new TmdbUpstreamError("invalid_body");
}

export class TmdbClient {
  constructor(
    private readonly apiKey: string,
    private readonly fetchFn: typeof fetch,
  ) {}

  async movie(id: number): Promise<TmdbMovie> {
    const body = await this.get(`/movie/${id}`, "title");
    if (
      typeof body.id !== "number" || typeof body.title !== "string" ||
      !Array.isArray(body.genres)
    ) {
      throw invalidBody();
    }
    return {
      id: body.id,
      title: body.title,
      original_title: stringOrNull(body.original_title),
      overview: stringOrNull(body.overview),
      poster_path: stringOrNull(body.poster_path),
      backdrop_path: stringOrNull(body.backdrop_path),
      release_date: stringOrNull(body.release_date),
      genres: body.genres as TmdbGenre[],
      vote_average: numberOrNull(body.vote_average),
      vote_count: numberOrNull(body.vote_count),
      status: stringOrNull(body.status),
    };
  }

  async tv(id: number): Promise<TmdbTv> {
    const body = await this.get(`/tv/${id}`, "title");
    if (
      typeof body.id !== "number" || typeof body.name !== "string" ||
      !Array.isArray(body.genres) || !Array.isArray(body.seasons)
    ) {
      throw invalidBody();
    }
    return {
      id: body.id,
      name: body.name,
      original_name: stringOrNull(body.original_name),
      overview: stringOrNull(body.overview),
      poster_path: stringOrNull(body.poster_path),
      backdrop_path: stringOrNull(body.backdrop_path),
      first_air_date: stringOrNull(body.first_air_date),
      genres: body.genres as TmdbGenre[],
      vote_average: numberOrNull(body.vote_average),
      vote_count: numberOrNull(body.vote_count),
      status: stringOrNull(body.status),
      seasons: body.seasons as TmdbSeasonSummary[],
    };
  }

  async tvSeason(tvId: number, seasonNumber: number): Promise<TmdbSeason> {
    const body = await this.get(`/tv/${tvId}/season/${seasonNumber}`, "season");
    if (!Array.isArray(body.episodes)) throw invalidBody();
    return {
      season_number: seasonNumber,
      episodes: arrayOrEmpty<TmdbEpisode>(body.episodes),
    };
  }

  private async get(
    path: string,
    kind: "title" | "season",
  ): Promise<JsonObject> {
    const url = new URL(`${baseUrl}${path}`);
    url.searchParams.set("api_key", this.apiKey);
    url.searchParams.set("language", "ru-RU");
    const controller = new AbortController();
    const timer = setTimeout(() => controller.abort(), timeoutMs);
    try {
      let response: Response;
      try {
        response = await this.fetchFn(url.toString(), {
          signal: controller.signal,
        });
      } catch {
        throw new TmdbUpstreamError("network");
      }
      if (!response.ok) {
        await response.body?.cancel();
        if (response.status === 404) {
          throw kind === "title"
            ? new TmdbNotFoundError()
            : new TmdbUpstreamError("season_404");
        }
        throw new TmdbUpstreamError(`http_${response.status}`);
      }
      let text: string;
      try {
        text = await response.text();
      } catch {
        throw new TmdbUpstreamError("network");
      }
      let body: unknown;
      try {
        body = JSON.parse(text);
      } catch {
        throw invalidBody();
      }
      if (typeof body !== "object" || body === null || Array.isArray(body)) {
        throw invalidBody();
      }
      return body as JsonObject;
    } finally {
      clearTimeout(timer);
    }
  }
}
