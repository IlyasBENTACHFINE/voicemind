# Next Steps: Founder Checklist

Items marked 💳 cost money and 🚀 publish something. Do them only with your explicit decision.

## 1. Verify on your Mac (no accounts needed)
- [ ] `flutter doctor` green; `cd apps/mobile && flutter test`
- [ ] Run on the iOS Simulator and an Android emulator in demo mode; try EN/FR/AR, light/dark, large text, VoiceOver/TalkBack
- [ ] Record on a **real phone** (mic permission, interruption by a call, background, 60 s limit)
- [ ] `flutter build apk --debug` and `flutter build ios --debug --no-codesign` (never built in this repo's container)

## 2. Name and legal
- [ ] Trademark search for "VoiceMind" (classes 9 and 42) in your target markets; domain; App Store/Play name availability
- [ ] Choose the legal entity; fill the `[BRACKETS]` in `docs/legal/*`; **have a lawyer review** (GDPR, Moroccan Law 09-08/CNDP if relevant)
- [ ] Verify your AI provider's data-usage/training terms and update the privacy policy and AI disclosure

## 3. Backend 💳
- [ ] Supabase project; `supabase db push`; deploy functions; secrets (see `docs/deployment/README.md`)
- [ ] AI key with a provider-side spending cap; set `AI_PRICE_*`; set `monthly_ai_budget_usd`
- [ ] Run the cloud extraction eval against the 120-case dataset (script to be written) and record results
- [ ] Collect real speech samples (with consent) from Darija, Arabic and French speakers; evaluate STT and extraction

## 4. Monetization 💳
- [ ] Apple Developer Program ($99/yr) and Google Play developer account ($25 once)
- [ ] Products + trial in both stores; RevenueCat project, entitlement `pro`, default offering, webhook
- [ ] Sandbox purchase, restore, cancel, expire, refund and grace-period tests on devices
- [ ] Validate pricing with real users (the $5.99 / $39.99 prices are hypotheses)

## 5. Release 🚀
- [ ] Upload keystore (kept outside the repo) and Play App Signing; iOS signing team, Sign in with Apple capability
- [ ] Internal testing (TestFlight / Play internal) with 10–20 testers
- [ ] Store listings from `docs/marketing/store-listing.md` with **real** screenshots
- [ ] Privacy labels (`docs/legal/app-store-privacy.md`, `play-data-safety.md`), reviewer demo account
- [ ] Website deployed with the waitlist endpoint; store links added only after approval

## 6. Engineering follow-ups
See `PROGRESS.md` → "Known limitations" and `ROADMAP.md`.
