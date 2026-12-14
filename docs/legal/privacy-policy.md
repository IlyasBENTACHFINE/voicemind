# VoiceMind Privacy Policy

> **DRAFT — NOT LEGAL ADVICE.** This document must be reviewed by a qualified lawyer in each
> jurisdiction where VoiceMind is offered (for example the EU/EEA GDPR, UK GDPR, Moroccan Law 09-08
> and CNDP requirements, and US state privacy laws) before publication. Bracketed items must be completed.

_Last updated: [DATE]_

## 1. Who we are
VoiceMind ("we", "us") is operated by [LEGAL ENTITY NAME], [ADDRESS] ("Controller"). Contact: [PRIVACY EMAIL].
[If required: Data Protection Officer / EU representative details.]

## 2. Summary
- You can use VoiceMind **without an account**. In that mode your data stays on your device.
- With **on-device transcription** (the default without an account), your voice is converted to text on
  your phone by a speech model stored on the device. Audio is not uploaded. Downloading the speech model
  once contacts Hugging Face, Inc. (which sees your IP address, like any download).
- When you choose cloud processing, your recording or text is sent to our servers and to our AI
  provider to be transcribed and organized. **We explain this before the first upload.**
- **Raw audio is deleted right after processing** unless you turn on "Keep audio recordings". With cloud
  transcription that is right after transcription. With on-device transcription the recording stays on your
  device until you confirm the transcript, so it can be transcribed again in another language, and is then
  deleted.
- Nothing extracted from your voice is saved until **you review and approve it**.
- We do **not** sell your personal data, and we do **not** send your transcripts, notes or task
  titles to analytics or advertising providers.

## 3. Data we process
| Category | Examples | When | Purpose | Legal basis (GDPR) |
|---|---|---|---|---|
| Account data | email, display name, sign-in provider ID | if you create an account | provide the account | contract |
| Voice recordings | audio files | stored on your device; sent to us only when you use cloud transcription | transcription | contract |
| Transcripts and extracted items | text, tasks, events, reminders, notes, lists | cloud processing; cloud sync (Pro) | provide the service | contract |
| Usage counters | number/length of AI requests, estimated cost | cloud processing | quotas, abuse prevention, cost control | legitimate interest / contract |
| Subscription data | plan, status, expiry, store transaction IDs (from Apple/Google via RevenueCat) | if you subscribe | billing, entitlements | contract |
| Device data | platform, app version, installation ID | if you sign in | security, sync | legitimate interest |
| Optional analytics | anonymous event counts (e.g. "capture completed"), crash reports | **only if you opt in** | improve the app | consent |
| Waitlist | email, language | if you join the waitlist | launch updates | consent |

We do not intentionally collect special-category data. Because you can dictate anything, your
content may include such data; it is processed only to provide the service to you.

## 4. How cloud AI processing works
1. Your audio (or typed text) is sent over TLS to our backend ([Supabase, region: REGION]).
2. Audio is forwarded to our speech-to-text provider ([PROVIDER, e.g. OpenAI]) and the transcript to
   a language model provider ([PROVIDER]) to extract structured items.
3. The structured result is returned to your device for review.
4. Raw audio is processed in memory and not stored, unless you enabled audio retention.
Our providers process data as processors under contract and [state the provider's API data-usage /
training terms after verifying them, e.g. "do not use API data to train models"].
Cloud transcription is **not** offline processing. On-device transcription (Whisper, running locally) and the
offline "basic parser" do not send your audio or text anywhere.

## 5. Sharing
Processors: hosting/database (Supabase), AI providers ([LIST]), subscription management (RevenueCat),
app stores (Apple, Google: payments), crash/analytics (Google Firebase, only with consent).
We may disclose data when legally required. No sale or sharing for cross-context advertising.

## 6. International transfers
[Describe transfer mechanisms, e.g. EU Standard Contractual Clauses, for each processor/region.]

## 7. Retention
See the [Data Retention Policy](./data-retention.md). In summary: raw audio is deleted immediately
after processing (cloud: after transcription; on-device: once you confirm the transcript), unless retained by you; account content is kept until you delete it or your
account; billing records are kept as required by law.

## 8. Your rights
Depending on your location: access, rectification, erasure, restriction, portability, objection,
withdrawal of consent, and complaint to a supervisory authority (e.g. CNDP in Morocco, your EU DPA).
In the app: **Settings → Export data** and **Settings → Delete account**. Or contact [PRIVACY EMAIL].

## 9. Security
TLS in transit, encryption at rest by our hosting provider, row-level access control isolating every
user's data, server-side keys only, minimal logging without content. No system is perfectly secure.

## 10. Children
VoiceMind is not directed to children under [13/16]. [Adjust to jurisdiction and store rating.]

## 11. Changes
We will notify you of material changes in the app or by email.
