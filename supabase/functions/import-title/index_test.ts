import { assert, assertEquals, assertFalse } from "jsr:@std/assert@1.0.13";
import type { CallerAuth } from "../_shared/auth.ts";
import { StoreError } from "../_shared/http.ts";
import { createImportTitleHandler } from "./handler.ts";
import type { CatalogStore, EpisodeRow, SeasonRow, TitleRow } from "./store.ts";
import {
  movieFixture,
  movieRoutes,
  seriesRoutes,
  type StubRoute,
  stubTmdbFetch,
  tvFixture,
} from "./test_fixtures.ts";

const migrationGenreIds = [
  28,
  12,
  16,
  35,
  80,
  99,
  18,
  10751,
  14,
  36,
  27,
  10402,
  9648,
  10749,
  878,
  10770,
  53,
  10752,
  37,
  10759,
  10762,
  10763,
  10764,
  10765,
  10766,
  10767,
  10768,
];

type StoredTitle = Record<string, unknown> & { id: number };
type StoredSeason = SeasonRow & { id: number; title_id: number };
type StoredEpisode = Omit<EpisodeRow, "tmdb_episode_id"> & {
  id: number;
  season_id: number;
  tmdb_episode_id: number | null;
};

class FakeCatalogStore implements CatalogStore {
  titles: StoredTitle[] = [];
  seasons: StoredSeason[] = [];
  episodes: StoredEpisode[] = [];
  titleGenres = new Map<number, Set<number>>();
  setTitleGenresCalls: { titleId: number; genreIds: number[] }[] = [];
  writes = 0;
  private nextId = 1;

  constructor(private readonly failOn?: keyof CatalogStore) {}

  private guard(operation: keyof CatalogStore): void {
    if (this.failOn === operation) throw new StoreError(operation, "XX000");
  }

  knownGenreIds(): Promise<Set<number>> {
    this.guard("knownGenreIds");
    return Promise.resolve(new Set(migrationGenreIds));
  }

  upsertTitle(row: TitleRow): Promise<number> {
    this.guard("upsertTitle");
    this.writes++;
    const existing = this.titles.find((t) =>
      t.type === row.type && t.tmdb_id === row.tmdb_id
    );
    if (existing) {
      Object.assign(existing, row);
      return Promise.resolve(existing.id);
    }
    const id = this.nextId++;
    this.titles.push({ id, is_published: false, tvmaze_id: null, ...row });
    return Promise.resolve(id);
  }

  setTitleGenres(titleId: number, genreIds: number[]): Promise<void> {
    this.guard("setTitleGenres");
    this.writes++;
    this.setTitleGenresCalls.push({ titleId, genreIds: [...genreIds] });
    this.titleGenres.set(titleId, new Set(genreIds));
    return Promise.resolve();
  }

  upsertSeasons(
    titleId: number,
    rows: SeasonRow[],
  ): Promise<Map<number, number>> {
    this.guard("upsertSeasons");
    this.writes++;
    const ids = new Map<number, number>();
    for (const row of rows) {
      let season = this.seasons.find((s) =>
        s.title_id === titleId && s.season_number === row.season_number
      );
      if (season) {
        Object.assign(season, row);
      } else {
        season = { id: this.nextId++, title_id: titleId, ...row };
        this.seasons.push(season);
      }
      ids.set(season.season_number, season.id);
    }
    return Promise.resolve(ids);
  }

  upsertEpisodes(seasonId: number, rows: EpisodeRow[]): Promise<number> {
    this.guard("upsertEpisodes");
    this.writes++;
    for (const row of rows) {
      const existing = this.episodes.find((e) =>
        e.season_id === seasonId && e.episode_number === row.episode_number
      );
      const clash = this.episodes.some((e) =>
        e !== existing && e.tmdb_episode_id === row.tmdb_episode_id
      );
      if (clash) throw new StoreError("upsertEpisodes", "23505");
      if (existing) {
        Object.assign(existing, row);
      } else {
        this.episodes.push({ id: this.nextId++, season_id: seasonId, ...row });
      }
    }
    return Promise.resolve(rows.length);
  }

