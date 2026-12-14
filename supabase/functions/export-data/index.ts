// GDPR-style export of everything stored server-side for the calling user.
import { serviceClient, SupabaseBackend } from "../_shared/backend.ts";
import { allowedOrigins, authed } from "../_shared/handler.ts";
import { HttpError } from "../_shared/errors.ts";
import { json } from "../_shared/http.ts";

const TABLES = [
  ["profiles", "id"],
  ["user_preferences", "user_id"],
  ["subscriptions", "user_id"],
  ["tasks", "user_id"],
  ["subtasks", "user_id"],
  ["notes", "user_id"],
  ["events", "user_id"],
  ["reminders", "user_id"],
  ["shopping_lists", "user_id"],
  ["shopping_items", "user_id"],
  ["recordings", "user_id"],
  ["transcriptions", "user_id"],
  ["extracted_items", "user_id"],
  ["usage_records", "user_id"],
  ["devices", "user_id"],
  ["categories", "user_id"],
  ["tags", "user_id"],
] as const;

const db = serviceClient();
Deno.serve(authed(new SupabaseBackend(db), allowedOrigins((k) => Deno.env.get(k)), async ({ userId }) => {
  const out: Record<string, unknown> = { exported_at: new Date().toISOString(), user_id: userId };
  for (const [table, col] of TABLES) {
    const { data, error } = await db.from(table).select("*").eq(col, userId).limit(50000);
    if (error) throw new HttpError(500, "internal", error.message);
    out[table] = data;
  }
  return json(out, 200, { "Content-Disposition": 'attachment; filename="voicemind-export.json"' });
}));
