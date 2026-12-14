import { HttpError } from "./errors.ts";

const ALLOWED_HEADERS = "authorization, apikey, content-type, idempotency-key, x-client-info";

export function corsHeaders(origin: string | null, allowed: string[]): Record<string, string> {
  // Mobile apps send no Origin; browsers are limited to the configured site.
  const allow = origin && allowed.includes(origin) ? origin : allowed[0] ?? "null";
  return {
    "Access-Control-Allow-Origin": allow,
    "Access-Control-Allow-Headers": ALLOWED_HEADERS,
    "Access-Control-Allow-Methods": "POST, OPTIONS",
    "Vary": "Origin",
  };
}

export function json(body: unknown, status = 200, extra: Record<string, string> = {}): Response {
  return new Response(JSON.stringify(body), {
    status,
    headers: { "Content-Type": "application/json; charset=utf-8", "Cache-Control": "no-store", ...extra },
  });
}

export function errorResponse(e: unknown, extra: Record<string, string> = {}): Response {
  if (e instanceof HttpError) return json({ error: e.code }, e.status, extra);
  // Never leak internals (provider errors may contain request details).
  console.error("unhandled", e instanceof Error ? e.name : typeof e);
  return json({ error: "internal" }, 500, extra);
}

export function bearer(req: Request): string | null {
  const h = req.headers.get("authorization") ?? "";
  const m = /^Bearer\s+(.+)$/i.exec(h);
  return m ? m[1] : null;
}

export function idempotencyKey(req: Request): string {
  const k = req.headers.get("idempotency-key")?.trim() ?? "";
  if (k.length < 8 || k.length > 200 || !/^[\w:.\-]+$/.test(k)) {
    throw new HttpError(400, "invalid_idempotency_key");
  }
  return k;
}

/** Constant-time string comparison for shared secrets. */
export function safeEqual(a: string, b: string): boolean {
  const ea = new TextEncoder().encode(a);
  const eb = new TextEncoder().encode(b);
  let diff = ea.length ^ eb.length;
  const n = Math.max(ea.length, eb.length);
  for (let i = 0; i < n; i++) diff |= (ea[i] ?? 0) ^ (eb[i] ?? 0);
  return diff === 0;
}

export function isValidTimezone(tz: string): boolean {
  if (typeof tz !== "string" || tz.length > 64) return false;
  try {
    new Intl.DateTimeFormat("en", { timeZone: tz });
    return true;
  } catch {
    return false;
  }
}