  genreRowCount(): number {
    return [...this.titleGenres.values()].reduce((n, s) => n + s.size, 0);
  }

  episodeOf(seasonNumber: number, episodeNumber: number): StoredEpisode {
    const season = this.seasons.find((s) => s.season_number === seasonNumber)!;
    return this.episodes.find((e) =>
      e.season_id === season.id && e.episode_number === episodeNumber
    )!;
  }
}

class FakeCallerAuth implements CallerAuth {
  constructor(
    private readonly options: { hasUser: boolean; isAdmin: boolean | Error },
  ) {}

  hasUser(): Promise<boolean> {
    return Promise.resolve(this.options.hasUser);
  }

  isAdmin(): Promise<boolean> {
    if (this.options.isAdmin instanceof Error) {
      return Promise.reject(this.options.isAdmin);
    }
    return Promise.resolve(this.options.isAdmin);
  }
}

type LogEntry = { event: string; details: Record<string, unknown> };

function setup(options: {
  routes?: Record<string, StubRoute | "network">;
  store?: FakeCatalogStore;
  auth?: FakeCallerAuth;
  tmdbApiKey?: string | undefined;
} = {}) {
  const { fetchFn, calls } = stubTmdbFetch(options.routes ?? {});
  const store = options.store ?? new FakeCatalogStore();
  const auth = options.auth ??
    new FakeCallerAuth({ hasUser: true, isAdmin: true });
  const logs: LogEntry[] = [];
  const handler = createImportTitleHandler({
    tmdbApiKey: "tmdbApiKey" in options ? options.tmdbApiKey : "test-key",
    fetchFn,
    authFor: () => auth,
    storeFor: () => store,
    log: (event, details) => logs.push({ event, details }),
  });
  return { handler, calls, store, logs };
}

function post(
  body: unknown,
  headers: Record<string, string> = { Authorization: "Bearer admin.jwt" },
): Request {
  return new Request("http://localhost/import-title", {
    method: "POST",
    headers: { "Content-Type": "application/json", ...headers },
    body: typeof body === "string" ? body : JSON.stringify(body),
  });
}

const movieBody = { tmdb_id: 900001, type: "movie" };
const seriesBody = { tmdb_id: 900002, type: "series" };

async function expectError(
  response: Response,
  status: number,
  code: string,
): Promise<string> {
  const text = await response.text();
  assertEquals(response.status, status);
  assertEquals(text, JSON.stringify({ error: { code } }));
  return text;
}

Deno.test("TC301: imports a movie with mapped columns and one TMDB call", async () => {
  const { handler, calls, store } = setup({ routes: movieRoutes() });

  const response = await handler(post(movieBody));
  const text = await response.text();

  assertEquals(response.status, 200);
  const titleId = store.titles[0].id;
  assertEquals(JSON.parse(text), {
    data: { title_id: titleId, seasons: 0, episodes: 0, skipped_seasons: [] },
  });
  assertEquals(store.titles, [{
    id: titleId,
    is_published: false,
    tvmaze_id: null,
    tmdb_id: 900001,
    type: "movie",
    title: "Большой кролик",
    original_title: "Big Buck Bunny",
    overview: "Кролик отвечает хулиганам.",
    poster_path: "/poster.jpg",
    backdrop_path: "/backdrop.jpg",
    year: 2008,
    rating: 6.8,
    status: "released",
  }]);
  assertEquals(calls.length, 1);
  const url = new URL(calls[0]);
  assertEquals(url.pathname, "/3/movie/900001");
  assertEquals(url.searchParams.get("api_key"), "test-key");
  assertEquals(url.searchParams.get("language"), "ru-RU");
  assertFalse(text.includes("test-key"));
});

