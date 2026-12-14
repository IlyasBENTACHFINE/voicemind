# Changelog

All notable changes. Format: [Keep a Changelog](https://keepachangelog.com); versions follow SemVer.

## [Unreleased] — 0.1.0 (pre-release)
### Added
- **Arabic and Moroccan Darija processing** (on-device rules, not AI):
  - Normalization covers diacritics, tatweel, alef/taa-marbuta/alef-maqsura variants, Arabic-Indic and
    Persian digits and letters, Arabic punctuation, and the attached conjunction «و»/«ف». A lexicon keeps
    «ورق», «والدي» and «والنصف» whole.
  - Darija and MSA time expressions: «مع العشرة دالصباح», «مع جوج ديال العشية», «من هنا لنص ساعة»,
    «من بعد ساعتين», «الجمعة الجاية», «الاثنين المقبل», «كل نهار», «الثالثة إلا ربع», «والنصف», «قبل الجمعة»
    (deadline), and more.
  - Darija task and reminder triggers: خاصني، خصني، بغيت، فكرني، ذكرني، ما تنسانيش، عندي، غادي نمشي.
  - Darija verb titles become standard Arabic («نعيط لمراتي» → «الاتصال بزوجتي»). Names and the original
    sentence are kept.
- **Whisper Small (optional, 465 MB)**: verified SHA-256, explicit large-download warning, and offered only on
  devices with ≥ 3.5 GB of memory (physical RAM from /proc/meminfo on Android and `ProcessInfo` on iOS).
- **"Wrong language? Transcribe again in…"** on the transcript review: re-runs whisper.cpp on the same
  recording with a forced language.
- Tests: 200-case Arabic extraction dataset (70 MSA, 80 Darija, 30 Arabic-French, 20 Arabic-English) run as
  200 individual tests, a 40-case held-out set, 77 Arabic unit tests, a native Arabic WER/CER benchmark, and
  language-propagation tests.
### Fixed
- Arabic speech could come out in English: automatic language detection on small models misreads Arabic.
  «العربية» and «الدارجة» now force the `ar` token, translation is explicitly disabled
  (`is_translate=false`), and the settings explain the risk when automatic detection is on.
- Removed the Darija and mixed-language primer prompts. They contained sample personal content (names, items),
  and with `max_context=0` whisper.cpp ignored them anyway.
- Hamza on names («أحمد», «إيمان») is no longer stripped from item titles.
- Conjunction «و» is no longer split from words that start with و.
- **Offline speech-to-text** with whisper.cpp (`whisper_ggml` 2.14.1, whisper.cpp v1.9.5): multilingual Whisper
  tiny/base. Consent-first model download with progress, resume (HTTP Range), SHA-256 verification, deletion,
  re-download and verify. WAV 16 kHz recording in on-device mode; pure-Dart PCM conversion, resampling and
  silence gate; inference in a background isolate with idle/background model release; editable transcript step;
  stages "Loading speech model / Transcribing audio / Organizing your thoughts / Ready for review". Handles
  empty audio, silence, missing model, interrupted downloads, insufficient storage, failures and unsupported
  devices. Transcription settings screen (engine, auto language detection, language incl. experimental Darija
  and mixed, model, storage). EN/FR/AR strings. Open-source licenses page.
- Speech-style parsing: "p.m."/"a.m." no longer split sentences; "by milk, eggs…" is repaired to "buy" in
  speech transcripts only.
### Changed
- On-device captures keep the raw audio until the transcript is confirmed (to allow re-transcription), then
  delete it (unless audio retention is on). Previously it was deleted right after transcription.
- iOS deployment target 15.0 → 15.6 and Android NDK pinned to 29.0.13113456 (required by whisper_ggml).
- Flutter app: onboarding, auth (email, reset, Google, Apple, guest), dashboard, recording (pause/resume,
  waveform, interruptions, limits), manual input, AI processing stages, review/edit/approve, tasks (subtasks,
  recurrence), calendar (day/week/month, ICS export), notes (Markdown, tags, favorites, archive), reminders (local
  notifications, snooze), shopping lists, voice history with playback, global search, statistics, paywall, settings
  (language, theme, notifications, audio retention, analytics opt-in, export JSON/PDF, delete account/local data).
- EN/FR/AR localization with RTL.
- Offline-first Drift database, capture queue, Pro-only cloud sync with last-writer-wins.
- On-device multilingual rule parser (EN/FR/AR/Darija/ES), always labelled "not AI".
- Supabase schema (22 tables + private config), RLS, quotas, idempotency, kill switch, budget alerts, RevenueCat
  event handling; 7 Edge Functions with an OpenAI-compatible provider abstraction.
- Next.js website (EN/FR/AR), legal drafts, brand assets, marketing kit, financial simulation, CI workflows.
- Tests: 56 Flutter, 23 Deno, 51 SQL assertions, 5 website; 120-case multilingual eval dataset.
- Supabase session persisted in Keychain/Keystore (`SecureSessionStorage`).
- Ads abstraction (`AdsService`), prepared and inactive (`NoAdsService`).

### Fixed
- Impossible dates accepted by the extraction validator.
- Undated events saved with an invented date.
- RevenueCat events for unknown users violating a foreign key.
- RevenueCat identity never linked to the signed-in user.
