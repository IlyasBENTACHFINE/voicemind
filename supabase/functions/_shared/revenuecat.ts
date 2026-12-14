// Pure mapping helpers for RevenueCat. The app calls Purchases.logIn(<supabase
// user id>), so app_user_id (or one of its aliases) is the user's UUID.

const UUID_RE = /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i;

export interface SubscriptionEventArgs {
  p_event_id: string;
  p_user: string | null;
  p_type: string;
  p_product_id: string | null;
  p_event_at: string | null;
  p_expires_at: string | null;
  p_store: string | null;
  p_period_type: string | null;
  p_environment: string | null;
  p_payload: unknown;
}

const STORES: Record<string, string> = {
  APP_STORE: "app_store",
  MAC_APP_STORE: "app_store",
  PLAY_STORE: "play_store",
  STRIPE: "stripe",
  PROMOTIONAL: "promotional",
};

const iso = (ms: unknown) => (typeof ms === "number" && ms > 0 ? new Date(ms).toISOString() : null);

export function findUserId(e: Record<string, unknown>): string | null {
  const candidates = [e.app_user_id, e.original_app_user_id, ...(Array.isArray(e.aliases) ? e.aliases : [])];
  for (const c of candidates) if (typeof c === "string" && UUID_RE.test(c)) return c.toLowerCase();
  return null;
}

/** Converts a webhook body into apply_subscription_event arguments. */
export function webhookToArgs(body: unknown, entitlement: string): SubscriptionEventArgs | null {
  if (typeof body !== "object" || body === null) return null;
  const e = (body as { event?: Record<string, unknown> }).event;
  if (!e || typeof e.id !== "string" || typeof e.type !== "string") return null;
  const ents = Array.isArray(e.entitlement_ids)
    ? e.entitlement_ids
    : (typeof e.entitlement_id === "string" ? [e.entitlement_id] : null);
  // Events for products that don't unlock our entitlement are recorded but
  // must not change the plan.
  const relevant = ents === null || ents.includes(entitlement);
  return {
    p_event_id: e.id,
    p_user: findUserId(e),
    p_type: relevant ? e.type : `IGNORED_${e.type}`,
    p_product_id: typeof e.product_id === "string" ? e.product_id : null,
    p_event_at: iso(e.event_timestamp_ms),
    p_expires_at: iso(e.expiration_at_ms),
    p_store: typeof e.store === "string" ? STORES[e.store] ?? "test_store" : null,
    p_period_type: typeof e.period_type === "string" ? e.period_type : null,
    p_environment: typeof e.environment === "string" ? e.environment : null,
    // Keep only non-personal fields of the payload.
    p_payload: {
      type: e.type,
      product_id: e.product_id,
      period_type: e.period_type,
      store: e.store,
      environment: e.environment,
      expiration_at_ms: e.expiration_at_ms,
      event_timestamp_ms: e.event_timestamp_ms,
      entitlement_ids: ents,
      price_in_purchased_currency: e.price_in_purchased_currency,
      currency: e.currency,
      country_code: e.country_code,
      cancel_reason: e.cancel_reason,
      expiration_reason: e.expiration_reason,
    },
  };
}

/** Converts a GET /v1/subscribers response into a synthetic event (for restore/sync). */
export function subscriberToArgs(
  userId: string,
  body: unknown,
  entitlement: string,
  now = new Date(),
): SubscriptionEventArgs {
  const sub = (body as { subscriber?: Record<string, unknown> })?.subscriber ?? {};
  const ent = (sub.entitlements as Record<string, Record<string, unknown>> | undefined)?.[entitlement];
  const productId = typeof ent?.product_identifier === "string" ? ent.product_identifier : null;
  const s = productId
    ? (sub.subscriptions as Record<string, Record<string, unknown>> | undefined)?.[productId]
    : undefined;
  const expires = typeof ent?.expires_date === "string" ? ent.expires_date : null;
  const active = !!ent && (expires === null || new Date(expires) > now);
  let type = "EXPIRATION";
  if (active) {
    if (s?.billing_issues_detected_at) type = "BILLING_ISSUE";
    else if (s?.unsubscribe_detected_at) type = "CANCELLATION";
    else type = "RENEWAL";
  }
  const store = typeof s?.store === "string" ? STORES[s.store.toUpperCase()] ?? "test_store" : null;
  return {
    p_event_id: `sync:${userId}:${expires ?? "none"}:${type}`,
    p_user: userId,
    p_type: type,
    p_product_id: productId,
    p_event_at: now.toISOString(),
    p_expires_at: expires ?? (active ? new Date(now.getTime() + 3650 * 864e5).toISOString() : now.toISOString()),
    p_store: store,
    p_period_type: typeof s?.period_type === "string" ? s.period_type.toUpperCase() : null,
    p_environment: s?.is_sandbox === true ? "SANDBOX" : "PRODUCTION",
    p_payload: { source: "sync", type, product_id: productId, expires },
  };
}