Deno.test("TC302: imports a series with deduped seasons and valid episodes", async () => {
  const { handler, calls, store, logs } = setup({ routes: seriesRoutes() });

  const response = await handler(post(seriesBody));

  assertEquals(response.status, 200);
  assertEquals(await response.json(), {
    data: {
      title_id: store.titles[0].id,
      seasons: 2,
      episodes: 3,
      skipped_seasons: [],
    },
  });
  assertEquals(store.titles[0].status, "returning");
  assertEquals(
    store.seasons.map((s) => [s.season_number, s.name]),
    [[0, "Спецвыпуски"], [1, "Сезон 1"]],
  );
  assertEquals(calls.map((c) => new URL(c).pathname), [
    "/3/tv/900002",
    "/3/tv/900002/season/0",
    "/3/tv/900002/season/1",
  ]);
  assertEquals(store.episodes.length, 3);
  assertEquals(store.episodeOf(0, 1).tmdb_episode_id, 910001);
  assertEquals(store.episodeOf(1, 1).tmdb_episode_id, 910101);
  const s1e2 = store.episodeOf(1, 2);
  assertEquals([s1e2.air_date, s1e2.runtime], [null, null]);
  assertEquals(
    logs.filter((l) => l.event === "episode_skipped").map((l) => l.details),
    [
      { season_number: 1, episode_number: 0 },
      { season_number: 1, episode_number: 3 },
    ],
  );
});

Deno.test("TC303: re-import updates rows without duplicates and keeps admin fields", async () => {
  const store = new FakeCatalogStore();
  await setup({ routes: seriesRoutes(), store }).handler(post(seriesBody));
  const title = store.titles[0];
  title.is_published = true;
  title.tvmaze_id = 77;
  Object.assign(store.episodeOf(1, 2), {
    name: "Episode 2",
    tmdb_episode_id: null,
  });
  const counts = () => [
    store.titles.length,
    store.seasons.length,
    store.episodes.length,
    store.genreRowCount(),
  ];
  const before = counts();

  const changed = seriesRoutes({
    "/3/tv/900002": {
      status: 200,
      body: { ...tvFixture, overview: "Новое описание." },
    },
  });
  const response = await setup({ routes: changed, store }).handler(
    post(seriesBody),
  );

  assertEquals(response.status, 200);
  assertEquals(counts(), before);
  assertEquals(title.overview, "Новое описание.");
  assertEquals([title.is_published, title.tvmaze_id], [true, 77]);
  const s1e2 = store.episodeOf(1, 2);
  assertEquals([s1e2.name, s1e2.tmdb_episode_id], [
    "Королевский тракт",
    910102,
  ]);

  const movieStore = new FakeCatalogStore();
  await setup({ routes: movieRoutes(), store: movieStore }).handler(
    post(movieBody),
  );
  await setup({ routes: movieRoutes(), store: movieStore }).handler(
    post(movieBody),
  );
  assertEquals(movieStore.titles.length, 1);
});

Deno.test("TC304: genres are deduped, unknown ids logged and dropped", async () => {
  const { handler, store, logs } = setup({ routes: movieRoutes() });

  const response = await handler(post(movieBody));

  assertEquals(response.status, 200);
  assertEquals(store.setTitleGenresCalls, [{
    titleId: store.titles[0].id,
    genreIds: [16, 35],
  }]);
  const unknownLog = logs.find((l) => l.event === "unknown_genre_ids");
  assertEquals(unknownLog?.details.ids, [999999]);

  const noGenres = setup({
    routes: movieRoutes({
      "/3/movie/900001": { status: 200, body: { ...movieFixture, genres: [] } },
    }),
  });
  assertEquals((await noGenres.handler(post(movieBody))).status, 200);
  assertEquals(noGenres.store.setTitleGenresCalls, [{
    titleId: noGenres.store.titles[0].id,
    genreIds: [],
  }]);
});

