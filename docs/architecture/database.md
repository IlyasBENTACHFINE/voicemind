# Database

PostgreSQL on Supabase. Migrations: `supabase/migrations/` (applied in filename order).
Tests: `scripts/test_db.sh` (plain PostgreSQL 15+ with a small Supabase shim) — user isolation,
Pro-gated sync, last-writer-wins, privileges, quotas, idempotency, kill switch, budget alerts,
RevenueCat event handling and account-deletion cascade.

## Entity relationship diagram

```mermaid
erDiagram
  AUTH_USERS ||--|| PROFILES : has
  AUTH_USERS ||--|| USER_PREFERENCES : has
  AUTH_USERS ||--o| SUBSCRIPTIONS : has
  PLANS ||--o{ SUBSCRIPTIONS : "plan_id"
  AUTH_USERS ||--o{ SUBSCRIPTION_EVENTS : "user_id (nullable)"
  AUTH_USERS ||--o{ DEVICES : owns
  AUTH_USERS ||--o{ RECORDINGS : owns
  RECORDINGS ||--o| TRANSCRIPTIONS : "1:1"
  AUTH_USERS ||--o{ AI_PROCESSING_JOBS : owns
  RECORDINGS |o--o{ AI_PROCESSING_JOBS : "recording_id"
  AI_PROCESSING_JOBS ||--o{ EXTRACTED_ITEMS : produces
  AI_PROCESSING_JOBS |o--o{ USAGE_RECORDS : costs
  AUTH_USERS ||--o{ TASKS : owns
  TASKS ||--o{ SUBTASKS : has
  AUTH_USERS ||--o{ NOTES : owns
  AUTH_USERS ||--o{ EVENTS : owns
  AUTH_USERS ||--o{ REMINDERS : owns
  AUTH_USERS ||--o{ SHOPPING_LISTS : owns
  SHOPPING_LISTS ||--o{ SHOPPING_ITEMS : has
  AUTH_USERS ||--o{ CATEGORIES : owns
  AUTH_USERS ||--o{ TAGS : owns
  TAGS ||--o{ ITEM_TAGS : tags
  AUTH_USERS ||--o{ SYNCHRONIZATION_CHANGES : feed

  TASKS {
    uuid id PK "client-generated"
    uuid user_id FK "default auth.uid(), immutable"
    text title
    timestamptz due_at
    smallint priority "0-3"
    text recurrence "daily|weekly|monthly|yearly"
    boolean completed
    timestamptz client_updated_at "device edit time (LWW)"
    timestamptz updated_at "server, pull cursor"
    timestamptz deleted_at "soft delete"
  }
  AI_PROCESSING_JOBS {
    uuid id PK
    uuid user_id FK
    text kind "transcription|extraction"
    text idempotency_key "unique per user"
    text status "reserved|succeeded|failed"
    int audio_seconds
    jsonb result "for idempotent replay"
  }
  SUBSCRIPTIONS {
    uuid user_id PK
    text plan_id FK "free|pro"
    text status "active|trialing|grace_period|billing_issue|cancelled|expired|paused"
    timestamptz expires_at
    timestamptz last_event_at "out-of-order guard"
  }
  PLANS {
    text id PK
    int monthly_recordings
    int max_recording_seconds
    int monthly_audio_minutes
    int monthly_text_extractions
  }
```

Private (not exposed through the API): `private.app_config` (kill switch, budget, rate limits,
pricing hypotheses), `private.budget_alerts`, `private.waitlist`.

## Key rules

| Concern | Mechanism |
|---|---|
| User isolation | RLS on every table (`force row level security`); `user_id = auth.uid()` |
| Spoofed `user_id` | `a_owner` trigger overwrites it with `auth.uid()`; immutable on update |
| Cross-user children | `a_parent` trigger: subtask/shopping item must match parent owner |
| Offline conflicts | `a_lww` trigger skips updates with an older `client_updated_at` |
| Deletion sync | soft delete (`deleted_at`); no client DELETE privilege; change feed records `delete` |
| Pull cursor | server `updated_at` set by `b_touch` trigger |
| Sync is Pro | insert/update policies require `is_pro()` (server-verified subscription) |
| Downgrade | reading own data never requires Pro |
| AI quotas | `reserve_ai_job` (service role only): kill switch → replay → rate limit → plan quota → budget |
| Failed AI calls | don't consume quota; provider cost is still recorded |
| Billing events | `apply_subscription_event`: unique `event_id` (dedupe), `last_event_at` (ordering) |
| Account deletion | `auth.users` delete cascades; usage records keep cost totals with `user_id = null` |

## Plans (server-side, editable without an app release)

| | Free | Pro |
|---|---|---|
| AI recordings / month | 10 | 300 |
| Max recording length | 60 s | 300 s |
| Audio minutes / month | 10 | 600 |
| Text extractions / month | 50 | 1000 |
| Cloud sync, PDF export, advanced stats, calendar integration, advanced AI | — | ✓ |
