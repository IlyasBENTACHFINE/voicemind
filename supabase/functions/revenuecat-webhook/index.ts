import { makeHandler } from "./handler.ts";
import { serviceClient } from "../_shared/backend.ts";

const db = serviceClient();
Deno.serve(makeHandler({
  secret: Deno.env.get("REVENUECAT_WEBHOOK_AUTH") ?? "",
  entitlement: Deno.env.get("REVENUECAT_ENTITLEMENT") ?? "pro",
  apply: async (args) => {
    const { data, error } = await db.rpc("apply_subscription_event", args);
    if (error) throw new Error(error.message);
    return data as string;
  },
}));
