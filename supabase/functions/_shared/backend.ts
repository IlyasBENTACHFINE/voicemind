// Data access used by the functions, behind an interface so handlers can be
// unit-tested without a database.
import { createClient, type SupabaseClient } from "@supabase/supabase-js";
import { HttpError, mapReserveError } from "./errors.ts";

export interface Reservation {
  jobId: string;
  replay: boolean;
  result?: unknown;
}

export interface CompleteArgs {
  success: boolean;
  result?: unknown;
  errorCode?: string;
  provider?: string;
  model?: string;
  audioSeconds?: number;
  inputTokens?: number;
  outputTokens?: number;
  costUsd?: number;
}

export interface Backend {
  /** Verifies the user's JWT; returns their id. */
  userIdFromToken(token: string): Promise<string>;
  reserve(
    userId: string,
    kind: "transcription" | "extraction",
    key: string,
    audioSeconds: number,
  ): Promise<Reservation>;
  complete(jobId: string, args: CompleteArgs): Promise<void>;
  saveRecording(row: Record<string, unknown>): Promise<void>;
  saveTranscription(row: Record<string, unknown>): Promise<void>;
  saveExtractedItems(rows: Record<string, unknown>[]): Promise<void>;
  uploadAudio(path: string, audio: Blob): Promise<void>;
}

export function serviceClient(): SupabaseClient {
  const url = Deno.env.get("SUPABASE_URL");
  const key = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY");
  if (!url || !key) throw new HttpError(500, "internal", "supabase env missing");
  return createClient(url, key, { auth: { persistSession: false, autoRefreshToken: false } });
}

export class SupabaseBackend implements Backend {
  constructor(private db: SupabaseClient = serviceClient()) {}

  async userIdFromToken(token: string): Promise<string> {
    const { data, error } = await this.db.auth.getUser(token);
    if (error || !data.user) throw new HttpError(401, "unauthorized");
    // Anonymous (guest) sessions cannot use cloud AI: quotas need an account.
    if ((data.user as { is_anonymous?: boolean }).is_anonymous) throw new HttpError(403, "account_required");
    return data.user.id;
  }

  async reserve(userId: string, kind: "transcription" | "extraction", key: string, audioSeconds: number) {
    const { data, error } = await this.db.rpc("reserve_ai_job", {
      p_user: userId,
      p_kind: kind,
      p_idempotency_key: key,
      p_audio_seconds: audioSeconds,
    });
    if (error) throw mapReserveError(error.message);
    const r = data as { job_id: string; replay: boolean; result?: unknown };
    return { jobId: r.job_id, replay: r.replay, result: r.result };
  }

  async complete(jobId: string, a: CompleteArgs) {
    const { error } = await this.db.rpc("complete_ai_job", {
      p_job: jobId,
      p_success: a.success,
      p_result: a.result ?? null,
      p_error_code: a.errorCode ?? null,
      p_provider: a.provider ?? null,
      p_model: a.model ?? null,
      p_audio_seconds: a.audioSeconds ?? 0,
      p_input_tokens: a.inputTokens ?? 0,
      p_output_tokens: a.outputTokens ?? 0,
      p_cost_usd: a.costUsd ?? 0,
    });
    if (error) throw new HttpError(500, "internal", error.message);
  }

  async saveRecording(row: Record<string, unknown>) {
    const { error } = await this.db.from("recordings").upsert(row);
    if (error) throw new HttpError(500, "internal", error.message);
  }

  async saveTranscription(row: Record<string, unknown>) {
    const { error } = await this.db.from("transcriptions").upsert(row, { onConflict: "recording_id" });
    if (error) throw new HttpError(500, "internal", error.message);
  }

  async saveExtractedItems(rows: Record<string, unknown>[]) {
    if (rows.length === 0) return;
    const { error } = await this.db.from("extracted_items").insert(rows);
    if (error) throw new HttpError(500, "internal", error.message);
  }

  async uploadAudio(path: string, audio: Blob) {
    const { error } = await this.db.storage.from("recordings").upload(path, audio, {
      contentType: audio.type || "audio/mp4",
      upsert: true,
    });
    if (error) throw new HttpError(500, "internal", error.message);
  }
}
