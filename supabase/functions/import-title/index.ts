import { SupabaseCallerAuth } from "../_shared/auth.ts";
import { userClient } from "../_shared/clients.ts";
import { consoleLogger } from "../_shared/http.ts";
import { createImportTitleHandler } from "./handler.ts";
import { SupabaseCatalogStore } from "./store.ts";

Deno.serve(createImportTitleHandler({
  tmdbApiKey: Deno.env.get("TMDB_API_KEY"),
  fetchFn: fetch,
  authFor: (authorization) => new SupabaseCallerAuth(userClient(authorization)),
  storeFor: (authorization) =>
    new SupabaseCatalogStore(userClient(authorization)),
  log: consoleLogger("import-title"),
}));
