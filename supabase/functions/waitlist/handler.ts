import { corsHeaders, json } from "../_shared/http.ts";

const EMAIL_RE = /^[^@\s]{1,64}@[^@\s]{1,189}\.[^@\s]{2,}$/;

export interface Deps {
  origins: string[];
  join: (email: string, locale: string, source: string) => Promise<void>;
}

export function validateWaitlist(raw: unknown): { email: string; locale: string; source: string } | null {
  if (typeof raw !== "object" || raw === null) return null;
  const b = raw as Record<string, unknown>;
  // Honeypot: real users never fill the hidden "company" field.
  if (typeof b.company === "string" && b.company.length > 0) return null;
  if (b.consent !== true) return null;
  const email = typeof b.email === "string" ? b.email.trim().toLowerCase() : "";
  if (email.length > 254 || !EMAIL_RE.test(email)) return null;
  const locale = typeof b.locale === "string" && /^(en|fr|ar)$/.test(b.locale) ? b.locale : "en";
  const source = typeof b.source === "string" ? b.source.replace(/[^\w-]/g, "").slice(0, 64) : "website";
  return { email, locale, source };
}

export function makeHandler(d: Deps) {
  return async (req: Request): Promise<Response> => {
    const cors = corsHeaders(req.headers.get("origin"), d.origins);
    if (req.method === "OPTIONS") return new Response(null, { status: 204, headers: cors });
    if (req.method !== "POST") return json({ error: "method_not_allowed" }, 405, cors);
    let body: unknown;
    try {
      body = await req.json();
    } catch {
      return json({ error: "invalid_json" }, 400, cors);
    }
    const v = validateWaitlist(body);
    if (!v) return json({ error: "invalid" }, 400, cors);
    try {
      await d.join(v.email, v.locale, v.source);
    } catch {
      return json({ error: "internal" }, 500, cors);
    }
    // Same response whether or not the email already existed (no enumeration).
    return json({ ok: true }, 200, cors);
  };
}
