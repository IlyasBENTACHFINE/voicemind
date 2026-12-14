import { makeHandler } from "./handler.ts";
import { serviceClient } from "../_shared/backend.ts";
import { allowedOrigins } from "../_shared/handler.ts";

const db = serviceClient();
Deno.serve(makeHandler({
  origins: allowedOrigins((k) => Deno.env.get(k)),
  join: async (email, locale, source) => {
    const { error } = await db.rpc("join_waitlist", { p_email: email, p_locale: locale, p_source: source });
    if (error) throw new Error(error.message);
  },
}));
