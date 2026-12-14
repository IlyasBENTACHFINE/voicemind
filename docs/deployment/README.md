# Deployment Guide (macOS, Apple Silicon)

Written for a founder on an Apple Silicon MacBook Pro. Steps marked 💳 can incur charges and steps marked 🚀
publish something. Do them only when you decide to. Nothing here was executed against real accounts while
building the repository.

## 0. Tools (once)
```bash
# Homebrew
/bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"

brew install --cask flutter            # or install manually; the project uses Flutter 3.50.x stable
brew install cocoapods node@22 deno supabase/tap/supabase
brew install --cask android-studio docker   # Docker Desktop is needed for the local Supabase stack
xcode-select --install                 # then install Xcode from the App Store and open it once
sudo xcodebuild -license accept
flutter doctor                         # follow every hint until it's all green
```
In Android Studio: SDK Manager → install the latest Android SDK Platform, Build-Tools, Command-line Tools;
then run `flutter doctor --android-licenses`.

## 1. Run the app locally (no accounts needed)
```bash
cd apps/mobile
flutter pub get
open -a Simulator           # or start an Android emulator from Android Studio
flutter run                 # demo mode: fully local, AI replaced by the labelled offline parser
```

## 2. Local backend (optional, free)
```bash
supabase start              # from the repo root; prints the local URL and publishable (anon) key
supabase db reset           # applies supabase/migrations + seed.sql
cp supabase/functions/.env.example supabase/functions/.env   # add an AI key to test AI locally (💳 provider usage)
supabase functions serve --env-file supabase/functions/.env
```
Run the app against it:
```bash
cp apps/mobile/config/example.json apps/mobile/config/dev.json   # gitignored
# set SUPABASE_URL (use your Mac's LAN IP, not localhost, for a physical phone) and SUPABASE_PUBLISHABLE_KEY
flutter run --dart-define-from-file=config/dev.json
```
Database tests without Docker: `./scripts/test_db.sh` (needs `brew install postgresql@16`; set
`PGBIN=$(brew --prefix postgresql@16)/bin`).

## 3. Supabase production project 💳
1. Create a project at supabase.com (choose a region close to your users; note it for the privacy policy).
2. Link and push the schema:
   ```bash
   supabase login
   supabase link --project-ref <project-ref>
   supabase db push
   ```
3. Secrets for Edge Functions (never commit them):
   ```bash
   supabase secrets set --env-file supabase/functions/.env   # AI_*, REVENUECAT_*, ALLOWED_ORIGINS
   ```
4. Deploy functions 🚀:
   ```bash
   supabase functions deploy transcribe-audio extract-items sync-subscription delete-account export-data
   supabase functions deploy revenuecat-webhook --no-verify-jwt
   supabase functions deploy waitlist --no-verify-jwt
   ```
5. Auth settings (Dashboard → Authentication):
   - URL configuration: add `com.voicemind.app://login-callback` to the redirect URLs.
   - Email: enable confirmations; customize templates.
   - Google: create OAuth clients (Web for Supabase, plus iOS/Android) in Google Cloud; paste the client ID/secret.
   - Apple: create a Services ID and key in the Apple Developer portal; paste them into Supabase.
   - Leave anonymous sign-ins **off** (guests don't need a session).
6. Cost controls: in the SQL editor, adjust `private.app_config` (`monthly_ai_budget_usd`, rate limits). Kill switch:
   `update private.app_config set value = 'false' where key = 'ai_enabled';`
7. Budget alerts land in `private.budget_alerts`. Wire them to email/Slack with a database webhook or a scheduled
   function (not included yet).

## 4. AI provider 💳
Create an API key with a **monthly spending limit** set in the provider dashboard (a second guard on top of the
server budget). Put it only in `AI_API_KEY` (Edge Function secret). Set `AI_PRICE_*` from the current price list so
`usage_records.cost_usd` is meaningful. Any OpenAI-compatible endpoint works via `AI_BASE_URL`.

## 5. Subscriptions (RevenueCat) 💳
1. App Store Connect: create the app (bundle ID `com.voicemind.app`), a subscription group, products e.g.
   `vm_pro_monthly` and `vm_pro_annual` (pick prices per storefront), and a 7-day free trial intro offer if desired.
   Fill in the Paid Applications agreement, tax and banking.
2. Google Play Console: create the app (`com.voicemind.app`), subscriptions with monthly and annual base plans and a
   free-trial offer.
3. RevenueCat: create a project and add both apps (App Store Connect API key / Play service-account JSON).
   Entitlement `pro`, attach both products. Offering `default` (current) with **Monthly** and **Annual** packages:
   the app reads `offerings.current` and these package types.
4. Webhook: Integrations → Webhooks → URL `https://<project-ref>.supabase.co/functions/v1/revenuecat-webhook`,
   Authorization header = a long random string, also set as `REVENUECAT_WEBHOOK_AUTH`.
5. Secret API key (v1) → `REVENUECAT_SECRET_API_KEY` (used by `sync-subscription`).
6. Public SDK keys → app config `REVENUECAT_APPLE_KEY` / `REVENUECAT_GOOGLE_KEY`.
7. Test with sandbox testers (iOS) and license testers (Play) before release.

## 6. Firebase (optional, privacy-first) 💳
Only if you want opt-in crash reports/analytics:
```bash
dart pub global activate flutterfire_cli
cd apps/mobile && flutterfire configure --project <firebase-project>   # writes google-services.json / GoogleService-Info.plist (gitignored)
```
Build with `FIREBASE_ENABLED=true`. Analytics stays off until the user opts in, and only whitelisted, content-free
events are sent. Disable Google Signals and ad personalization in the Firebase console.
Note: iOS needs `GoogleService-Info.plist` added to the Runner target in Xcode.

## 7. Android release 🚀
```bash
keytool -genkey -v -keystore ~/keys/voicemind-upload.jks -keyalg RSA -keysize 2048 -validity 10000 -alias upload
cat > apps/mobile/android/key.properties <<EOF2
storePassword=...
keyPassword=...
keyAlias=upload
storeFile=/Users/<you>/keys/voicemind-upload.jks
EOF2
cd apps/mobile
flutter build appbundle --release --dart-define-from-file=config/prod.json
```
Keep the keystore and passwords **outside the repo** (both are gitignored) and back them up securely. Use Play App
Signing. Upload `build/app/outputs/bundle/release/app-release.aab` to an internal testing track first.

## 8. iOS release 🚀
```bash
cd apps/mobile
flutter build ios --release --dart-define-from-file=config/prod.json
open ios/Runner.xcworkspace
```
In Xcode: Runner target → Signing & Capabilities → select your team; add the **Sign in with Apple** capability
(and **In-App Purchase**). Product → Archive → Distribute → App Store Connect → TestFlight.
App Store review needs: privacy policy URL, account deletion (in app), demo account credentials for reviewers,
the App Privacy answers (`docs/legal/app-store-privacy.md`), and subscription terms in the description.

## 9. Website 🚀
```bash
cd apps/website && npm ci && npm run build
```
Deploy to any Node host or Vercel. Env: `NEXT_PUBLIC_SITE_URL`,
`NEXT_PUBLIC_WAITLIST_ENDPOINT=https://<ref>.supabase.co/functions/v1/waitlist`, `NEXT_PUBLIC_CONTACT_EMAIL`.
Add the site origin to `ALLOWED_ORIGINS`. Store links stay empty until the apps are live.

## 10. Before launch checklist
See `NEXT_STEPS.md`.
