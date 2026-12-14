-- VoiceMind core schema: helpers, profiles, preferences, devices, plans,
-- configuration, subscriptions.
-- Conventions: UUID keys, timestamptz, soft delete via deleted_at, server-owned
-- updated_at (sync cursor), RLS on every table (see 0003).

create extension if not exists pgcrypto;
create extension if not exists citext;

create schema if not exists private;
revoke all on schema private from public;

-- ---------------------------------------------------------------- helpers

-- Server owns updated_at: it is the pull cursor for synchronization.
create or replace function private.touch_updated_at()
returns trigger language plpgsql as $$
begin
  new.updated_at := now();
  if tg_op = 'UPDATE' then
    new.created_at := old.created_at;
  end if;
  return new;
end $$;

-- user_id is assigned from the JWT on insert and can never change. RLS also
-- enforces ownership; this trigger makes spoofing impossible even for rows
-- written through security-definer code paths that forget to set it.
create or replace function private.enforce_owner()
returns trigger language plpgsql as $$
begin
  if tg_op = 'INSERT' then
    if auth.uid() is not null then
      new.user_id := auth.uid();
    end if;
    if new.user_id is null then
      raise exception 'user_id required' using errcode = '23502';
    end if;
  elsif new.user_id is distinct from old.user_id then
    raise exception 'user_id is immutable' using errcode = '42501';
  end if;
  return new;
end $$;

-- Last-writer-wins guard for offline sync: an update carrying an older
-- client_updated_at than the stored row is silently skipped, so a stale
-- device can never overwrite newer edits.
create or replace function private.lww_guard()
returns trigger language plpgsql as $$
begin
  if new.client_updated_at is not null
     and old.client_updated_at is not null
     and new.client_updated_at < old.client_updated_at then
    return null;
  end if;
  return new;
end $$;

-- ---------------------------------------------------------------- profiles

create table public.profiles (
  id uuid primary key references auth.users (id) on delete cascade,
  display_name text check (char_length(display_name) <= 100),
  locale text not null default 'en' check (locale in ('en', 'fr', 'ar')),
  timezone text not null default 'UTC' check (char_length(timezone) <= 64),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  deleted_at timestamptz
);
create trigger b_touch before insert or update on public.profiles
  for each row execute function private.touch_updated_at();

create table public.user_preferences (
  user_id uuid primary key references auth.users (id) on delete cascade,
  -- Raw audio is deleted after processing unless the user opts in.
  audio_retention boolean not null default false,
  analytics_opt_in boolean not null default false,
  notifications_enabled boolean not null default true,
  theme text not null default 'system' check (theme in ('system', 'light', 'dark')),
  -- Set when the user accepted the cloud-processing explanation.
  cloud_processing_consent_at timestamptz,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
create trigger b_touch before insert or update on public.user_preferences
  for each row execute function private.touch_updated_at();

create table public.devices (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null default auth.uid() references auth.users (id) on delete cascade,
  installation_id text not null check (char_length(installation_id) between 8 and 128),
  platform text not null check (platform in ('ios', 'android', 'web')),
  app_version text check (char_length(app_version) <= 32),
  push_token text check (char_length(push_token) <= 512),
  last_seen_at timestamptz not null default now(),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (user_id, installation_id)
);
create index devices_user_idx on public.devices (user_id);
create trigger a_owner before insert or update on public.devices
  for each row execute function private.enforce_owner();
create trigger b_touch before insert or update on public.devices
  for each row execute function private.touch_updated_at();

-- ---------------------------------------------------------------- plans & config

-- Plan limits live on the server; the client only displays them.
create table public.plans (
  id text primary key check (id in ('free', 'pro')),
  monthly_recordings int not null check (monthly_recordings >= 0),
  max_recording_seconds int not null check (max_recording_seconds > 0),
  monthly_audio_minutes int not null check (monthly_audio_minutes >= 0),
  monthly_text_extractions int not null check (monthly_text_extractions >= 0),
  cloud_sync boolean not null default false,
  pdf_export boolean not null default false,
  advanced_stats boolean not null default false,
  calendar_integration boolean not null default false,
  advanced_ai boolean not null default false,
  updated_at timestamptz not null default now()
);

insert into public.plans values
  ('free', 10, 60, 10, 50, false, false, false, false, false, now()),
  ('pro', 300, 300, 600, 1000, true, true, true, true, true, now());

-- Operational switches and cost controls. Never readable by clients.
create table private.app_config (
  key text primary key,
  value jsonb not null,
  updated_at timestamptz not null default now()
);

insert into private.app_config (key, value) values
  -- Kill switch: set to false to stop all AI processing immediately (503).
  ('ai_enabled', 'true'),
  -- Hard ceiling on estimated provider spend per calendar month (USD).
  ('monthly_ai_budget_usd', '200'),
  -- Fractions of the budget that trigger an alert row.
  ('budget_alert_thresholds', '[0.5, 0.8, 1.0]'),
  -- Per-user request rate limit across AI endpoints.
  ('rate_limit_per_minute', '6'),
  ('rate_limit_per_day', '120'),
  -- Pricing HYPOTHESES for documentation/analytics only. The app always shows
  -- the localized price returned by the store.
  ('pricing_hypothesis', '{"monthly_usd": 5.99, "annual_usd": 39.99, "trial_days": 7}');

-- ---------------------------------------------------------------- subscriptions

create table public.subscriptions (
  user_id uuid primary key references auth.users (id) on delete cascade,
  plan_id text not null default 'free' references public.plans (id),
  status text not null default 'active'
    check (status in ('active', 'trialing', 'grace_period', 'billing_issue', 'cancelled', 'expired', 'paused')),
  store text check (store in ('app_store', 'play_store', 'stripe', 'promotional', 'test_store')),
  product_id text,
  entitlement text,
  period_type text check (period_type in ('normal', 'trial', 'intro', 'promotional')),
  current_period_start timestamptz,
  expires_at timestamptz,
  grace_period_expires_at timestamptz,
  will_renew boolean,
  original_transaction_id text,
  environment text check (environment in ('production', 'sandbox')),
  last_event_at timestamptz,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
create trigger b_touch before insert or update on public.subscriptions
  for each row execute function private.touch_updated_at();

-- Raw, verified store events. event_id is unique so webhook retries are no-ops.
create table public.subscription_events (
  id uuid primary key default gen_random_uuid(),
  event_id text not null unique,
  user_id uuid references auth.users (id) on delete set null,
  type text not null,
  product_id text,
  event_at timestamptz,
  payload jsonb not null,
  received_at timestamptz not null default now(),
  processed_at timestamptz
);
create index subscription_events_user_idx on public.subscription_events (user_id, received_at desc);

-- ---------------------------------------------------------------- new users

create or replace function private.handle_new_user()
returns trigger language plpgsql security definer set search_path = public, pg_temp as $$
begin
  insert into public.profiles (id, display_name)
    values (new.id, left(coalesce(new.raw_user_meta_data ->> 'name', ''), 100))
    on conflict (id) do nothing;
  insert into public.user_preferences (user_id) values (new.id)
    on conflict (user_id) do nothing;
  insert into public.subscriptions (user_id) values (new.id)
    on conflict (user_id) do nothing;
  return new;
end $$;

create trigger on_auth_user_created after insert on auth.users
  for each row execute function private.handle_new_user();
