// Cost estimation for usage_records. Prices are CONFIGURATION, not facts:
// set them from your provider's current price list via environment variables.
// Defaults are placeholders chosen to over-estimate rather than under-estimate.

export interface Prices {
  sttPerMinuteUsd: number;
  inputPerMTokUsd: number;
  outputPerMTokUsd: number;
}

export function pricesFromEnv(get: (k: string) => string | undefined): Prices {
  const num = (k: string, d: number) => {
    const v = Number(get(k));
    return Number.isFinite(v) && v >= 0 ? v : d;
  };
  return {
    sttPerMinuteUsd: num("AI_PRICE_STT_PER_MINUTE_USD", 0.006),
    inputPerMTokUsd: num("AI_PRICE_INPUT_PER_MTOK_USD", 0.5),
    outputPerMTokUsd: num("AI_PRICE_OUTPUT_PER_MTOK_USD", 2.0),
  };
}

export function transcriptionCost(p: Prices, audioSeconds: number): number {
  return round6((Math.max(audioSeconds, 0) / 60) * p.sttPerMinuteUsd);
}

export function extractionCost(p: Prices, inputTokens: number, outputTokens: number): number {
  return round6((inputTokens * p.inputPerMTokUsd + outputTokens * p.outputPerMTokUsd) / 1_000_000);
}

const round6 = (n: number) => Math.round(n * 1e6) / 1e6;
