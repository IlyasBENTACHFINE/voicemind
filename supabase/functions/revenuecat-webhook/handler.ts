import { json, safeEqual } from "../_shared/http.ts";
import { type SubscriptionEventArgs, webhookToArgs } from "../_shared/revenuecat.ts";

export interface Deps {
  /** Value configured as the webhook Authorization header in RevenueCat. */
  secret: string;
  entitlement: string;
  apply: (args: SubscriptionEventArgs) => Promise<string>;
}

export function makeHandler(d: Deps) {
  return async (req: Request): Promise<Response> => {
    if (req.method !== "POST") return json({ error: "method_not_allowed" }, 405);
    const auth = req.headers.get("authorization") ?? "";
    const expected = d.secret.startsWith("Bearer ") ? d.secret : `Bearer ${d.secret}`;
    if (!d.secret || !(safeEqual(auth, expected) || safeEqual(auth, d.secret))) {
      return json({ error: "unauthorized" }, 401);
    }
    let body: unknown;
    try {
      body = await req.json();
    } catch {
      return json({ error: "invalid_json" }, 400);
    }
    const args = webhookToArgs(body, d.entitlement);
    if (!args) return json({ error: "invalid_event" }, 400);
    try {
      const outcome = await d.apply(args);
      // 200 for duplicates/unknown users too, so RevenueCat stops retrying.
      return json({ ok: true, outcome });
    } catch (e) {
      console.error("apply_subscription_event failed", e instanceof Error ? e.message : e);
      return json({ error: "internal" }, 500); // RevenueCat retries
    }
  };
}
