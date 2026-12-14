# Architecture

## Overview
```mermaid
flowchart LR
  subgraph Device["Flutter app (offline-first)"]
    UI[Screens] --> R[Riverpod providers]
    R --> DB[(Drift / SQLite)]
    R --> CP[CaptureProcessor]
    CP --> LP[LocalRuleParser<br/>offline, not AI]
    CP --> CC[CloudAiClient]
    R --> SY[SyncService]
    R --> BL[Billing: RevenueCat SDK]
    R --> NT[Local notifications]
  end
  subgraph Supabase
    EF[Edge Functions<br/>transcribe-audio · extract-items<br/>sync-subscription · delete-account<br/>export-data · waitlist · revenuecat-webhook]
    PG[(Postgres + RLS)]
    ST[(Storage: retained audio only)]
    AU[Auth]
  end
  CC -- JWT + Idempotency-Key --> EF
  SY -- PostgREST upsert/pull (RLS, Pro only) --> PG
  EF --> PG
  EF --> ST
  EF -- server-side key --> AI[OpenAI-compatible STT + LLM]
  BL --> RC[RevenueCat] -- verified webhook --> EF
  Web[Next.js website] -- waitlist --> EF
```

## Mobile app
- **Layers per feature**: `data/` (repositories, services), `domain/` (models, pure logic), `presentation/` (screens).
- **State**: Riverpod 3 (Notifier, AsyncNotifier, StreamProvider over Drift watch queries, so the UI is reactive).
- **Navigation**: GoRouter with a `StatefulShellRoute` (5 tabs), a NavigationRail at ≥840 px, and modal routes for record, type and paywall.
- **Persistence**: Drift. Every user record has a client UUID, `createdAt`, `updatedAt`, `deletedAt` (soft
  delete) and `dirty` (needs push). Captures persist every pipeline stage, so a crash or network loss never loses work.
- **Localization**: gen-l10n ARB files for EN, FR and AR (with RTL), ICU plurals including Arabic forms.
- **Config**: `--dart-define(-from-file)`; no secrets. Missing backend → demo mode.

## Voice/AI pipeline
```mermaid
sequenceDiagram
  participant U as User
  participant A as App
  participant F as Edge Function
  participant P as AI provider
  U->>A: record (AAC 16 kHz mono) or type
  A->>A: save capture (status recorded) and audio file
  A->>U: cloud-processing notice (first time)
  A->>F: transcribe-audio (Idempotency-Key k:t)
  F->>F: auth, validate size/duration, reserve_ai_job (kill switch, replay, rate, quota, budget)
  F->>P: speech-to-text (audio in memory)
  F-->>A: transcript (audio discarded unless retention on)
  A->>A: delete local audio unless retention on
  A->>F: extract-items (text, IANA tz, recorded_at, locale)
  F->>F: prompt with 14-day date table; transcript delimited as untrusted
  F->>P: chat completion (JSON schema), 1 repair attempt
  F->>F: sanitize (types, dates, enums, sizes), record usage cost
  F-->>A: items
  A->>A: validate again, store for review
  U->>A: edit / approve
  A->>A: commit (transaction) → tasks, events, reminders, notes, lists; schedule notifications
```
- **On-device transcription** (default in builds without a backend, or when the user chooses it): the recording
  is a 16 kHz PCM WAV, transcribed by whisper.cpp in a background isolate, then shown as an editable transcript
  before the offline parser (or cloud extraction, if chosen and online) runs. No audio leaves the device.
  If the user prefers cloud but is offline and a model is installed, the app falls back to on-device instead
  of queueing. Full design: [docs/architecture/offline-transcription.md](docs/architecture/offline-transcription.md).
- **Temporal interpretation** uses the recording timestamp and the user's IANA timezone, never "now" at processing time.
  The offline parser does calendar-field arithmetic in `TZDateTime` (DST-safe). The server gives the model an explicit
  date table to avoid weekday arithmetic errors.
- **Never invent**: missing dates stay null; undated events need a date in review before saving; ambiguous
  phrases ("next month", "05/06") are flagged.
- **Offline**: no network → capture queued; drained on reconnect or resume (sequential, max 6 attempts,
  stable idempotency keys). Typed text can be organized on-device with the rule parser (labelled).
- **Prompt injection**: transcript wrapped in delimiters that the user text cannot close; the system prompt
  forbids following embedded instructions; output must match the schema; the model has no tools and cannot act;
  everything is reviewed by the user.

## Sync
Push dirty rows (upsert by id, `client_updated_at` = device edit time), then pull by server `updated_at` cursor per
table. The server's `lww_guard` trigger skips stale updates; deletions are soft so they propagate. Sync runs only
for server-verified Pro users (enforced by RLS), on resume and connectivity regain. Guest → account: local data
stays on the device and is pushed by the first sync after subscribing.

## Monetization
RevenueCat SDK for purchase and restore (store-localized prices only). Entitlements are decided **on the server**
(`subscriptions` table updated by the verified webhook and `sync-subscription`) and read with
`get_my_entitlements()`. If the server can't be reached, the app falls back to Free. Plan limits live in the
`plans` table. An ads abstraction is intentionally not shipped; Pro promises "no ads".

## Cost controls
Per-user monthly quotas (recordings, audio minutes, text extractions), max recording length, per-minute and
per-day rate limits, a global monthly budget ceiling with 50/80/100% alerts, a kill switch, provider timeouts and
retries with backoff, idempotent replays, and failed jobs that don't consume quota.

See also `docs/architecture/database.md` and `docs/api/edge-functions.md`.
