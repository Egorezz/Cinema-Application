import { corsHeaders } from "./cors.ts";

export type Logger = (event: string, details: Record<string, unknown>) => void;

export class HttpError extends Error {
  constructor(
    readonly status: number,
    readonly code: string,
    readonly details?: Record<string, unknown>,
  ) {
    super(code);
    this.name = "HttpError";
  }
}

export class StoreError extends Error {
  constructor(
    readonly operation: string,
    readonly pgCode: string | undefined,
  ) {
    super(`store operation failed: ${operation}`);
    this.name = "StoreError";
  }
}

export function json(body: unknown, status = 200): Response {
  return new Response(JSON.stringify(body), {
    status,
    headers: { ...corsHeaders, "Content-Type": "application/json" },
  });
}

export function errorResponse(error: unknown, log: Logger): Response {
  if (error instanceof HttpError) {
    if (error.details) log("error", { code: error.code, ...error.details });
    return json({ error: { code: error.code } }, error.status);
  }
  log("unexpected_error", { message: String(error) });
  return json({ error: { code: "internal_error" } }, 500);
}

export function consoleLogger(fn: string): Logger {
  return (event, details) =>
    console.log(JSON.stringify({ fn, event, ...details }));
}
