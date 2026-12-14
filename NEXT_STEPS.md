# Next Steps: Founder Checklist

Items marked 💳 cost money and 🚀 publish something. Do them only with your explicit decision.

## 1. Verify on your Mac (no accounts needed)
- [ ] `flutter doctor` green; `cd apps/mobile && flutter test`
- [ ] Run on the iOS Simulator and an Android emulator in demo mode; try EN/FR/AR, light/dark, large text, VoiceOver/TalkBack
- [ ] Record on a **real phone** (mic permission, interruption by a call, background, 60 s limit)
- [ ] `flutter build apk --debug` and `flutter build ios --debug --no-codesign` (never built in this repo's container)
- [ ] **Offline voice on the iOS Simulator** (needs Xcode; iOS target is now 15.6):
      `flutter clean && flutter pub get && flutter run`. If your local `ios/Podfile` pins `platform :ios` below
      15.6, raise it. Then Settings → Transcription → Tiny → Download (≈75 MB) → turn on **airplane mode** on the
      Mac/simulator → record "Remind me to call Sarah tomorrow at 5 pm, buy milk and eggs" → check the transcript,
      tap Organize, approve. The first iOS build downloads FFmpeg xcframeworks from GitHub (whisper_ggml dependency).
- [ ] Same on a **real iPhone and a mid-range Android phone**: note transcription time for 10 s / 60 s of speech
      with tiny and base, peak memory (Xcode / Android Studio profiler) and whether the phone heats up.
      Then decide the default model.
- [ ] **Arabic on the simulator/phone**:
  - Settings → Transcription → turn off automatic detection → العربية (or الدارجة).
  - Say «غدا عندي اجتماع مع العميد مع العشرة دالصباح وفكرني نعيط لمراتي مع الستة دالعشية وخاصني نشري الحليب
    والخبز والبيض».
  - Check that the transcript is in Arabic script, then Organize.
  - With automatic detection on, try **Transcribe again in… → العربية** on a wrong transcript.
- [ ] **Whisper Small** (465 MB, optional): download on a ≥ 4 GB phone, then measure 10 s / 60 s latency and
      peak memory. Check that a 3 GB phone shows "not available on this device". The iOS memory channel
      (`physicalMemoryMb`) is untested.
- [ ] Android: needs NDK 29.0.13113456 (Android Studio → SDK Manager → SDK Tools → NDK side by side).

## 2. Name and legal
- [ ] Trademark search for "VoiceMind" (classes 9 and 42) in your target markets; domain; App Store/Play name availability
- [ ] Choose the legal entity; fill the `[BRACKETS]` in `docs/legal/*`; **have a lawyer review** (GDPR, Moroccan Law 09-08/CNDP if relevant)
- [ ] Verify your AI provider's data-usage/training terms and update the privacy policy and AI disclosure
- [ ] **FFmpegKit is LGPL-3.0** (pulled in by `whisper_ggml`): get counsel's OK for App Store/Play distribution
      with LGPL notices, or ask for the FFmpeg-free alternative (docs/architecture/offline-transcription.md → Licenses)

## 3. Backend 💳
- [ ] Supabase project; `supabase db push`; deploy functions; secrets (see `docs/deployment/README.md`)
- [ ] AI key with a provider-side spending cap; set `AI_PRICE_*`; set `monthly_ai_budget_usd`
- [ ] Run the cloud extraction eval against the 120-case dataset (script to be written) and record results
- [ ] Collect real speech samples (with consent) from Darija, Arabic and French speakers; evaluate STT and extraction.
      Arabic WER/CER: put `manifest.tsv` (`file.wav<TAB>reference`) + WAVs in a folder and run
      `test/native/arabic_stt_eval_test.dart` with `VOICEMIND_AR_EVAL_DIR` (TESTING.md). **Darija speech has
      never been measured.**
      For on-device STT: put `<id>.wav` + `<id>.kw` files (ids prefixed `en`/`fr`/`es`/`ar`/`ary`/`mix`) in a
      folder and run the native test with `VOICEMIND_STT_EVAL_DIR` (TESTING.md) to get a keyword-recall report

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
