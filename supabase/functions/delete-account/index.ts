// Permanently deletes the calling user's account and all their data.
// DB rows cascade from auth.users; retained audio is removed from storage.
// Store subscriptions cannot be cancelled server-side: the app tells the user
// to cancel in the App Store / Google Play before deleting.
import { serviceClient, SupabaseBackend } from "../_shared/backend.ts";
import { allowedOrigins, authed } from "../_shared/handler.ts";
import { HttpError } from "../_shared/errors.ts";
import { json } from "../_shared/http.ts";

const db = serviceClient();
Deno.serve(authed(new SupabaseBackend(db), allowedOrigins((k) => Deno.env.get(k)), async ({ userId }) => {
  const bucket = db.storage.from("recordings");
  for (;;) {
    const { data, error } = await bucket.list(userId, { limit: 100 });
    if (error) throw new HttpError(500, "internal", error.message);
    if (!data || data.length === 0) break;
    const { error: rmErr } = await bucket.remove(data.map((o) => `${userId}/${o.name}`));
    if (rmErr) throw new HttpError(500, "internal", rmErr.message);
  }
  const { error } = await db.auth.admin.deleteUser(userId);
  if (error) throw new HttpError(500, "internal", error.message);
  return json({ deleted: true });
}));
