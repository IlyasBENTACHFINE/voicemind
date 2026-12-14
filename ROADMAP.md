# VoiceMind — Roadmap

Legend: ✅ implemented and tested here · 🟡 implemented, needs external setup or real-device verification · ⬜ not started.
Verified status and test results: [PROGRESS.md](PROGRESS.md), [TESTING.md](TESTING.md).

## Phase 1 — Foundation ✅
- ✅ Monorepo (`apps/mobile`, `apps/website`, `supabase`, `docs`, `scripts`, `.github`)
- ✅ Flutter 3.50 app (Android + iOS projects, bundle/application ID `com.voicemind.app`)
- ✅ Design system (palette, spacing, light/dark/system, reduced motion), adaptive navigation
- ✅ Drift database (soft delete, sync flags), EN/FR/AR localization with RTL, demo mode

## Phase 2 — Functional MVP ✅ (🟡 real-device audio QA)
- ✅ Onboarding, dashboard, manual input, review/edit/approve, tasks, notes, reminders, shopping, history, search, stats
- 🟡 Audio recording (permission, pause/resume, interruptions, limits): code complete, not run on a device here
- ✅ On-device rule parser (EN/FR/AR/Darija/ES), labelled "not AI"; 120-case eval (93% on its own dataset)

## Phase 3 — Backend ✅ (🟡 needs a Supabase project)
- ✅ Migrations: 22 public tables + private config, RLS, triggers, quotas, billing events (tested on Postgres 16)
- ✅ Edge Functions: transcribe-audio, extract-items, sync-subscription, delete-account, export-data, waitlist,
  revenuecat-webhook; OpenAI-compatible provider abstraction; usage/cost tracking (unit tested with fakes)
- ✅ Client sync (push dirty / pull by cursor, LWW on server); secure session storage
- 🟡 Auth with email/Google/Apple: code complete; providers must be configured; not run against a live project
- ⬜ Cloud extraction eval run against a real model

## Phase 4 — Premium features ✅ / ⬜
- ✅ Calendar views + ICS export · ✅ PDF export · ✅ Recurring tasks · ✅ Statistics (advanced Pro-gated)
- ⬜ Native device-calendar integration (write to iOS/Android calendars)
- ⬜ Server sync of preferences, devices, categories and tags (tables exist; client keeps them local)

## Phase 5 — Monetization ✅ (🟡 needs store products + RevenueCat)
- ✅ RevenueCat purchase/restore/management, store-localized prices, identity linked to the Supabase user
- ✅ Server entitlements, verified idempotent webhook, quotas, kill switch, budget ceiling
- ✅ Ads abstraction prepared, inactive
- 🟡 Sandbox purchase tests on devices

## Phase 6 — Commercial launch assets ✅
- ✅ Logo/icons/guidelines · ✅ Website (EN/FR/AR, waitlist mode) · ✅ Legal drafts (DRAFT) · ✅ Marketing kit
- ✅ Financial simulation (assumptions labelled)
- ⬜ Trademark/domain/store-name verification (founder)

## Phase 7 — Production readiness 🟡
- ✅ Automated tests (Flutter, SQL, Deno, website) · ✅ CI workflows written (🟡 not yet run on GitHub)
- 🟡 Release builds and signing on the founder's Mac
- ⬜ Real-device QA, accessibility audit with screen readers, recorded-speech Darija evaluation
- ⬜ Retention purge jobs, budget-alert delivery, certificate pinning decision, store rating prompt
