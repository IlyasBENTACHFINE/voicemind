-- VoiceMind content: AI pipeline records and the user's synchronized items.
--
-- Synchronized tables share the client's shape (apps/mobile/lib/core/database/
-- tables.dart): client-generated UUID id, created_at, client_updated_at (the
-- device's edit time, used for last-writer-wins), server updated_at (pull
-- cursor), deleted_at (soft delete so deletions propagate).
-- source_capture_id refers to a device-local capture, so it has no FK.

-- ---------------------------------------------------------------- AI pipeline

create table public.recordings (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null default auth.uid() references auth.users (id) on delete cascade,
  storage_path text check (char_length(storage_path) <= 512),
  mime_type text check (mime_type in ('audio/mp4', 'audio/m4a', 'audio/aac', 'audio/mpeg', 'audio/wav', 'audio/webm', 'audio/ogg')),
  size_bytes int check (size_bytes between 0 and 26214400),
  duration_ms int not null check (duration_ms between 0 and 600000),
  timezone text not null check (char_length(timezone) <= 64),
  recorded_at timestamptz not null,
  retain_audio boolean not null default false,
  audio_deleted_at timestamptz,
  status text not null default 'uploaded'
    check (status in ('uploaded', 'transcribed', 'failed', 'deleted')),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  deleted_at timestamptz
);
create index recordings_user_idx on public.recordings (user_id, created_at desc);

create table public.transcriptions (
  id uuid primary key default gen_random_uuid(),
  recording_id uuid not null references public.recordings (id) on delete cascade,
  user_id uuid not null references auth.users (id) on delete cascade,
  text text not null check (char_length(text) <= 20000),
  language text check (char_length(language) <= 16),
  provider text not null,
  model text not null,
  created_at timestamptz not null default now(),
  unique (recording_id)
);
create index transcriptions_user_idx on public.transcriptions (user_id, created_at desc);

-- One row per AI request. (user_id, idempotency_key) is unique so retries of
-- the same request replay the stored result instead of charging twice.
create table public.ai_processing_jobs (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users (id) on delete cascade,
  kind text not null check (kind in ('transcription', 'extraction')),
  idempotency_key text not null check (char_length(idempotency_key) between 8 and 200),
  recording_id uuid references public.recordings (id) on delete set null,
  status text not null default 'reserved'
    check (status in ('reserved', 'succeeded', 'failed')),
  audio_seconds int not null default 0 check (audio_seconds >= 0),
  error_code text,
  result jsonb,
  attempts int not null default 1,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (user_id, idempotency_key)
);
create index ai_jobs_user_month_idx on public.ai_processing_jobs (user_id, kind, created_at);
create index ai_jobs_created_idx on public.ai_processing_jobs (created_at);

