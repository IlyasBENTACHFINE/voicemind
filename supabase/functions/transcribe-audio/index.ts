import { makeHandler } from "./handler.ts";
import { SupabaseBackend } from "../_shared/backend.ts";
import { OpenAICompatibleProvider, providerConfigFromEnv } from "../_shared/provider.ts";
import { pricesFromEnv } from "../_shared/cost.ts";
import { allowedOrigins } from "../_shared/handler.ts";

const env = (k: string) => Deno.env.get(k);
Deno.serve(makeHandler({
  backend: new SupabaseBackend(),
  provider: () => new OpenAICompatibleProvider(providerConfigFromEnv(env)),
  prices: pricesFromEnv(env),
  origins: allowedOrigins(env),
}));
