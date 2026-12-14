// Pulls the authoritative subscription state from RevenueCat for the calling
// user (after purchase/restore), so the server does not wait for the webhook.
import { serviceClient, SupabaseBackend } from "../_shared/backend.ts";
import { allowedOrigins, authed } from "../_shared/handler.ts";
import { HttpError } from "../_shared/errors.ts";
import { json } from "../_shared/http.ts";
import { subscriberToArgs } from "../_shared/revenuecat.ts";

const db = serviceClient();
const env = (k: string) => Deno.env.get(k);

Deno.serve(authed(new SupabaseBackend(db), allowedOrigins(env), async ({ userId }) => {
  const key = env("REVENUECAT_SECRET_API_KEY");
  if (!key) throw new HttpError(503, "billing_not_configured");
  const res = await fetch(`https://api.revenuecat.com/v1/subscribers/${encodeURIComponent(userId)}`, {
    headers: { Authorization: `Bearer ${key}`, Accept: "application/json" },
    signal: AbortSignal.timeout(15000),
  });
  if (!res.ok) throw new HttpError(502, "billing_unavailable");
  const args = subscriberToArgs(userId, await res.json(), env("REVENUECAT_ENTITLEMENT") ?? "pro");
  const { data, error } = await db.rpc("apply_subscription_event", args);
  if (error) throw new HttpError(500, "internal", error.message);
  return json({ ok: true, outcome: data });
}));
