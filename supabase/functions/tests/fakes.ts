import type { Backend, CompleteArgs, Reservation } from "../_shared/backend.ts";
import type { AiProvider, ChatOutput, TranscriptionOutput } from "../_shared/provider.ts";
import { HttpError, mapReserveError } from "../_shared/errors.ts";

export class FakeBackend implements Backend {
  reserveError: string | null = null;
  jobs = new Map<string, { id: string; result?: unknown; status: string }>();
  completed: Array<{ jobId: string } & CompleteArgs> = [];
  recordings: Record<string, unknown>[] = [];
  transcriptions: Record<string, unknown>[] = [];
  items: Record<string, unknown>[] = [];
  uploads: string[] = [];

  userIdFromToken(token: string): Promise<string> {
    if (token !== "good-token") return Promise.reject(new HttpError(401, "unauthorized"));
    return Promise.resolve("11111111-1111-1111-1111-111111111111");
  }
  reserve(_u: string, _k: string, key: string): Promise<Reservation> {
    if (this.reserveError) return Promise.reject(mapReserveError(this.reserveError));
    const j = this.jobs.get(key);
    if (j?.status === "succeeded") return Promise.resolve({ jobId: j.id, replay: true, result: j.result });
    const id = j?.id ?? crypto.randomUUID();
    this.jobs.set(key, { id, status: "reserved" });
    return Promise.resolve({ jobId: id, replay: false });
  }
  complete(jobId: string, a: CompleteArgs): Promise<void> {
    this.completed.push({ jobId, ...a });
    for (const j of this.jobs.values()) {
      if (j.id === jobId) {
        j.status = a.success ? "succeeded" : "failed";
        j.result = a.result;
      }
    }
    return Promise.resolve();
  }
  saveRecording(r: Record<string, unknown>) {
    this.recordings.push(r);
    return Promise.resolve();
  }
  saveTranscription(r: Record<string, unknown>) {
    this.transcriptions.push(r);
    return Promise.resolve();
  }
  saveExtractedItems(rows: Record<string, unknown>[]) {
    this.items.push(...rows);
    return Promise.resolve();
  }
  uploadAudio(path: string) {
    this.uploads.push(path);
    return Promise.resolve();
  }
}

export class FakeProvider implements AiProvider {
  name = "fake";
  sttModel = "stt";
  chatModel = "chat";
  chatReplies: string[] = [];
  chatCalls: Array<Array<{ role: string; content: string }>> = [];
  transcript = "Tomorrow meeting with Sarah at 10";
  transcribeCalls = 0;
  transcribe(): Promise<TranscriptionOutput> {
    this.transcribeCalls++;
    return Promise.resolve({ text: this.transcript, language: "en" });
  }
  chatJson(messages: Array<{ role: string; content: string }>): Promise<ChatOutput> {
    this.chatCalls.push([...messages]);
    return Promise.resolve({ content: this.chatReplies.shift() ?? "{}", inputTokens: 1000, outputTokens: 200 });
  }
}

export const PRICES = { sttPerMinuteUsd: 0.006, inputPerMTokUsd: 0.5, outputPerMTokUsd: 2 };
