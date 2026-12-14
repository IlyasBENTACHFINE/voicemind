# Progress

Updated after each milestone. Only verified facts here: "tested" means a command was actually run (see TESTING.md).

## Milestones
| # | Milestone | Status | Evidence |
|---|---|---|---|
| 1 | Flutter foundation: theme, routing, Drift, l10n EN/FR/AR, demo mode | ✅ | `flutter analyze` clean |
| 2 | MVP screens + voice/text pipeline + offline parser + review + local persistence | ✅ | 56 Flutter tests, widget tests incl. RTL |
| 3 | Tests + 120-case multilingual eval dataset; 2 real bugs fixed | ✅ | eval 112/120 (optimistic, see TESTING.md) |
| 4 | Supabase schema, RLS, quotas, billing, DB tests | ✅ | `scripts/test_db.sh`: 51 assertions pass |
| 5 | Edge Functions + client/server alignment (billing identity, 409, secure session) | ✅ | 23 Deno tests, lint/check clean |
| 6 | Website, legal drafts, brand assets | ✅ | website tests + `next build` + screenshots |
| 7 | Financial simulation, marketing kit, CI, docs | ✅ | scripts run; CI files written (not run on GitHub) |
| 8 | Offline speech-to-text (whisper.cpp via `whisper_ggml` 2.14.1; tiny/base multilingual; model manager; settings; EN/FR/AR UI) | ✅ code + host tests / ⏳ devices | 114 Flutter tests; 9 native tests against real whisper.cpp + real models incl. airplane-mode acceptance; **not built for iOS/Android here** |
| 9 | Arabic / Darija processing: forced `ar`, no translation, no prompt; optional Whisper Small with memory gate; re-transcribe in another language; Arabic normalization, Darija time/intent rules, standard-Arabic titles | ✅ code + host tests / ⏳ devices | 200-case Arabic eval 198/200 (dev set), 40-case held-out 38/40, 77 Arabic unit tests; real-speech WER/CER on FLEURS Arabic (TESTING.md); **no Darija speech evaluated** |

## What works end to end today (verified here)
- Demo mode app flow, at the code and test level: type text → on-device parser → review → approve → tasks, events,
  reminders (scheduled through the notification service), notes, shopping lists. Plus search, stats, export,
  localization and theme.
- Capture pipeline logic against a fake cloud client: transcription, extraction, audio deletion, retention,
  offline queue, quota, retries, invalid output.
- Database security model on PostgreSQL 16 with a Supabase shim.
- Edge Function handlers with fake backend/provider: auth, validation, quotas, idempotent replay, JSON repair,
  injection containment, retention, webhook auth.
- Website production build in three locales.

- **Offline voice (milestone 8)**, against the real whisper.cpp library and the real tiny/base models on Linux:
  WAV → 16 kHz PCM conversion → local Whisper → editable transcript → offline parser → items ready for review.
  Zero network access (enforced in the test). Model download, resume, integrity check, deletion and errors run
  against a local HTTP server.

## Not verified here (needs the founder's machine or accounts)
- Android/iOS builds, simulators, real devices (microphone, notifications, audio interruptions, OAuth redirects).
- **On-device Whisper on iOS/Android**: the native build (iOS 15.6 target, NDK 29), the `voicemind/files` Swift
  channel, latency, memory, thermals and battery on phones; real Hugging Face downloads on mobile networks.
- Live Supabase, AI provider, RevenueCat, Firebase, App Store/Play integrations.
- GitHub Actions runs.

## Known limitations
1. **Darija**:
   - The rule parser covers the Darija time, intent and verb vocabulary listed in TESTING.md.
   - It is evaluated on 80 + 15 typed developer-written cases and on no real users' sentences.
   - **Darija speech recognition is unmeasured**: no licensed Darija recordings were available. The FLEURS
     benchmark is read MSA.
   - Whisper has no Darija model; Darija decodes with the Arabic token. Marketed as beta.
2. **Cloud LLM accuracy unmeasured**: the eval runner for `extract-items` isn't written yet.
3. **Offline parser gaps**: multi-day recurrences, comma-only task lists, imperative tasks that mention events.
4. **On-device speech**: Darija and mixed-language transcription are experimental and **unmeasured on real
   speech**. Accuracy was measured only on synthetic voices (TESTING.md). The tiny model mishears more (e.g.
   "eggs and bread" → "Exyn Bread"). FFmpegKit (LGPL-3.0) ships as a transitive dependency and needs legal
   sign-off (docs/architecture/offline-transcription.md → Licenses).
5. **Calendar**: ICS export only; no native calendar write.
6. **Server tables unused by the client**: `user_preferences`, `devices`, `categories`, `tags`, `item_tags`
   (preferences, categories and tags are local only).
7. **Sync**: Pro-only; conflicts resolved per row (last writer wins), no field-level merge; no realtime push.
8. **PDF export**: the bundled PDF font may not render Arabic glyphs correctly (needs an embedded Arabic font).
9. **Android reminders** use inexact alarms (may fire a few minutes late; no exact-alarm permission requested).
10. **Ops**: no purge job for soft-deleted rows or old transcripts; budget alerts aren't delivered anywhere; no
    certificate pinning; no rating prompt; native launch screens use the platform default background.
11. **Timezone data**: the bundled `timezone` package places Africa/Casablanca at UTC+0 in Dec 2026 (IANA: +01);
    keep the package updated.
12. **Pricing** ($5.99 / $39.99, 7-day trial) and the financial model are unvalidated hypotheses.

## Production readiness
Not production-ready. It's a complete, tested pre-release codebase. Before launch: device QA, live integrations,
legal review, store setup and the items in NEXT_STEPS.md.
