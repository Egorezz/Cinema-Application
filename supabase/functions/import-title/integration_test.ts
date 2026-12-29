import { assertEquals } from "jsr:@std/assert@1.0.13";
import {
  createClient,
  type SupabaseClient,
} from "npm:@supabase/supabase-js@2.121.0";
import { SupabaseCallerAuth } from "../_shared/auth.ts";
import { createImportTitleHandler } from "./handler.ts";
import { SupabaseCatalogStore } from "./store.ts";
import { movieRoutes, seriesRoutes, stubTmdbFetch } from "./test_fixtures.ts";

const url = Deno.env.get("SUPABASE_URL")!;
const anonKey = Deno.env.get("SUPABASE_ANON_KEY")!;
const fixtureIds = [900001, 900002, 900003];

function client(authorization?: string): SupabaseClient {
  return createClient(url, anonKey, {
    global: authorization ? { headers: { Authorization: authorization } } : {},
    auth: { persistSession: false, autoRefreshToken: false },
  });
}

async function signIn(email: string, password: string): Promise<string> {
  const { data, error } = await client().auth.signInWithPassword({
    email,
    password,
  });
  if (error || !data.session) throw new Error(`sign-in failed for ${email}`);
  return `Bearer ${data.session.access_token}`;
}

function handlerWith() {
  const { fetchFn } = stubTmdbFetch({ ...movieRoutes(), ...seriesRoutes() });
  return createImportTitleHandler({
    tmdbApiKey: "test-key",
    fetchFn,
    authFor: (authorization) => new SupabaseCallerAuth(client(authorization)),
    storeFor: (authorization) =>
      new SupabaseCatalogStore(client(authorization)),
    log: () => {},
  });
}

function post(authorization: string, body: unknown): Request {
  return new Request("http://localhost/import-title", {
    method: "POST",
    headers: {
      Authorization: authorization,
      "Content-Type": "application/json",
    },
    body: JSON.stringify(body),
  });
}

async function cleanup(admin: SupabaseClient): Promise<void> {
  const { error } = await admin.from("titles").delete().in(
    "tmdb_id",
    fixtureIds,
  );
  if (error) throw new Error(`cleanup failed: ${error.code}`);
}

async function titleRows(admin: SupabaseClient, tmdbId: number) {
  const { data, error } = await admin
    .from("titles")
    .select("id, type, is_published")
    .eq("tmdb_id", tmdbId);
  if (error) throw new Error(error.code);
  return data;
}

Deno.test("TC310: re-import against local Supabase creates no duplicates and checks roles", async () => {
  const adminAuth = await signIn("admin@cinema.local", "admin12345");
  const userAuth = await signIn("user@cinema.local", "user12345");
  const admin = client(adminAuth);
  const handler = handlerWith();
  await cleanup(admin);
  try {
    const series = { tmdb_id: 900002, type: "series" };
    const movie = { tmdb_id: 900001, type: "movie" };

    for (const body of [series, movie]) {
      const response = await handler(post(adminAuth, body));
      assertEquals(response.status, 200, await response.text());
    }
    const { error: publishError } = await admin
      .from("titles")
      .update({ is_published: true })
      .eq("type", "series")
      .eq("tmdb_id", 900002);
    assertEquals(publishError, null);
    for (const body of [series, movie]) {
      const response = await handler(post(adminAuth, body));
      assertEquals(response.status, 200, await response.text());
    }

    const seriesRows = await titleRows(admin, 900002);
    const movieRows = await titleRows(admin, 900001);
    assertEquals(seriesRows.length, 1);
    assertEquals(movieRows.length, 1);
    assertEquals(seriesRows[0].is_published, true);

    const { data: seasons } = await admin
      .from("seasons")
      .select("id")
      .eq("title_id", seriesRows[0].id);
    assertEquals(seasons?.length, 2);
    const { data: episodes } = await admin
      .from("episodes")
      .select("id")
      .in("season_id", seasons!.map((s) => s.id));
    assertEquals(episodes?.length, 3);
    const { data: genres } = await admin
      .from("title_genres")
      .select("genre_id")
      .eq("title_id", movieRows[0].id)
      .order("genre_id");
    assertEquals(genres?.map((g) => g.genre_id), [16, 35]);

    const forbidden = await handler(
      post(userAuth, { tmdb_id: 900003, type: "movie" }),
    );
    assertEquals(await forbidden.json(), { error: { code: "forbidden" } });
    assertEquals(forbidden.status, 403);
    assertEquals((await titleRows(admin, 900003)).length, 0);

    const garbage = await handler(post("Bearer garbage.token.x", movie));
    assertEquals(await garbage.json(), { error: { code: "unauthorized" } });
    assertEquals(garbage.status, 401);
  } finally {
    await cleanup(admin);
  }
});
