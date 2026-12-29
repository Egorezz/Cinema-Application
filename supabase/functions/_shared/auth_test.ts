import {
  assertEquals,
  assertInstanceOf,
  assertRejects,
} from "jsr:@std/assert@1.0.13";
import type { SupabaseClient } from "npm:@supabase/supabase-js@2.121.0";
import { requireAdmin, SupabaseCallerAuth } from "./auth.ts";
import { HttpError, StoreError } from "./http.ts";

type GetClaims = (jwt: string) => Promise<unknown>;
type Rpc = (fn: string) => Promise<unknown>;

function callerAuth(getClaims: GetClaims, rpc?: Rpc): SupabaseCallerAuth {
  const client = {
    auth: { getClaims },
    rpc: rpc ?? (() => Promise.resolve({ data: true, error: null })),
  };
  return new SupabaseCallerAuth(client as unknown as SupabaseClient);
}

Deno.test("TC314: hasUser is false on any getClaims failure and true only with sub", async () => {
  const cases: [string, GetClaims, boolean][] = [
    ["throws Error", () => Promise.reject(new Error("JWT has expired")), false],
    ["throws SyntaxError", () => Promise.reject(new SyntaxError("bad")), false],
    [
      "auth error",
      () =>
        Promise.resolve({
          data: null,
          error: { message: "invalid", code: "x" },
        }),
      false,
    ],
    [
      "no sub",
      () =>
        Promise.resolve({ data: { claims: { role: "anon" } }, error: null }),
      false,
    ],
    [
      "with sub",
      () =>
        Promise.resolve({
          data: { claims: { sub: "00000000-0000-0000-0000-5eed00000001" } },
          error: null,
        }),
      true,
    ],
  ];
  for (const [name, getClaims, expected] of cases) {
    assertEquals(await callerAuth(getClaims).hasUser("jwt"), expected, name);
  }

  const throwing = callerAuth(() =>
    Promise.reject(new Error("JWT has expired"))
  );
  const request = new Request("http://localhost", {
    method: "POST",
    headers: { Authorization: "Bearer expired.jwt" },
  });
  const error = await assertRejects(() =>
    requireAdmin(request, () => throwing)
  );
  assertInstanceOf(error, HttpError);
  assertEquals([error.status, error.code], [401, "unauthorized"]);

  const rpcFailure = callerAuth(
    () => Promise.resolve({ data: { claims: { sub: "u" } }, error: null }),
    () => Promise.resolve({ data: null, error: { code: "PGRST000" } }),
  );
  const storeError = await assertRejects(() => rpcFailure.isAdmin());
  assertInstanceOf(storeError, StoreError);
  assertEquals([storeError.operation, storeError.pgCode], [
    "is_admin",
    "PGRST000",
  ]);
});
