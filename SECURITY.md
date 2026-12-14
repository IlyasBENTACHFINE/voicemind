# Security & Privacy

Report vulnerabilities privately to [SECURITY CONTACT EMAIL]. Please don't open public issues for security reports.

## Principles
1. **No secrets in the app.** The app holds only public values (Supabase URL + publishable key, RevenueCat public
   SDK keys). AI keys, the Supabase service-role key and the RevenueCat secret exist only as Edge Function secrets.
2. **Server decides.** Entitlements, quotas and sync permission are enforced in Postgres (RLS + security-definer
   functions callable only by the service role). Client "Pro" flags are never trusted; the app falls back to Free
   when it can't reach the server.
3. **User isolation.** RLS is enabled and forced on every table. Owner triggers overwrite spoofed `user_id`.
   Children must match their parent's owner. Clients can't hard-delete, write subscriptions or usage, or read config.
4. **Untrusted AI I/O.** Transcripts are delimited and treated as data; model output is schema-validated and
   clamped (server and client); the model has no tools; the user approves every item.
5. **Data minimization.** Raw audio is processed in memory and discarded unless the user enables retention.
   Local audio is deleted after successful transcription. Analytics are opt-in, whitelisted event names, no content
   (`sanitizeAnalyticsParams`). Logs are redacted (`LogRedactor`) and debug-only on device; functions never log content.
6. **Transparency.** A cloud-processing notice before the first upload. The offline parser is always labelled "not AI".

## Controls checklist
| Area | Control | Where |
|---|---|---|
| Transport | HTTPS only (Supabase, providers) | platform |
| Auth | Supabase Auth (email confirm, OAuth PKCE redirect `com.voicemind.app://login-callback`) | `auth_repository.dart` |
| Tokens on device | Supabase session in secure storage; no custom token storage in prefs | `secure_store.dart` |
| Webhooks | shared-secret Authorization header, constant-time compare, dedupe by event id, out-of-order guard | `revenuecat-webhook` |
| Abuse | idempotency keys, rate limits, quotas, duration/bitrate cross-check, size limits, kill switch, budget | `reserve_ai_job`, `transcribe-audio` |
| Input validation | timezone, ISO dates, text length, MIME, multipart, JSON | Edge Functions |
| Web | security headers, no third-party scripts, CORS allowlist, honeypot on waitlist | `apps/website` |
| Android | `allowBackup=false`, data-extraction rules exclude all, R8 minify, no cleartext | `AndroidManifest.xml` |
| iOS | microphone purpose string, no ATS exceptions | `Info.plist` |
| Account deletion | in-app, server-side cascade, retained audio removed | `delete-account` |
| Export | in-app JSON/PDF (local), server JSON export | `export_service.dart`, `export-data` |
| Signing keys | `key.properties`, `*.jks`, `*.p8`, Firebase configs gitignored | `.gitignore` |

## Known gaps (to do before launch)
- Certificate pinning is not implemented (standard TLS validation only).
- No automated purge job for soft-deleted rows or old transcripts yet (see data retention draft).
- Budget alerts are written to a table; notification delivery isn't wired.
- No external penetration test or dependency audit has been performed.
- Local SQLite isn't encrypted at rest beyond OS file protection (consider SQLCipher if required).

See `docs/security/threat-model.md`.
