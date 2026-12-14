import type { Backend } from "../_shared/backend.ts";
import type { AiProvider } from "../_shared/provider.ts";
import { ProviderError } from "../_shared/provider.ts";
import { HttpError } from "../_shared/errors.ts";
import { idempotencyKey, isValidTimezone, json } from "../_shared/http.ts";
import { authed } from "../_shared/handler.ts";
import { buildExtractionMessages } from "../_shared/prompts.ts";
import { type ExtractionResult, sanitizeExtraction, SchemaError } from "../_shared/schema.ts";
import { extractionCost, type Prices } from "../_shared/cost.ts";

export const MAX_TEXT = 10_000;

export interface Deps {
  backend: Backend;
  provider: () => AiProvider;
  prices: Prices;
  origins: string[];
}

function parseBody(raw: unknown) {
  if (typeof raw !== "object" || raw === null) throw new HttpError(400, "invalid_body");
  const b = raw as Record<string, unknown>;
  const text = typeof b.text === "string" ? b.text.trim() : "";
  if (!text) throw new HttpError(400, "text_required");
  if (text.length > MAX_TEXT) throw new HttpError(413, "text_too_long");
  const timezone = typeof b.timezone === "string" ? b.timezone : "";
  if (!isValidTimezone(timezone)) throw new HttpError(400, "invalid_timezone");
  const recordedAt = new Date(typeof b.recorded_at === "string" ? b.recorded_at : "");
  const now = Date.now();
  // Recording time anchors relative dates; reject absurd values.
  if (isNaN(recordedAt.getTime()) || recordedAt.getTime() > now + 36e5 || recordedAt.getTime() < now - 90 * 864e5) {
    throw new HttpError(400, "invalid_recorded_at");
  }
  const locale = typeof b.locale === "string" && /^(en|fr|ar)$/.test(b.locale) ? b.locale : "en";
  return { text, timezone, recordedAt, locale };
}

export function makeHandler(d: Deps) {
  return authed(d.backend, d.origins, async ({ req, userId }) => {
    const key = idempotencyKey(req);
    let body: unknown;
    try {
      body = await req.json();
    } catch {
      throw new HttpError(400, "invalid_json");
    }
    const input = parseBody(body);

    const r = await d.backend.reserve(userId, "extraction", key, 0);
    if (r.replay) return json({ result: r.result });

    const provider = d.provider();
    const messages = buildExtractionMessages(input);
    let inTok = 0, outTok = 0;
    let result: ExtractionResult | null = null;
    try {
      // One repair attempt if the model returns unusable JSON.
      for (let attempt = 0; attempt < 2 && !result; attempt++) {
        const out = await provider.chatJson(messages);
        inTok += out.inputTokens;
        outTok += out.outputTokens;
        try {
          result = sanitizeExtraction(JSON.parse(out.content), input.timezone);
        } catch (e) {
          if (!(e instanceof SyntaxError || e instanceof SchemaError)) throw e;
          messages.push({ role: "assistant", content: out.content.slice(0, 4000) } as never);
          messages.push({
            role: "user",
            content: "That was not valid JSON matching the schema. Return only the corrected JSON object.",
          });
        }
      }
    } catch (e) {
      await d.backend.complete(r.jobId, {
        success: false,
        errorCode: e instanceof ProviderError ? `provider_${e.status}` : "error",
        provider: provider.name,
        model: provider.chatModel,
        inputTokens: inTok,
        outputTokens: outTok,
        costUsd: extractionCost(d.prices, inTok, outTok),
      });
      throw new HttpError(502, "extraction_failed");
    }
    const cost = extractionCost(d.prices, inTok, outTok);
    if (!result) {
      await d.backend.complete(r.jobId, {
        success: false,
        errorCode: "invalid_output",
        provider: provider.name,
        model: provider.chatModel,
        inputTokens: inTok,
        outputTokens: outTok,
        costUsd: cost,
      });
      throw new HttpError(502, "invalid_output");
    }

    await d.backend.complete(r.jobId, {
      success: true,
      result,
      provider: provider.name,
      model: provider.chatModel,
      inputTokens: inTok,
      outputTokens: outTok,
      costUsd: cost,
    });
    await d.backend.saveExtractedItems(result.items.map((item, position) => ({
      user_id: userId,
      job_id: r.jobId,
      position,
      type: item.type,
      payload: item,
    })));
    return json({ result });
  });
}