create table public.extracted_items (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users (id) on delete cascade,
  job_id uuid not null references public.ai_processing_jobs (id) on delete cascade,
  recording_id uuid references public.recordings (id) on delete set null,
  position int not null default 0,
  type text not null check (type in ('task', 'event', 'reminder', 'note', 'idea', 'shopping_list')),
  payload jsonb not null,
  review_status text not null default 'pending'
    check (review_status in ('pending', 'approved', 'rejected')),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
create index extracted_items_job_idx on public.extracted_items (job_id, position);
create index extracted_items_user_idx on public.extracted_items (user_id, created_at desc);

-- Cost tracking per provider call (estimates from published token prices).
create table public.usage_records (
  id uuid primary key default gen_random_uuid(),
  user_id uuid references auth.users (id) on delete set null,
  job_id uuid references public.ai_processing_jobs (id) on delete set null,
  kind text not null check (kind in ('transcription', 'extraction')),
  provider text not null,
  model text not null,
  audio_seconds int not null default 0 check (audio_seconds >= 0),
  input_tokens int not null default 0 check (input_tokens >= 0),
  output_tokens int not null default 0 check (output_tokens >= 0),
  cost_usd numeric(12, 6) not null default 0 check (cost_usd >= 0),
  created_at timestamptz not null default now()
);
create index usage_records_user_idx on public.usage_records (user_id, created_at desc);
create index usage_records_created_idx on public.usage_records (created_at);

create table private.budget_alerts (
  id bigserial primary key,
  month date not null,
  threshold numeric not null,
  spend_usd numeric(12, 2) not null,
  created_at timestamptz not null default now(),
  unique (month, threshold)
);

-- ---------------------------------------------------------------- organization

create table public.categories (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null default auth.uid() references auth.users (id) on delete cascade,
  name text not null check (char_length(name) between 1 and 50),
  color text check (color ~ '^#[0-9A-Fa-f]{6}$'),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  deleted_at timestamptz
);
create unique index categories_user_name_uq on public.categories (user_id, lower(name)) where deleted_at is null;

create table public.tags (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null default auth.uid() references auth.users (id) on delete cascade,
  name text not null check (char_length(name) between 1 and 40),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  deleted_at timestamptz
);
create unique index tags_user_name_uq on public.tags (user_id, lower(name)) where deleted_at is null;

create table public.item_tags (
  tag_id uuid not null references public.tags (id) on delete cascade,
  item_type text not null check (item_type in ('task', 'note', 'event', 'reminder')),
  item_id uuid not null,
  user_id uuid not null default auth.uid() references auth.users (id) on delete cascade,
  created_at timestamptz not null default now(),
  primary key (tag_id, item_type, item_id)
);
create index item_tags_item_idx on public.item_tags (user_id, item_type, item_id);

-- ---------------------------------------------------------------- synced items

create table public.tasks (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null default auth.uid() references auth.users (id) on delete cascade,
  title text not null check (char_length(title) between 1 and 500),
  description text check (char_length(description) <= 10000),
  due_at timestamptz,
  has_due_time boolean not null default false,
  priority smallint not null default 0 check (priority between 0 and 3),
  category text check (char_length(category) <= 50),
  completed boolean not null default false,
  completed_at timestamptz,
  recurrence text check (recurrence in ('daily', 'weekly', 'monthly', 'yearly')),
  source_capture_id uuid,
  created_at timestamptz not null default now(),
  client_updated_at timestamptz,
  updated_at timestamptz not null default now(),
  deleted_at timestamptz
);

create table public.subtasks (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null default auth.uid() references auth.users (id) on delete cascade,
  task_id uuid not null references public.tasks (id) on delete cascade,
  title text not null check (char_length(title) between 1 and 500),
  completed boolean not null default false,
  position int not null default 0,
  created_at timestamptz not null default now(),
  client_updated_at timestamptz,
  updated_at timestamptz not null default now(),
  deleted_at timestamptz
);
create index subtasks_task_idx on public.subtasks (task_id);

create table public.notes (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null default auth.uid() references auth.users (id) on delete cascade,
  title text not null default '' check (char_length(title) <= 500),
  body text not null default '' check (char_length(body) <= 100000),
  category text check (char_length(category) <= 50),
  tags text not null default '' check (char_length(tags) <= 1000),
  favorite boolean not null default false,
  archived boolean not null default false,
  is_idea boolean not null default false,
  source_capture_id uuid,
  created_at timestamptz not null default now(),
  client_updated_at timestamptz,
  updated_at timestamptz not null default now(),
  deleted_at timestamptz
);

create table public.events (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null default auth.uid() references auth.users (id) on delete cascade,
  title text not null check (char_length(title) between 1 and 500),
  description text check (char_length(description) <= 10000),
  start_at timestamptz not null,
  end_at timestamptz,
  all_day boolean not null default false,
  location text check (char_length(location) <= 500),
  category text check (char_length(category) <= 50),
  recurrence text check (recurrence in ('daily', 'weekly', 'monthly', 'yearly')),
  source_capture_id uuid,
  created_at timestamptz not null default now(),
  client_updated_at timestamptz,
  updated_at timestamptz not null default now(),
  deleted_at timestamptz,
  check (end_at is null or end_at >= start_at)
);
create index events_user_start_idx on public.events (user_id, start_at) where deleted_at is null;

create table public.reminders (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null default auth.uid() references auth.users (id) on delete cascade,
  title text not null check (char_length(title) between 1 and 500),
  remind_at timestamptz,
  has_time boolean not null default true,
  recurrence text check (recurrence in ('daily', 'weekly', 'monthly', 'yearly')),
  completed boolean not null default false,
  notification_id int not null check (notification_id >= 0),
  source_capture_id uuid,
  created_at timestamptz not null default now(),
  client_updated_at timestamptz,
  updated_at timestamptz not null default now(),
  deleted_at timestamptz
);
create index reminders_user_at_idx on public.reminders (user_id, remind_at) where deleted_at is null;

create table public.shopping_lists (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null default auth.uid() references auth.users (id) on delete cascade,
  name text not null check (char_length(name) between 1 and 200),
  source_capture_id uuid,
  created_at timestamptz not null default now(),
  client_updated_at timestamptz,
  updated_at timestamptz not null default now(),
  deleted_at timestamptz
);

create table public.shopping_items (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null default auth.uid() references auth.users (id) on delete cascade,
  list_id uuid not null references public.shopping_lists (id) on delete cascade,
  name text not null check (char_length(name) between 1 and 200),
  quantity text check (char_length(quantity) <= 50),
  checked boolean not null default false,
  position int not null default 0,
  created_at timestamptz not null default now(),
  client_updated_at timestamptz,
  updated_at timestamptz not null default now(),
  deleted_at timestamptz
);
create index shopping_items_list_idx on public.shopping_items (list_id);

-- Change feed (audit + deletion propagation for future clients).
create table public.synchronization_changes (
  id bigserial primary key,
  user_id uuid not null references auth.users (id) on delete cascade,
  table_name text not null,
  row_id uuid not null,
  operation text not null check (operation in ('insert', 'update', 'delete')),
  changed_at timestamptz not null default now()
);
create index sync_changes_user_idx on public.synchronization_changes (user_id, id);

create or replace function private.record_change()
returns trigger language plpgsql security definer set search_path = public, pg_temp as $$
begin
  insert into public.synchronization_changes (user_id, table_name, row_id, operation)
  values (
    new.user_id, tg_table_name, new.id,
    case
      when tg_op = 'INSERT' then 'insert'
      when new.deleted_at is not null and old.deleted_at is null then 'delete'
      else 'update'
    end
  );
  return null;
end $$;

-- Owner, LWW, touch and change-feed triggers for every synced table. Trigger
-- names are ordered: a_owner → a_lww → b_touch (BEFORE triggers fire by name).
do $$
declare t text;
begin
  foreach t in array array['tasks', 'subtasks', 'notes', 'events', 'reminders', 'shopping_lists', 'shopping_items']
  loop
    execute format('create index %I on public.%I (user_id, updated_at)', t || '_user_updated_idx', t);
    execute format('create trigger a_owner before insert or update on public.%I for each row execute function private.enforce_owner()', t);
    execute format('create trigger a_lww before update on public.%I for each row execute function private.lww_guard()', t);
    execute format('create trigger b_touch before insert or update on public.%I for each row execute function private.touch_updated_at()', t);
    execute format('create trigger z_change after insert or update on public.%I for each row execute function private.record_change()', t);
  end loop;
  foreach t in array array['categories', 'tags', 'item_tags']
  loop
    execute format('create trigger a_owner before insert or update on public.%I for each row execute function private.enforce_owner()', t);
  end loop;
  foreach t in array array['categories', 'tags', 'recordings', 'ai_processing_jobs', 'extracted_items']
  loop
    execute format('create trigger b_touch before insert or update on public.%I for each row execute function private.touch_updated_at()', t);
  end loop;
end $$;

-- Children must belong to the same user as their parent.
create or replace function private.check_parent_owner()
returns trigger language plpgsql security definer set search_path = public, pg_temp as $$
declare owner uuid;
begin
  if tg_table_name = 'subtasks' then
    select user_id into owner from public.tasks where id = new.task_id;
  else
    select user_id into owner from public.shopping_lists where id = new.list_id;
  end if;
  if owner is distinct from new.user_id then
    raise exception 'parent belongs to another user' using errcode = '42501';
  end if;
  return new;
end $$;
create trigger a_parent before insert or update on public.subtasks
  for each row execute function private.check_parent_owner();
create trigger a_parent before insert or update on public.shopping_items
  for each row execute function private.check_parent_owner();
