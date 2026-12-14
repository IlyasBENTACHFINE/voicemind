# VoiceMind — Implementation Roadmap

Status legend: ✅ done · 🟡 partial / needs external setup · ⬜ not started

## Phase 1 — Foundation
- ✅ Monorepo layout (`apps/mobile`, `apps/website`, `supabase`, `docs`, `scripts`, `.github`)
- ✅ Flutter 3.50 stable scaffold (Android + iOS), `material_ui` package (Flutter ≥3.47 split)
- ✅ Design system (colors, spacing, typography, light/dark/system themes, reduced motion)
- ✅ Navigation (GoRouter, shell with bottom navigation, adaptive rail on tablets)
- ✅ Local database (Drift / SQLite) with soft deletion + sync flags
- ✅ Localization (English, French, Arabic with RTL)
- ✅ Demo mode (runs with zero external services; clearly labelled)

## Phase 2 — Functional MVP
- ✅ Onboarding (3 screens, skippable)
- ✅ Dashboard (greeting, date, today/overdue/upcoming, progress, recent captures, quick actions, mic)
- ✅ Audio recording (start/pause/resume/stop/cancel, waveform, permission, interruption, max duration)
- ✅ Manual text input
- ✅ Transcription adapter (cloud via Edge Function; offline queue)
- ✅ Structured extraction: cloud LLM (server) + on-device rule-based parser (offline/demo, labelled)
- ✅ Review screen (edit, dates, times, category, priority, remove, approve selected/all, correct & reprocess)
- ✅ Tasks (CRUD, complete/reopen, filter, sort, search, priorities, subtasks, recurrence)
- ✅ Notes (Markdown, categories, tags, favorites, archive, search)
- ✅ Local reminders (date/time, recurrence, snooze, permission management)

## Phase 3 — Backend
- ✅ Supabase migrations (21+ tables, RLS, triggers, functions)
- ✅ Authentication (email, reset, Google/Apple OAuth, guest + migration)
- ✅ Edge Functions (process-capture, revenuecat-webhook, sync-subscription, delete-account, export-data, waitlist)
- ✅ AI provider abstraction (OpenAI-compatible transcription + chat JSON-schema extraction)
- ✅ Usage tracking & cost estimation
- ✅ Cloud synchronization (push dirty rows, LWW guard trigger, pull by cursor)
- 🟡 Requires a real Supabase project + AI key to run end-to-end

## Phase 4 — Premium features
- ✅ Calendar (day/week/month, events CRUD, ICS export) — 🟡 native calendar write is a next step
- ✅ Shopping lists · ✅ Global search · ✅ Statistics · ✅ PDF export · ✅ Recurring tasks

## Phase 5 — Monetization
- ✅ RevenueCat adapter (offerings, purchase, restore, trial eligibility, management URL)
- ✅ Paywall with store-localized prices only (no hardcoded prices shown as real)
- ✅ Server-side entitlements, verified webhooks, idempotent events, quotas, kill switch
- 🟡 Requires App Store Connect / Play Console products + RevenueCat project

## Phase 6 — Commercial launch
- ✅ Brand identity (SVG logo, icons, guidelines) · ✅ Landing page (Next.js, waitlist mode)
- ✅ Legal drafts (marked DRAFT) · ✅ Marketing kit · ✅ Financial simulation

## Phase 7 — Production readiness
- ✅ Automated tests (Flutter, Deno, SQL/RLS, website build) · ✅ CI workflows
- 🟡 Release builds need Android SDK / Xcode on the founder's Mac (not available in this container)
- ⬜ Real-device QA, accessibility audit with screen readers, Darija recordings evaluation

See `PROGRESS.md` for what was actually executed and verified, and `NEXT_STEPS.md` for the founder's checklist.
