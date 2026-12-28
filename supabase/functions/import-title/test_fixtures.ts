export type StubRoute = { status: number; body?: unknown; raw?: string };

export function stubTmdbFetch(
  routes: Record<string, StubRoute | "network">,
): { fetchFn: typeof fetch; calls: string[] } {
  const calls: string[] = [];
  const fetchFn = (input: string | URL | Request): Promise<Response> => {
    const url = typeof input === "string"
      ? input
      : input instanceof URL
      ? input.toString()
      : input.url;
    calls.push(url);
    const route = routes[new URL(url).pathname];
    if (route === "network") {
      return Promise.reject(new TypeError("network error"));
    }
    if (!route) return Promise.resolve(new Response("{}", { status: 404 }));
    const text = route.raw ?? JSON.stringify(route.body ?? {});
    return Promise.resolve(new Response(text, { status: route.status }));
  };
  return { fetchFn: fetchFn as typeof fetch, calls };
}

export const movieFixture = {
  id: 900001,
  title: "Большой кролик",
  original_title: "Big Buck Bunny",
  overview: "  Кролик отвечает хулиганам.  ",
  poster_path: "/poster.jpg",
  backdrop_path: "/backdrop.jpg",
  release_date: "2008-05-30",
  genres: [
    { id: 16, name: "Мультфильм" },
    { id: 16, name: "Мультфильм" },
    { id: 999999, name: "Unknown" },
    { id: 35, name: "Комедия" },
  ],
  vote_average: 6.84,
  vote_count: 100,
  status: "Released",
};

export const tvFixture = {
  id: 900002,
  name: "Тестовый сериал",
  original_name: "Test Series",
  overview: "Описание сериала.",
  poster_path: "/tv-poster.jpg",
  backdrop_path: "",
  first_air_date: "2011-04-17",
  genres: [{ id: 18, name: "Драма" }, { id: 10765, name: "НФ и Фэнтези" }],
  vote_average: 8.46,
  vote_count: 2000,
  status: "Returning Series",
  seasons: [
    {
      season_number: 1,
      name: "Сезон 1",
      poster_path: "/s1.jpg",
      episode_count: 2,
    },
    {
      season_number: 0,
      name: "Спецвыпуски",
      poster_path: null,
      episode_count: 1,
    },
    { season_number: 2, name: "Сезон 2", poster_path: "", episode_count: 0 },
    {
      season_number: 1,
      name: "Duplicate",
      poster_path: null,
      episode_count: 2,
    },
    {
      season_number: -1,
      name: "Broken",
      poster_path: null,
      episode_count: 5,
    },
  ],
};

export const season0Fixture = {
  season_number: 0,
  episodes: [
    {
      id: 910001,
      episode_number: 1,
      name: "Спецвыпуск",
      overview: "",
      air_date: "2010-12-01",
      still_path: "/sp1.jpg",
      runtime: 15,
    },
  ],
};

export const season1Fixture = {
  season_number: 1,
  episodes: [
    {
      id: 910101,
      episode_number: 1,
      name: "Зима близко",
      overview: "Первая серия.",
      air_date: "2011-04-17",
      still_path: "/e1.jpg",
      runtime: 62,
    },
    {
      id: 910102,
      episode_number: 2,
      name: "Королевский тракт",
      overview: "Вторая серия.",
      air_date: "",
      still_path: null,
      runtime: 0,
    },
    {
      id: 910100,
      episode_number: 0,
      name: "Broken number",
      overview: null,
      air_date: null,
      still_path: null,
      runtime: null,
    },
    {
      id: 0,
      episode_number: 3,
      name: "Broken id",
      overview: null,
      air_date: null,
      still_path: null,
      runtime: null,
    },
  ],
};

export function seriesRoutes(
  overrides: Record<string, StubRoute | "network"> = {},
): Record<string, StubRoute | "network"> {
  return {
    "/3/tv/900002": { status: 200, body: tvFixture },
    "/3/tv/900002/season/0": { status: 200, body: season0Fixture },
    "/3/tv/900002/season/1": { status: 200, body: season1Fixture },
    ...overrides,
  };
}

export function movieRoutes(
  overrides: Record<string, StubRoute | "network"> = {},
): Record<string, StubRoute | "network"> {
  return {
    "/3/movie/900001": { status: 200, body: movieFixture },
    ...overrides,
  };
}
