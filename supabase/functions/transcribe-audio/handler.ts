import type { Backend } from "../_shared/backend.ts";
import type { AiProvider } from "../_shared/provider.ts";
import { ProviderError } from "../_shared/provider.ts";
import { HttpError } from "../_shared/errors.ts";
import { idempotencyKey, isValidTimezone, json } from "../_shared/http.ts";
import { authed } from "../_shared/handler.ts";
import { type Prices, transcriptionCost } from "../_shared/cost.ts";

export const MAX_BYTES = 25 * 1024 * 1024; // provider upload limit
const ALLOWED_MIME = new Set([
  "audio/mp4",
  "audio/m4a",
  "audio/x-m4a",
  "audio/aac",
  "audio/mpeg",
  "audio/wav",
  "audio/webm",
  "audio/ogg",
  "application/octet-stream",
  "",
]);
// Highest bitrate we accept for a claimed duration (bytes/second). The app
// records at 32 kbps; this rejects clients that under-report duration to
// dodge quotas.
const MAX_BYTES_PER_SECOND = 24000;

export interface Deps {
  backend: Backend;
  provider: () => AiProvider;
  prices: Prices;
  origins: string[];
}

export function makeHandler(d: Deps) {
  return authed(d.backend, d.origins, async ({ req, userId }) => {
    const key = idempotencyKey(req);
    const ct = req.headers.get("content-type") ?? "";
    if (!ct.startsWith("multipart/form-data")) throw new HttpError(415, "multipart_required");
    const len = Number(req.headers.get("content-length") ?? 0);
    if (len > MAX_BYTES + 64 * 1024) throw new HttpError(413, "too_large");

    const form = await req.formData();
    const audio = form.get("audio");
    if (!(audio instanceof File) || audio.size === 0) throw new HttpError(400, "audio_missing");
    if (audio.size > MAX_BYTES) throw new HttpError(413, "too_large");
    if (!ALLOWED_MIME.has(audio.type)) throw new HttpError(415, "unsupported_audio");
    const durationMs = Number(form.get("duration_ms"));
    if (!Number.isFinite(durationMs) || durationMs < 500 || durationMs > 600_000) {
      throw new HttpError(400, "invalid_duration");
    }
    const seconds = Math.ceil(durationMs / 1000);
    if (audio.size / seconds > MAX_BYTES_PER_SECOND) throw new HttpError(400, "duration_mismatch");
    const timezone = String(form.get("timezone") ?? "");
    if (!isValidTimezone(timezone)) throw new HttpError(400, "invalid_timezone");
    const retain = form.get("retain_audio") === "true";
    const hint = form.get("language_hint");

    const r = await d.backend.reserve(userId, "transcription", key, seconds);
    if (r.replay) return json(r.result);

    const provider = d.provider();
    let out;
    try {
      out = await provider.transcribe(audio, "capture.m4a", typeof hint === "string" ? hint : undefined);
    } catch (e) {
      const status = e instanceof ProviderError ? e.status : 0;
      await d.backend.complete(r.jobId, {
        success: false,
        errorCode: `provider_${status}`,
        // A failed call may still be billed; record an upper-bound estimate.
        provider: provider.name,
        model: provider.sttModel,
        audioSeconds: status >= 500 ? 0 : seconds,
        costUsd: status >= 500 ? 0 : transcriptionCost(d.prices, seconds),
      });
      throw new HttpError(502, "transcription_failed");
    }

    const result = { transcript: out.text.trim(), language: out.language };
    const now = new Date().toISOString();
    let storagePath: string | null = null;
    if (retain) {
      // Only stored when the user explicitly enabled audio retention.
      storagePath = `${userId}/${r.jobId}.m4a`;
      await d.backend.uploadAudio(storagePath, audio);
    }
    await d.backend.saveRecording({
      id: r.jobId,
      user_id: userId,
      storage_path: storagePath,
      mime_type: audio.type === "audio/x-m4a" || !audio.type || audio.type === "application/octet-stream"
        ? "audio/mp4"
        : audio.type,
      size_bytes: audio.size,
      duration_ms: Math.round(durationMs),
      timezone,
      recorded_at: now,
      retain_audio: retain,
      audio_deleted_at: retain ? null : now,
      status: "transcribed",
    });
    await d.backend.saveTranscription({
      recording_id: r.jobId,
      user_id: userId,
      text: result.transcript.slice(0, 20000),
      language: result.language,
      provider: provider.name,
      model: provider.sttModel,
    });
    await d.backend.complete(r.jobId, {
      success: true,
      result,
      provider: provider.name,
      model: provider.sttModel,
      audioSeconds: seconds,
      costUsd: transcriptionCost(d.prices, seconds),
    });
    return json(result);
  });
}
