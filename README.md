# VoiceMind

**Speak your mind. Organize your life.**

VoiceMind is an AI voice productivity app (iOS and Android). It turns unstructured speech in English, French,
Arabic, Spanish, Moroccan Darija (beta) or a mix of them into tasks, events, reminders, notes, ideas and
shopping lists. **The user reviews, edits and approves everything before it's saved.**

> "VoiceMind" is a working name until trademark, domain and store availability are verified.
> Status: pre-release. See [PROGRESS.md](PROGRESS.md) for exactly what has been built and verified.

## Repository
```
apps/mobile        Flutter app (Riverpod, GoRouter, Drift, Freezed, Dio, RevenueCat, Supabase)
apps/website       Next.js 16 + Tailwind 4 landing page (EN/FR/AR, waitlist mode)
supabase/          migrations, Edge Functions (Deno), DB tests, eval dataset, seed
docs/              architecture, api, product, deployment, security, legal (drafts), marketing
branding/          logo SVGs and brand guidelines
scripts/           DB test runner, eval dataset builder, brand assets, financial simulation, Whisper model/host-lib tools
.github/workflows  CI for mobile, backend, website and scripts
```

## Quick start (no accounts, no keys)
```bash
cd apps/mobile
flutter pub get
flutter run          # Demo mode: fully on-device, clearly labelled
```
Demo mode stores everything locally (SQLite). Text is organized by the **basic offline parser (not AI)**.

**Offline speech-to-text:** voice is transcribed **on the device** with whisper.cpp (multilingual Whisper
*tiny* or *base*). The first time, the app asks before downloading the model (75 or 141 MB from Hugging Face).
After that it works in airplane mode: record → automatic transcript (editable) → offline parser → review →
saved locally, with no account and no API call. Settings → Transcription controls the engine, automatic
language detection, the language (EN/FR/AR/ES, Darija and mixed are experimental), the model and storage.
Typing stays available as a fallback. Details: [docs/architecture/offline-transcription.md](docs/architecture/offline-transcription.md).

Accounts and purchases show as unavailable. Nothing is faked.

To connect a backend, see [docs/deployment/README.md](docs/deployment/README.md).

## Tests
```bash
cd apps/mobile && flutter analyze && flutter test        # unit, data, widget, multilingual eval
./scripts/build_whisper_host.sh && ./scripts/fetch_whisper_models.sh   # then run test/native (real whisper.cpp), see TESTING.md
./scripts/test_db.sh                                     # migrations + RLS/quota/billing (PostgreSQL 15+)
cd supabase/functions && deno test --allow-env tests/    # Edge Functions
cd apps/website && npm ci && npm test && npm run build   # website
```
Details and latest results: [TESTING.md](TESTING.md).

## Documentation
| | |
|---|---|
| [ARCHITECTURE.md](ARCHITECTURE.md) | system design, AI pipeline, offline sync |
| [docs/architecture/offline-transcription.md](docs/architecture/offline-transcription.md) | on-device Whisper: flow, models, errors, performance, **licenses** |
| [SECURITY.md](SECURITY.md) | security and privacy model |
| [TESTING.md](TESTING.md) | test strategy and results |
| [ROADMAP.md](ROADMAP.md) / [PROGRESS.md](PROGRESS.md) | plan and verified status |
| [NEXT_STEPS.md](NEXT_STEPS.md) | founder's launch checklist |
| [docs/api/edge-functions.md](docs/api/edge-functions.md) | server API |
| [docs/architecture/database.md](docs/architecture/database.md) | schema and ERD |
| [docs/product/financial-simulation.md](docs/product/financial-simulation.md) | unit economics (assumptions) |
| [docs/legal/](docs/legal/) | privacy policy, terms, etc. (**drafts, need legal review**) |
| [docs/marketing/](docs/marketing/) | store listings, ASO, launch kit, video scripts |
| [AGENTS.md](AGENTS.md) | rules for contributors and coding agents |
