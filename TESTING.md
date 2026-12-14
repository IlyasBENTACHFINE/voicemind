# Testing

All results below were produced by actually running the commands in the development container
(Linux, Flutter 3.50.3 / Dart 3.14.3, PostgreSQL 16, Deno 2.9.9, Node 22). Last run: 2026-12-14.

| Suite | Command | Result |
|---|---|---|
| Flutter static analysis | `cd apps/mobile && flutter analyze` | ✅ No issues |
| Flutter formatting | `dart format --set-exit-if-changed lib test` | ✅ 0 changes |
| Flutter tests | `flutter test` | ✅ 114 passed, 9 skipped (native tests need the env below) |
| On-device Whisper (real whisper.cpp + real models) | `LD_LIBRARY_PATH=… VOICEMIND_WHISPER_MODELS=… flutter test test/native` | ✅ 8 passed (+ keyword-recall report when `VOICEMIND_STT_EVAL_DIR` is set) |
| Database (migrations, RLS, quotas, billing) | `./scripts/test_db.sh` | ✅ 2 suites, 51 assertions |
| Edge Functions | `cd supabase/functions && deno test --allow-env tests/` | ✅ 23 passed; `deno lint`, `deno fmt --check`, `deno check` clean |
| Website | `cd apps/website && npm test && npm run typecheck && npm run build` | ✅ 5 passed; typecheck clean; 22 static pages built |
| Website visual smoke | Playwright screenshots of `/en` (light, desktop) and `/ar` (dark, mobile, RTL) | ✅ no console errors |
| Scripts | `python3 scripts/financial_simulation.py`, `python3 scripts/build_eval_dataset.py` | ✅ run, self-checks pass |

**Not executed** (not possible in this container): Android/iOS builds (no Xcode, no Android SDK; the on-device
Whisper native build for iOS/Android is therefore untested), runs on simulators or devices, real
Supabase/AI/RevenueCat/Firebase integrations, GitHub Actions workflows (written, not run), screen-reader audits.

## Flutter test layout (`apps/mobile/test`)
- `unit/temporal_resolver_test.dart`: relative days in 5 languages, weekdays, time formats (incl. Darija `f 10`
  and Arabic hour words), relative offsets across midnight, explicit/US/ambiguous/impossible dates, periods,
  recurrence, inferred dates, DST.
- `unit/parser_and_validator_test.dart`: spec examples (EN; Darija/FR mix), priority stripping, never inventing
  dates, prompt-injection text as data, empty/filler input, validator clamps, JSON contract.
- `unit/privacy_and_utils_test.dart`: analytics param whitelist, log redaction, secure session storage, ads inactive, recurrence month-end clamping,
  plan limits, entitlement parsing.
- `data/pipeline_test.dart` (in-memory SQLite): cloud pipeline with audio deletion, retention, offline queue →
  processPending, demo needs-transcript → local parser, quota (non-retryable), server error (retryable, attempts),
  invalid AI output sanitized, empty recording rejected without a server call, commit of every item type with
  timezone-correct instants and notification scheduling, undated events not given invented dates, recurring task
  completion with subtasks, soft delete + dirty, reminder scheduling/snooze.
- `widget/app_smoke_test.dart`: onboarding on fresh install, dashboard in demo mode, tasks tab, French and Arabic (RTL).
- `eval/extraction_eval_test.dart`: multilingual evaluation (below).
- `unit/pcm_audio_test.dart`: WAV decoding (8/16/24-bit, float, stereo, unfinished header), 44.1 kHz → 16 kHz
  resampling (frequency preserved), silence/noise detection, trimming, canonical whisper.cpp format.
- `unit/model_store_test.dart` (local HTTP server): download + progress, interruption → resume with `Range`,
  server ignoring Range, corrupted download rejected, cancel keeps partial, tampered file caught by verify,
  wrong size, delete/storage, import, network error, ENOSPC → insufficient storage, production catalog values.
- `unit/offline_transcription_test.dart` (fake engine): conversion before inference, Darija/auto language
  mapping, missing model, empty/unreadable audio, silence gated before inference, non-speech-only output,
  unsupported platform / library load failure, engine errors, one inference at a time + idle release, thread
  count, transcript cleanup, "by"→"buy" repair and its non-triggers.
- `unit/speech_style_parsing_test.dart`: real Whisper outputs ("5 p.m.", "by milk") through cleanup + parser.
- `data/pipeline_test.dart` → *on-device transcription*: airplane mode end to end with no cloud call; offline
  user with a backend; cloud preferred but offline → on-device fallback; cloud path unchanged when online;
  missing model keeps audio; silence → manual typing; engine failure; audio retention.
- `widget/transcription_ui_test.dart`: settings defaults in a demo build, auto-detect off → languages, Darija
  experimental note, model switch, download consent dialog, Arabic RTL, editable transcript → organize with the
  edited text, missing-model and silence screens.
- `native/offline_whisper_native_test.dart` (tag `native`): **real whisper.cpp, real models**. Skipped unless
  configured (below).

## Offline speech-to-text (real engine)
```bash
./scripts/build_whisper_host.sh          # builds the plugin's whisper.cpp for this machine → apps/mobile/.whisper-host
./scripts/fetch_whisper_models.sh        # ggml-tiny.bin + ggml-base.bin, SHA-256 verified → apps/mobile/.whisper-models
cd apps/mobile
LD_LIBRARY_PATH=$PWD/.whisper-host VOICEMIND_WHISPER_MODELS=$PWD/.whisper-models flutter test test/native
# optional accuracy report: VOICEMIND_STT_EVAL_DIR=/folder/with/<id>.wav+<id>.kw → build/stt_eval_report.json
```
Verified on Linux x86_64 only. On macOS, build the dylib the same way and pass `WHISPER_GGML_LIB=<path>`
instead of `LD_LIBRARY_PATH` (not run here). Results from 2026-12-14 (4 vCPU, 3 threads):

