# Google Play Data Safety — DRAFT answers

> **DRAFT.** Verify against the final build before submitting.

- **Data collected:** Yes. **Data shared with third parties:** No (processors acting on our behalf
  are not "sharing" under Play's definitions; verify).
- **Encrypted in transit:** Yes. **Users can request deletion:** Yes (in-app and via
  [deletion URL on the website]).

| Play category | Type | Collected | Optional? | Purpose |
|---|---|---|---|---|
| Personal info | Email address | Yes (accounts) | Optional (guest mode) | Account management |
| Audio | Voice or sound recordings | Yes (cloud transcription) | Optional | App functionality |
| Messages / Other in-app content | Transcripts, tasks, notes | Yes | Optional | App functionality |
| App activity | Other actions (AI usage counts) | Yes | Optional | App functionality |
| Financial info | Purchase history | Yes (subscribers) | Optional | App functionality |
| App info and performance | Crash logs, diagnostics | Only with opt-in | Optional | Analytics |
| Device or other IDs | Installation ID | Yes (accounts) | Optional | App functionality, security |

Permissions to justify: RECORD_AUDIO (voice capture), POST_NOTIFICATIONS (reminders),
RECEIVE_BOOT_COMPLETED (restore reminders after reboot). Exact alarms are not requested.