Deno.test("TC305: missing or invalid credentials give 401", async () => {
  const cases: {
    headers: Record<string, string>;
    auth: FakeCallerAuth;
  }[] = [
    { headers: {}, auth: new FakeCallerAuth({ hasUser: true, isAdmin: true }) },
    {
      headers: { Authorization: "Basic x" },
      auth: new FakeCallerAuth({ hasUser: true, isAdmin: true }),
    },
    {
      headers: { Authorization: "Bearer bad.jwt" },
      auth: new FakeCallerAuth({ hasUser: false, isAdmin: true }),
    },
  ];
  for (const { headers, auth } of cases) {
    const { handler, calls, store } = setup({ routes: movieRoutes(), auth });
    await expectError(
      await handler(post(movieBody, headers)),
      401,
      "unauthorized",
    );
    assertEquals(calls, []);
    assertEquals(store.writes, 0);
  }
});

Deno.test("TC306: a non-admin user gets 403", async () => {
  const { handler, calls, store } = setup({
    routes: movieRoutes(),
    auth: new FakeCallerAuth({ hasUser: true, isAdmin: false }),
  });

  await expectError(await handler(post(movieBody)), 403, "forbidden");
  assertEquals(calls, []);
  assertEquals(store.writes, 0);
});

Deno.test("TC307: invalid input gives 400 and a wrong method 405", async () => {
  const bodies: unknown[] = [
    "not json",
    {},
    { tmdb_id: "1399", type: "series" },
    { tmdb_id: 0, type: "movie" },
    { tmdb_id: 1.5, type: "movie" },
    { tmdb_id: 1, type: "tv" },
  ];
  for (const body of bodies) {
    const { handler, calls } = setup({ routes: movieRoutes() });
    await expectError(await handler(post(body)), 400, "invalid_input");
    assertEquals(calls, []);
  }

  const { handler, calls } = setup({ routes: movieRoutes() });
  const get = new Request("http://localhost/import-title", {
    method: "GET",
    headers: { Authorization: "Bearer admin.jwt" },
  });
  await expectError(await handler(get), 405, "method_not_allowed");
  assertEquals(calls, []);
});

