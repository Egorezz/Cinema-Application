import type { SupabaseClient } from "npm:@supabase/supabase-js@2.121.0";
import { HttpError, StoreError } from "./http.ts";

export interface CallerAuth {
  hasUser(jwt: string): Promise<boolean>;
  isAdmin(): Promise<boolean>;
}

export class SupabaseCallerAuth implements CallerAuth {
  constructor(private readonly client: SupabaseClient) {}

  async hasUser(jwt: string): Promise<boolean> {
    try {
      const { data, error } = await this.client.auth.getClaims(jwt);
      return !error && typeof data?.claims?.sub === "string";
    } catch {
      return false;
    }
  }

  async isAdmin(): Promise<boolean> {
    const { data, error } = await this.client.rpc("is_admin");
    if (error) throw new StoreError("is_admin", error.code);
    return data === true;
  }
}

const bearerPattern = /^Bearer (\S+)$/;

export async function requireAdmin(
  req: Request,
  authFor: (authorization: string) => CallerAuth,
): Promise<string> {
  const header = req.headers.get("Authorization") ?? "";
  const match = bearerPattern.exec(header);
  if (!match) throw new HttpError(401, "unauthorized");
  const auth = authFor(header);
  if (!(await auth.hasUser(match[1]))) throw new HttpError(401, "unauthorized");
  if (!(await auth.isAdmin())) throw new HttpError(403, "forbidden");
  return header;
}
