# VoiceMind Data Retention Policy

> **DRAFT — requires legal review before publication.**

| Data | Where | Retention |
|---|---|---|
| Raw audio (default) | processed in server memory | Not stored. Discarded as soon as transcription finishes. Local copy on device deleted after successful processing. |
| Raw audio (retention enabled by user) | private storage bucket, `<user_id>/` folder | Until the user deletes the recording or the account |
| Transcripts, AI job results | database | Until account deletion [or a shorter period, e.g. 90 days, to be decided] |
| Approved items (tasks, notes, ...) | device; server only with Pro cloud sync | Until the user deletes them or the account. Soft-deleted rows are purged after [30] days [purge job to be implemented]. |
| Usage and cost records | database | Kept for financial reporting; detached from the user (`user_id` set to null) on account deletion |
| Subscription events | database | [As required for tax/accounting, e.g. 10 years]; personal identifiers removed on account deletion |
| Waitlist emails | database (private schema) | Until launch + [12] months, or until unsubscribe |
| Server logs | hosting provider | Per provider defaults ([verify, e.g. 7 days]); no content is logged by our functions |
| Analytics (opt-in) | Firebase | Per configured retention ([e.g. 2 months]) |