Deno.test("TC308: upstream, store and config failures map to stable codes", async () => {
  const cases: {
    name: string;
    body: unknown;
    routes?: Record<string, StubRoute | "network">;
    store?: FakeCatalogStore;
    auth?: FakeCallerAuth;
    tmdbApiKey?: string | undefined;
    status: number;
    code: string;
    noTmdb?: boolean;
    noWrites?: boolean;
    log?: Record<string, unknown>;
  }[] = [
    {
      name: "movie 404",
      body: movieBody,
      routes: { "/3/movie/900001": { status: 404 } },
      status: 404,
      code: "not_found",
    },
    {
      name: "movie 500",
      body: movieBody,
      routes: { "/3/movie/900001": { status: 500 } },
      status: 502,
      code: "upstream_failed",
    },
    {
      name: "network",
      body: movieBody,
      routes: { "/3/movie/900001": "network" },
      status: 502,
      code: "upstream_failed",
    },
    {
      name: "invalid json",
      body: movieBody,
      routes: { "/3/movie/900001": { status: 200, raw: "<html>not json" } },
      status: 502,
      code: "upstream_failed",
    },
    {
      name: "empty title",
      body: movieBody,
      routes: {
        "/3/movie/900001": {
          status: 200,
          body: { ...movieFixture, title: "  ", original_title: "" },
        },
      },
      status: 502,
      code: "upstream_failed",
      noWrites: true,
      log: { reason: "empty_title" },
    },
    {
      name: "later season 500",
      body: seriesBody,
      routes: seriesRoutes({ "/3/tv/900002/season/1": { status: 500 } }),
      status: 502,
      code: "upstream_failed",
      noWrites: true,
      log: { reason: "http_500" },
    },
    {
      name: "later season network",
      body: seriesBody,
      routes: seriesRoutes({ "/3/tv/900002/season/1": "network" }),
      status: 502,
      code: "upstream_failed",
      noWrites: true,
      log: { reason: "network" },
    },
    {
      name: "store failure",
      body: movieBody,
      routes: movieRoutes(),
      store: new FakeCatalogStore("upsertTitle"),
      status: 500,
      code: "internal_error",
      log: { operation: "upsertTitle", pg_code: "XX000" },
    },
    {
      name: "is_admin failure",
      body: movieBody,
      routes: movieRoutes(),
      auth: new FakeCallerAuth({
        hasUser: true,
        isAdmin: new StoreError("is_admin", "PGRST000"),
      }),
      status: 500,
      code: "internal_error",
      noTmdb: true,
      log: { operation: "is_admin", pg_code: "PGRST000" },
    },
    {
      name: "missing key",
      body: movieBody,
      routes: movieRoutes(),
      tmdbApiKey: undefined,
      status: 500,
      code: "internal_error",
      noTmdb: true,
      log: { reason: "tmdb_api_key_missing" },
    },
  ];
  for (const c of cases) {
    const options: Parameters<typeof setup>[0] = {
      routes: c.routes,
      store: c.store,
      auth: c.auth,
    };
    if ("tmdbApiKey" in c) options.tmdbApiKey = c.tmdbApiKey;
    const { handler, calls, store, logs } = setup(options);

    const text = await expectError(
      await handler(post(c.body)),
      c.status,
      c.code,
    );

    assertFalse(text.includes("test-key"), c.name);
    assertFalse(JSON.stringify(logs).includes("test-key"), c.name);
    assertFalse(JSON.stringify(logs).includes("[object Object]"), c.name);
    if (c.noTmdb) assertEquals(calls, [], c.name);
    if (c.noWrites) assertEquals(store.writes, 0, c.name);
    if (c.log) {
      const errorLog = logs.find((l) => l.event === "error");
      assertEquals(errorLog?.details, { code: c.code, ...c.log }, c.name);
    }
  }
});

Deno.test("TC308: a season answering 404 is skipped and reported", async () => {
  const { handler, store, logs } = setup({
    routes: seriesRoutes({ "/3/tv/900002/season/1": { status: 404 } }),
  });

  const response = await handler(post(seriesBody));

  assertEquals(response.status, 200);
  assertEquals(await response.json(), {
    data: {
      title_id: store.titles[0].id,
      seasons: 1,
      episodes: 1,
      skipped_seasons: [1],
    },
  });
  assertEquals(store.seasons.map((s) => s.season_number), [0]);
  assertEquals(
    logs.filter((l) => l.event === "season_skipped").map((l) => l.details),
    [{ season_number: 1, reason: "season_404" }],
  );
});

Deno.test("TC309: OPTIONS and every response carry CORS headers", async () => {
  const { handler } = setup({ routes: movieRoutes() });

  const preflight = await handler(
    new Request("http://localhost/import-title", { method: "OPTIONS" }),
  );
  await preflight.body?.cancel();
  assertEquals(preflight.status, 200);
  assertEquals(preflight.headers.get("Access-Control-Allow-Origin"), "*");
  assert(
    preflight.headers.get("Access-Control-Allow-Headers")?.includes(
      "authorization",
    ),
  );

  const unauthorized = await handler(post(movieBody, {}));
  const ok = await handler(post(movieBody));
  await unauthorized.body?.cancel();
  await ok.body?.cancel();
  assertEquals([unauthorized.status, ok.status], [401, 200]);
  for (
    const name of [
      "Access-Control-Allow-Origin",
      "Access-Control-Allow-Headers",
      "Access-Control-Allow-Methods",
    ]
  ) {
    assertEquals(unauthorized.headers.get(name), preflight.headers.get(name));
    assertEquals(ok.headers.get(name), preflight.headers.get(name));
  }
});