| Test | Model | Audio | Time | Transcript |
|---|---|---|---|---|
| **Acceptance** (airplane mode, network blocked) | tiny | 5.0 s EN | 1.07 s | "remind me to call Sarah tomorrow at 5 p.m. by Milk, Exyn Bread." → reminder *Call Sarah* 2026-12-15 17:00 + shopping list |
| English | base | 5.0 s | 1.3 s | "Remind me to call Sarah tomorrow at 5 p.m. by milk, eggs and bread." |
| French, fixed language | tiny | 4.2 s | 0.55 s | "De ma dizure rendez-vous chez le dentiste. Achaitez du pain et du lès." |
| French, auto-detected (p = 0.74) | base | 4.2 s | 2.2 s | "Demain à 10h, rendez-vous chez le dentiste. Heter du pain et du laisse." |
| Spanish | tiny | 4.3 s | 0.52 s | "…con el equipo, comprarle cheipan." |
| Arabic (eSpeak robotic voice) | base | 8.1 s | 1.9 s | Arabic script returned; words mostly wrong (robotic voice) |
| Silence (3 s) | tiny | | 0 s | rejected before inference |

Fixtures are synthetic voices with clear licenses (`test/fixtures/speech/README.md`). Keyword recall on 10
additional neural-TTS sentences is in docs/architecture/offline-transcription.md. It is not an accuracy benchmark,
and there's no Darija or mixed-language speech yet.

## Multilingual extraction evaluation
Dataset: `supabase/tests/eval/extraction_cases.json` (120 cases: EN 44, FR 26, AR 15, Darija 15, ES 10, mixed 10),
generated by `scripts/build_eval_dataset.py`, reference time Monday 2026-12-14 09:30 Africa/Casablanca.
Expectations describe the correct interpretation, not the implementation's output.

**On-device LocalRuleParser** (not AI), last run:

| Metric | Value |
|---|---|
| Fully correct cases | 112 / 120 (93.3%) |
| Item type recall | 93.7% |
| Field accuracy on matched items | 100% |
| By language | EN 37/44 · FR 26/26 · AR 15/15 · Darija 15/15 · ES 10/10 · Mixed 9/10 |

⚠️ **This score is optimistic.** The dataset was written while the parser was being developed, and the parser was
tuned against failures found by it. It measures regression, not accuracy on real users' speech. In particular,
"15/15 Darija" does **not** mean Darija is solved: it covers 15 short, typed phrases. Real evaluation needs recorded
speech from native speakers through the cloud STT.

The same dataset is intended for the **cloud LLM pipeline** (`extract-items`). That eval needs an AI key and
**has not been run**. Next step: a script that posts each case to the function and scores it with the same rules.

Remaining known parser failures (CI writes the full report to `build/eval_report.json`): imperative tasks that
mention an event word ("Prepare the presentation for the meeting"), multi-day recurrences ("every Monday and
Wednesday"), comma-only enumerations of tasks, bare "Remind me", sport/activity events without event keywords, and
instruction-like text kept as a task.

## Database tests
`scripts/test_db.sh` creates a throwaway PostgreSQL cluster, applies a small Supabase shim (roles, `auth.users`,
`auth.uid()`), all migrations and the seed, then runs `supabase/tests/db/*_test.sql`. Covered: auto-provisioning,
isolation between two users (read/update), `user_id` spoofing, Pro-only sync writes, expired Pro keeps read access,
LWW (stale vs newer vs upsert), soft delete + change feed, no hard delete, no client writes to subscriptions,
privileged functions not callable by clients, config unreadable, anon limited to plans, cross-user parent
rejection, monthly quotas, too-long recordings, idempotent replay, failed jobs not counted plus retries, rate
limit, kill switch, budget ceiling + alerts, RevenueCat purchase/trial/duplicate/out-of-order/cancel/expire/
unknown user, Pro quota uplift, account-deletion cascade.
A deliberately broken assertion makes the runner exit non-zero (verified).

## Bugs found by tests (fixed)
- Validator accepted impossible dates like `2026-13-45` (`DateTime.tryParse` rolls over).
- Approving an undated event saved it at "now" (an invented date). The review now requires a date, and commit falls back to an undated task.
- RevenueCat events for unknown/deleted users failed on a foreign key.
- Widget tests: Drift close under fake async (test harness issue, documented in the test).
- Note: the bundled `timezone` database places Africa/Casablanca at UTC+0 in December 2026, while current IANA
  rules say UTC+1. Tests derive expectations from the same database; the app uses the device-provided IANA name
  and the package data. Keep the `timezone` package updated.
- Real Whisper output broke the parser: "5 p.m." was split into sentences at its dots ("Call Sarah p"). The parser
  now normalizes a.m./p.m. (found by the airplane-mode acceptance test against the real engine).
- Whisper writes "buy milk" as "by milk" (homophone), so the shopping list was missed. Speech transcripts now
  repair a clause-initial "by" that introduces a list (never "by Friday", "by 5", "by the way").
- Passing a closure that captured the service to `Isolate.run` failed ("object is unsendable"). The conversion
  now runs from a top-level function.
