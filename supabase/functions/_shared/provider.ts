// Server-side AI provider abstraction. Any OpenAI-compatible API works
// (OpenAI, Azure OpenAI-compatible gateways, Groq, Together, local vLLM...).
// Keys live only in Edge Function secrets, never in the app.
import { EXTRACTION_JSON_SCHEMA } from "./schema.ts";
import { HttpError } from "./errors.ts";

export interface TranscriptionOutput {
  text: string;
  language: string | null;
}

export interface ChatOutput {
  content: string;
  inputTokens: number;
  outputTokens: number;
}

export interface AiProvider {
  readonly name: string;
  readonly sttModel: string;
  readonly chatModel: string;
  transcribe(audio: Blob, filename: string, languageHint?: string): Promise<TranscriptionOutput>;
  chatJson(messages: Array<{ role: string; content: string }>): Promise<ChatOutput>;
}

export interface ProviderConfig {
  baseUrl: string;
  apiKey: string;
  sttModel: string;
  chatModel: string;
  timeoutMs: number;
  maxRetries: number;
  structuredOutputs: boolean;
}

export function providerConfigFromEnv(get: (k: string) => string | undefined): ProviderConfig {
  const apiKey = get("AI_API_KEY") ?? "";
  if (!apiKey) throw new HttpError(503, "service_disabled", "AI_API_KEY not configured");
  return {
    baseUrl: (get("AI_BASE_URL") ?? "https://api.openai.com/v1").replace(/\/$/, ""),
    apiKey,
    sttModel: get("AI_STT_MODEL") ?? "whisper-1",
    chatModel: get("AI_CHAT_MODEL") ?? "gpt-4o-mini",
    timeoutMs: Number(get("AI_TIMEOUT_MS") ?? 45000),
    maxRetries: Number(get("AI_MAX_RETRIES") ?? 2),
    structuredOutputs: (get("AI_STRUCTURED_OUTPUTS") ?? "true") === "true",
  };
}

type FetchLike = (input: string, init: RequestInit) => Promise<Response>;
type Sleep = (ms: number) => Promise<void>;

export class ProviderError extends Error {
  constructor(public status: number, public retryable: boolean) {
    super(`provider status ${status}`);
  }
}

export class OpenAICompatibleProvider implements AiProvider {
  readonly name = "openai-compatible";
  constructor(
    private cfg: ProviderConfig,
    private fetchImpl: FetchLike = fetch,
    private sleep: Sleep = (ms) => new Promise((r) => setTimeout(r, ms)),
  ) {}

  get sttModel() {
    return this.cfg.sttModel;
  }
  get chatModel() {
    return this.cfg.chatModel;
  }

  private async request(path: string, init: () => RequestInit): Promise<Response> {
    let attempt = 0;
    while (true) {
      const ctrl = new AbortController();
      const timer = setTimeout(() => ctrl.abort(), this.cfg.timeoutMs);
      try {
        const res = await this.fetchImpl(`${this.cfg.baseUrl}${path}`, {
          ...init(),
          signal: ctrl.signal,
        });
        if (res.ok) return res;
        const retryable = res.status === 429 || res.status >= 500;
        await res.body?.cancel();
        if (!retryable || attempt >= this.cfg.maxRetries) throw new ProviderError(res.status, retryable);
      } catch (e) {
        if (e instanceof ProviderError) throw e;
        // Network error or timeout.
        if (attempt >= this.cfg.maxRetries) throw new ProviderError(504, true);
      } finally {
        clearTimeout(timer);
      }
      attempt++;
      await this.sleep(400 * 2 ** (attempt - 1) + Math.floor(Math.random() * 200));
    }
  }

  async transcribe(audio: Blob, filename: string, languageHint?: string): Promise<TranscriptionOutput> {
    const res = await this.request("/audio/transcriptions", () => {
      const form = new FormData();
      form.append("file", audio, filename);
      form.append("model", this.cfg.sttModel);
      form.append("response_format", "verbose_json");
      // Only pass a hint for languages the STT model knows by ISO code;
      // Darija and mixed speech are left to auto-detection.
      if (languageHint && /^(en|fr|ar|es)$/.test(languageHint)) form.append("language", languageHint);
      return { method: "POST", headers: { Authorization: `Bearer ${this.cfg.apiKey}` }, body: form };
    });
    const body = await res.json() as { text?: unknown; language?: unknown };
    if (typeof body.text !== "string") throw new ProviderError(502, false);
    return { text: body.text, language: typeof body.language === "string" ? body.language : null };
  }

  async chatJson(messages: Array<{ role: string; content: string }>): Promise<ChatOutput> {
    const res = await this.request("/chat/completions", () => ({
      method: "POST",
      headers: { Authorization: `Bearer ${this.cfg.apiKey}`, "Content-Type": "application/json" },
      body: JSON.stringify({
        model: this.cfg.chatModel,
        temperature: 0,
        messages,
        response_format: this.cfg.structuredOutputs
          ? { type: "json_schema", json_schema: EXTRACTION_JSON_SCHEMA }
          : { type: "json_object" },
      }),
    }));
    const body = await res.json() as {
      choices?: Array<{ message?: { content?: unknown; refusal?: unknown } }>;
      usage?: { prompt_tokens?: number; completion_tokens?: number };
    };
    const content = body.choices?.[0]?.message?.content;
    if (typeof content !== "string") throw new ProviderError(502, false);
    return {
      content,
      inputTokens: body.usage?.prompt_tokens ?? 0,
      outputTokens: body.usage?.completion_tokens ?? 0,
    };
  }
}
