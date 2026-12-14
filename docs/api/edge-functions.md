# Edge Function API

Base URL: `https://<project-ref>.supabase.co/functions/v1/`. All authenticated endpoints require
`Authorization: Bearer <user access token>` and `apikey: <publishable key>`. Errors are JSON `{"error": "<code>"}`.

| Status | Code | Meaning | Client behaviour |
|---|---|---|---|
| 400 | `invalid_*`, `text_required`, `duration_mismatch` | bad input | show error |
| 401 / 403 | `unauthorized`, `account_required` | not signed in / guest | ask to sign in |
| 402 | `quota_exceeded` | monthly plan quota used | paywall |
| 409 | `in_progress` | same idempotency key still running | retry later |
| 413 | `too_long`, `too_large`, `text_too_long` | over plan length / size | show limit |
| 429 | `rate_limited` | too many requests | retry with backoff |
| 502 | `transcription_failed`, `extraction_failed`, `invalid_output` | provider failure | retry / offline parser |
| 503 | `service_disabled` | kill switch or budget ceiling | offline parser, retry later |

## POST /transcribe-audio
Headers: `Idempotency-Key: <capture key>:t` (8–200 chars `[\w:.-]`).
Multipart fields: `audio` (≤25 MB; m4a/aac/mp3/wav/webm/ogg), `duration_ms` (500–600000), `timezone` (IANA),
`retain_audio` (`true|false`, default false), `language_hint` (optional `en|fr|ar|es`).
Response `200`: `{"transcript": "...", "language": "en"}`.
Audio is processed in memory and discarded unless `retain_audio=true` (then stored at `recordings/<user>/<job>.m4a`).

## POST /extract-items
Headers: `Idempotency-Key`. Body: `{"text": "...(≤10000)", "timezone": "Africa/Casablanca", "recorded_at": "<ISO 8601>", "locale": "en|fr|ar"}`.
Response `200`: `{"result": {"language": "ary", "summary": "...", "items": [ExtractedItem]}}`.

`ExtractedItem`: `type` (task|event|reminder|note|idea|shopping_list), `title`, `description`, `date` (YYYY-MM-DD),
`time` / `end_time` (HH:mm), `timezone`, `priority` (none|low|medium|high), `category`
(work|personal|health|finance|home|learning|shopping|other|null), `recurrence` (daily|weekly|monthly|yearly|null),
`location`, `people[]`, `list_items[]`, `requires_clarification`, `clarification_question`, `source_text`.
All fields are validated server-side; invalid values become null.

Same idempotency key → stored result replayed without a new provider call or quota use.

## POST /sync-subscription
Pulls the caller's subscription from RevenueCat and applies it. `200 {"ok": true, "outcome": "applied|duplicate|stale"}`.

## POST /delete-account
Deletes retained audio and the auth user (all rows cascade). `200 {"deleted": true}`.

## POST /export-data
Returns all server-side rows of the caller as JSON (attachment).

## POST /revenuecat-webhook (RevenueCat → server)
`Authorization` must equal `REVENUECAT_WEBHOOK_AUTH`. Idempotent on `event.id`, ordered by `event_timestamp_ms`.
Always `200` once stored (including duplicates/unknown users) so RevenueCat stops retrying; `500` triggers a retry.

## POST /waitlist (public)
Body `{"email", "consent": true, "locale", "source", "company": ""}` (`company` is a honeypot). Always
`200 {"ok": true}` for valid input (no email enumeration).

## RPC: get_my_entitlements()
`supabase.rpc('get_my_entitlements')` returns plan limits and this month's usage; the app's only source of truth
for Pro features.
