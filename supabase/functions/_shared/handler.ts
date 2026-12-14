import { bearer, corsHeaders, errorResponse } from "./http.ts";
import { HttpError } from "./errors.ts";
import type { Backend } from "./backend.ts";

export interface Ctx {
  req: Request;
  userId: string;
}

export function allowedOrigins(get: (k: string) => string | undefined): string[] {
  return (get("ALLOWED_ORIGINS") ?? "").split(",").map((s) => s.trim()).filter(Boolean);
}

/** Wraps an authenticated POST endpoint with CORS, auth and error mapping. */
export function authed(
  backend: Backend,
  origins: string[],
  fn: (ctx: Ctx) => Promise<Response>,
): (req: Request) => Promise<Response> {
  return async (req) => {
    const cors = corsHeaders(req.headers.get("origin"), origins);
    if (req.method === "OPTIONS") return new Response(null, { status: 204, headers: cors });
    try {
      if (req.method !== "POST") throw new HttpError(405, "method_not_allowed");
      const token = bearer(req);
      if (!token) throw new HttpError(401, "unauthorized");
      const userId = await backend.userIdFromToken(token);
      const res = await fn({ req, userId });
      for (const [k, v] of Object.entries(cors)) res.headers.set(k, v);
      return res;
    } catch (e) {
      return errorResponse(e, cors);
    }
  };
}
