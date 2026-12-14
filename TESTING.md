# Testing

All results below were produced by actually running the commands in the development container
(Linux, Flutter 3.50.3 / Dart 3.14.3, PostgreSQL 16, Deno 2.9.9, Node 22). Last run: 2026-12-14.

| Suite | Command | Result |
|---|---|---|
| Flutter static analysis | `cd apps/mobile && flutter analyze` | ✅ No issues |
| Flutter formatting | `dart format --set-exit-if-changed lib test` | ✅ 0 changes |
| Flutter tests | `flutter test` | ✅ `flutter test --exclude-tags native`: 406 passed, 2 skipped (2 documented Arabic parser limitations) |
| On-device Whisper (real whisper.cpp + real models) | `LD_LIBRARY_PATH=… VOICEMIND_WHISPER_MODELS=… flutter test test/native` | ✅ `offline_whisper_native_test`: 8 passed, 1 skipped; `arabic_stt_eval_test` passed on 30 FLEURS ar_eg clips (+ keyword-recall report when `VOICEMIND_STT_EVAL_DIR` is set) |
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
- `native/arabic_stt_eval_test.dart` (tag `native`): Arabic WER/CER, non-Arabic-output rate, latency and peak
  memory per model, with forced `ar` vs `auto`. Needs reference audio (below).
- `unit/arabic_parsing_test.dart` (77 tests): Arabic normalization, every temporal and task expression in the
  Arabic spec, and more time forms (وربع، غير ربع، وثلث، دقايق، سوايع، ظهرا). Also Darija → standard-Arabic
  titles, «و» conjunction vs و-initial words, the spec's multi-intent example, and clarification behaviour.
- `eval/arabic_eval_test.dart`: 200 Arabic cases run as 200 individual tests, plus the held-out report and the
  aggregate report (below).
- `unit/offline_transcription_test.dart` → *language settings reach the engine unchanged*: for each setting it
  checks the whisper.cpp code (`ar` for Arabic and Darija, `auto` only for automatic/mixed), `translate=false`
  and no prompt. Also memory gating of Small.
- `data/pipeline_test.dart` → re-transcription with a forced language on the same recording, audio kept until
  the transcript is organized, then deleted.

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

## Arabic speech-to-text benchmark (real engine)
```bash
./scripts/fetch_whisper_models.sh tiny base small
cd apps/mobile
LD_LIBRARY_PATH=$PWD/.whisper-host VOICEMIND_WHISPER_MODELS=$PWD/.whisper-models \
  VOICEMIND_AR_EVAL_DIR=/folder/with/manifest.tsv+wavs flutter test test/native/arabic_stt_eval_test.dart --tags native
```
Real Arabic speech: 30 utterances from **Google FLEURS `ar_eg` dev** (CC-BY-4.0: Egyptian speakers reading MSA,
339.7 s of audio; not committed). Run on 2026-12-14 with `test/native/arabic_stt_eval_test.dart` on a Linux
container (4 vCPU, 3 threads; **not a phone**). Before WER/CER, diacritics, punctuation and alef/taa/yaa
variants are normalized.

| Model | Language | WER | CER | Output not in Arabic script | Transcribe time (RTF) | Process peak RSS |
|---|---|---|---|---|---|---|
| tiny | `ar` (forced) | 0.624 | 0.240 | 0/30 | 22.9 s (0.067) | 340 MB |
| tiny | `auto` | 0.632 | 0.290 | **2/30** (detected Hebrew, Latin) | 37.3 s (0.110) | 353 MB |
| base | `ar` (forced) | 0.509 | 0.192 | 0/30 | 42.6 s (0.125) | 488 MB |
| base | `auto` | 0.524 | 0.226 | **1/30** | 70.0 s (0.206) | 493 MB |
| small | `ar` (forced) | **0.278** | **0.090** | 0/30 | 147.5 s (0.434) | 954 MB |
| small | `auto` | 0.278 | 0.090 | 0/30 | 255.5 s (0.752) | 956 MB |

- Forcing `ar` removed every wrong-script output.
- Forcing `ar` lowered CER, and it cut transcription time by 39–42% because the detection pass is skipped.
- Small more than halves the errors of Tiny.
- Peak RSS is the whole test process, cumulative within the run (models run in the order tiny → base → small).
- These figures are clean read MSA. Phone recordings, noise and **Darija** will be worse. **Darija speech was not
  evaluated**: no licensed recordings were available.

## Arabic, Darija and code-switched extraction
Datasets (reference Monday 2026-12-14 09:30 Africa/Casablanca, ground truth = correct interpretation, written by
hand):
- `supabase/tests/eval/arabic_extraction_cases.json`: 200 cases (70 MSA, 80 Darija incl. 11 Arabizi, 30
  Arabic-French, 20 Arabic-English), generated in review form by hand. Stricter than the general eval: **extra
  items are errors**, so a shopping list split into tasks fails. Exact titles are checked for the spec example.
- `supabase/tests/eval/arabic_heldout_cases.json`: 40 cases written **after** the rules were frozen, scored once,
  and never used for tuning.

```bash
cd apps/mobile && flutter test test/eval/arabic_eval_test.dart   # → build/arabic_eval_report.json, build/arabic_heldout_report.json
```

**On-device LocalRuleParser (not AI)**, last run 2026-12-14:

| Metric | Development set (200) | Held-out (40) |
|---|---|---|
| Fully correct cases (no missing/extra item, all fields right) | **198/200 (0.99)** | **38/40 (0.95)** |
| Intent recall / precision (item type) | 0.99 / 0.99 | 0.976 / 0.976 |
| Date accuracy (matched items) | 126/126 | 24/25 |
| Time accuracy | 65/65 | 15/15 |
| Recurrence accuracy | 13/13 | 4/4 |
| Clarification flag accuracy | 5/5 | (not tested) |
| Title accuracy (keyword or exact) | 165/165 | 34/34 |
| Shopping items found / exact item count | 64/64 · 25/25 | 15/15 · 6/6 |
| By language (fully correct) | MSA 70/70 · Darija 79/80 · Ar-Fr 29/30 · Ar-En 20/20 | MSA 8/10 · Darija 15/15 · Ar-Fr 8/8 · Ar-En 7/7 |
| Parse time | ≈ 4 ms per case (Linux container, includes regex compilation on first use) | |

⚠️ **How to read these numbers.**
- The development set was used to find and fix parser bugs: the first run scored 190/200, and the fixes then
  raised it. It measures regression, not real-world accuracy.
- The held-out set (0.95) is the honest estimate for *typed or correctly transcribed* text in the covered
  styles.
- Neither set contains real users' sentences. Both were written by the developer, so real speech will score
  lower, especially after STT errors.
- Known failures:
  - «غدا مع صاحبي» meaning *lunch* («غداء» transcribed without hamza).
  - «anniversaire» and «حفل زفاف» are not event keywords.
  - A deadline («قبل نهاية الشهر») only attaches to the last of two coordinated tasks.

The pre-existing 120-case multilingual eval (below) is unchanged at 112/120.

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
