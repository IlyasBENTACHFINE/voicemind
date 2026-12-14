-- Row Level Security, entitlements, quotas and cost controls.
--
-- Principles:
-- * Every table has RLS enabled. Clients only ever see their own rows.
-- * Clients cannot write AI records, usage, subscriptions or config: those are
--   written by Edge Functions using the service role.
-- * Cloud sync (writes to synced tables) requires an active Pro entitlement,
--   checked here on the server. Reading your own data never requires Pro, so
--   a downgraded user can always get their data back.

-- ---------------------------------------------------------------- entitlements

create or replace function public.is_pro(uid uuid default auth.uid())
returns boolean language sql stable security definer set search_path = public, pg_temp as $$
  select exists (
    select 1 from public.subscriptions s
    where s.user_id = uid
      and s.plan_id = 'pro'
      and (
        (s.status in ('active', 'trialing', 'cancelled') and s.expires_at > now())
        or (s.status in ('grace_period', 'billing_issue')
            and coalesce(s.grace_period_expires_at, s.expires_at) > now())
      )
  );
$$;

create or replace function public.effective_plan(uid uuid)
returns public.plans language sql stable security definer set search_path = public, pg_temp as $$
  select p.* from public.plans p
  where p.id = case when public.is_pro(uid) then 'pro' else 'free' end;
$$;

create or replace function private.month_start()
returns timestamptz language sql stable as $$
  select date_trunc('month', now() at time zone 'UTC') at time zone 'UTC';
$$;

-- What the app shows on the paywall/settings. Authoritative.
create or replace function public.get_my_entitlements()
returns jsonb language plpgsql stable security definer set search_path = public, pg_temp as $$
declare
  uid uuid := auth.uid();
  p public.plans;
  s public.subscriptions;
  rec_used int;
  ext_used int;
  audio_used int;
begin
  if uid is null then
    raise exception 'not authenticated' using errcode = '42501';
  end if;
  p := public.effective_plan(uid);
  select * into s from public.subscriptions where user_id = uid;
  select
    count(*) filter (where kind = 'transcription'),
    count(*) filter (where kind = 'extraction'),
    coalesce(sum(audio_seconds) filter (where kind = 'transcription'), 0)
  into rec_used, ext_used, audio_used
  from public.ai_processing_jobs
  where user_id = uid and status <> 'failed' and created_at >= private.month_start();

  return jsonb_build_object(
    'plan', p.id,
    'monthly_recordings', p.monthly_recordings,
    'max_recording_seconds', p.max_recording_seconds,
    'monthly_audio_minutes', p.monthly_audio_minutes,
    'monthly_text_extractions', p.monthly_text_extractions,
    'cloud_sync', p.cloud_sync,
    'pdf_export', p.pdf_export,
    'advanced_stats', p.advanced_stats,
    'calendar_integration', p.calendar_integration,
    'advanced_ai', p.advanced_ai,
    'recordings_used', rec_used,
    'extractions_used', ext_used,
    'audio_seconds_used', audio_used,
    'status', coalesce(s.status, 'active'),
    'expires_at', case when p.id = 'pro' then s.expires_at end,
    'will_renew', case when p.id = 'pro' then s.will_renew end
  );
end $$;

-- ---------------------------------------------------------------- quotas

-- Called by Edge Functions (service role) BEFORE any provider call.
-- Atomically: kill switch → idempotent replay → rate limit → plan quota →
-- global budget → reserve a job. Raises with a machine-readable message that
-- the function maps to an HTTP status.
create or replace function public.reserve_ai_job(
  p_user uuid,
  p_kind text,
  p_idempotency_key text,
  p_audio_seconds int default 0
) returns jsonb language plpgsql security definer set search_path = public, pg_temp as $$
declare
  p public.plans;
  existing public.ai_processing_jobs;
  job_id uuid;
  used int;
  audio_used int;
  per_min int;
  per_day int;
  budget numeric;
  spend numeric;
begin
  if p_kind not in ('transcription', 'extraction') then
    raise exception 'invalid_kind';
  end if;
  if coalesce((select value::text::boolean from private.app_config where key = 'ai_enabled'), false) is not true then
    raise exception 'service_disabled';
  end if;

  -- Serialize reservations per user so concurrent requests can't overspend.
  perform pg_advisory_xact_lock(hashtextextended(p_user::text, 0));

  select * into existing from public.ai_processing_jobs
  where user_id = p_user and idempotency_key = p_idempotency_key;
  if found then
    if existing.status = 'succeeded' then
      return jsonb_build_object('job_id', existing.id, 'replay', true, 'result', existing.result);
    elsif existing.status = 'reserved' and existing.updated_at > now() - interval '2 minutes' then
      raise exception 'in_progress';
    end if;
    -- Failed or stale: retry under the same job (counts once).
    update public.ai_processing_jobs
      set status = 'reserved', attempts = attempts + 1, error_code = null, audio_seconds = p_audio_seconds
      where id = existing.id;
    return jsonb_build_object('job_id', existing.id, 'replay', false);
  end if;

  per_min := coalesce((select value::text::int from private.app_config where key = 'rate_limit_per_minute'), 6);
  per_day := coalesce((select value::text::int from private.app_config where key = 'rate_limit_per_day'), 120);
  if (select count(*) from public.ai_processing_jobs
      where user_id = p_user and created_at > now() - interval '1 minute') >= per_min
     or (select count(*) from public.ai_processing_jobs
      where user_id = p_user and created_at > now() - interval '1 day') >= per_day then
    raise exception 'rate_limited';
  end if;

  p := public.effective_plan(p_user);
  if p_kind = 'transcription' and p_audio_seconds > p.max_recording_seconds + 2 then
    raise exception 'too_long';
  end if;

  select count(*), coalesce(sum(audio_seconds), 0) into used, audio_used
  from public.ai_processing_jobs
  where user_id = p_user and kind = p_kind and status <> 'failed'
    and created_at >= private.month_start();
  if p_kind = 'transcription' and (used >= p.monthly_recordings
      or audio_used + p_audio_seconds > p.monthly_audio_minutes * 60) then
    raise exception 'quota_exceeded';
  end if;
  if p_kind = 'extraction' and used >= p.monthly_text_extractions then
    raise exception 'quota_exceeded';
  end if;

  budget := coalesce((select value::text::numeric from private.app_config where key = 'monthly_ai_budget_usd'), 0);
  select coalesce(sum(cost_usd), 0) into spend from public.usage_records where created_at >= private.month_start();
  if spend >= budget then
    raise exception 'budget_exceeded';
  end if;

  insert into public.ai_processing_jobs (user_id, kind, idempotency_key, audio_seconds)
    values (p_user, p_kind, p_idempotency_key, p_audio_seconds)
    returning id into job_id;
  return jsonb_build_object('job_id', job_id, 'replay', false);
end $$;

-- Called by Edge Functions after the provider call. Failed jobs don't count
-- against the user's quota (status 'failed' is excluded above).
create or replace function public.complete_ai_job(
  p_job uuid,
  p_success boolean,
  p_result jsonb default null,
  p_error_code text default null,
  p_provider text default null,
  p_model text default null,
  p_audio_seconds int default 0,
  p_input_tokens int default 0,
  p_output_tokens int default 0,
  p_cost_usd numeric default 0
) returns void language plpgsql security definer set search_path = public, pg_temp as $$
declare
  j public.ai_processing_jobs;
  budget numeric;
  spend numeric;
  th numeric;
begin
  update public.ai_processing_jobs
    set status = case when p_success then 'succeeded' else 'failed' end,
        result = case when p_success then p_result end,
        error_code = p_error_code
    where id = p_job
    returning * into j;
  if not found then
    raise exception 'job_not_found';
  end if;

  -- Provider calls cost money even when the request ultimately fails.
  if p_provider is not null then
    insert into public.usage_records
      (user_id, job_id, kind, provider, model, audio_seconds, input_tokens, output_tokens, cost_usd)
    values
      (j.user_id, j.id, j.kind, p_provider, coalesce(p_model, 'unknown'),
       greatest(p_audio_seconds, 0), greatest(p_input_tokens, 0), greatest(p_output_tokens, 0), greatest(p_cost_usd, 0));
  end if;

  budget := coalesce((select value::text::numeric from private.app_config where key = 'monthly_ai_budget_usd'), 0);
  if budget > 0 then
    select coalesce(sum(cost_usd), 0) into spend from public.usage_records where created_at >= private.month_start();
    for th in select jsonb_array_elements_text(value)::numeric from private.app_config where key = 'budget_alert_thresholds'
    loop
      if spend >= budget * th then
        insert into private.budget_alerts (month, threshold, spend_usd)
          values (private.month_start()::date, th, spend)
          on conflict (month, threshold) do nothing;
      end if;
    end loop;
  end if;
end $$;

-- ---------------------------------------------------------------- subscriptions

-- Applies one verified RevenueCat event. Idempotent on event_id. Events can
-- arrive out of order; an older event never overwrites a newer state.
create or replace function public.apply_subscription_event(
  p_event_id text,
  p_user uuid,
  p_type text,
  p_product_id text,
  p_event_at timestamptz,
  p_expires_at timestamptz,
  p_store text,
  p_period_type text,
  p_environment text,
  p_payload jsonb
) returns text language plpgsql security definer set search_path = public, pg_temp as $$
declare
  new_status text;
  new_plan text;
  renew boolean;
  cur public.subscriptions;
  known boolean := p_user is not null and exists (select 1 from auth.users where id = p_user);
begin
  -- Events for unknown/deleted users are kept (user_id null) for audit.
  insert into public.subscription_events (event_id, user_id, type, product_id, event_at, payload)
    values (p_event_id, case when known then p_user end, p_type, p_product_id, p_event_at, p_payload)
    on conflict (event_id) do nothing;
  if not found then
    return 'duplicate';
  end if;
  if not known then
    return 'unknown_user';
  end if;

  select * into cur from public.subscriptions where user_id = p_user for update;
  if found and cur.last_event_at is not null and p_event_at is not null and p_event_at < cur.last_event_at then
    update public.subscription_events set processed_at = now() where event_id = p_event_id;
    return 'stale';
  end if;

  case p_type
    when 'INITIAL_PURCHASE', 'RENEWAL', 'PRODUCT_CHANGE', 'UNCANCELLATION', 'NON_RENEWING_PURCHASE', 'SUBSCRIPTION_EXTENDED', 'TEMPORARY_ENTITLEMENT_GRANT' then
      new_status := case when p_period_type = 'TRIAL' then 'trialing' else 'active' end;
      new_plan := 'pro'; renew := p_type <> 'NON_RENEWING_PURCHASE';
    when 'CANCELLATION' then
      -- Still Pro until expires_at; just won't renew.
      new_status := 'cancelled'; new_plan := 'pro'; renew := false;
    when 'BILLING_ISSUE' then
      new_status := 'billing_issue'; new_plan := 'pro'; renew := true;
    when 'SUBSCRIPTION_PAUSED' then
      new_status := 'paused'; new_plan := 'pro'; renew := true;
    when 'EXPIRATION' then
      new_status := 'expired'; new_plan := 'free'; renew := false;
    else
      update public.subscription_events set processed_at = now() where event_id = p_event_id;
      return 'ignored';
  end case;

  insert into public.subscriptions as s
    (user_id, plan_id, status, store, product_id, entitlement, period_type, expires_at,
     grace_period_expires_at, will_renew, environment, last_event_at, current_period_start)
  values
    (p_user, new_plan, new_status, p_store, p_product_id, 'pro', lower(p_period_type), p_expires_at,
     case when new_status = 'billing_issue' then p_expires_at end, renew, lower(p_environment), p_event_at, p_event_at)
  on conflict (user_id) do update set
    plan_id = excluded.plan_id,
    status = excluded.status,
    store = coalesce(excluded.store, s.store),
    product_id = coalesce(excluded.product_id, s.product_id),
    entitlement = excluded.entitlement,
    period_type = coalesce(excluded.period_type, s.period_type),
    expires_at = coalesce(excluded.expires_at, s.expires_at),
    grace_period_expires_at = excluded.grace_period_expires_at,
    will_renew = excluded.will_renew,
    environment = coalesce(excluded.environment, s.environment),
    last_event_at = excluded.last_event_at,
    current_period_start = case when p_type in ('INITIAL_PURCHASE', 'RENEWAL') then excluded.current_period_start else s.current_period_start end;

  update public.subscription_events set processed_at = now() where event_id = p_event_id;
  return 'applied';
end $$;

-- ---------------------------------------------------------------- waitlist

create table private.waitlist (
  id uuid primary key default gen_random_uuid(),
  email citext not null unique check (char_length(email) <= 254 and email ~ '^[^@\s]+@[^@\s]+\.[^@\s]+$'),
  locale text check (locale in ('en', 'fr', 'ar')),
  source text check (char_length(source) <= 64),
  consent_at timestamptz not null default now(),
  created_at timestamptz not null default now()
);

create or replace function public.join_waitlist(p_email text, p_locale text, p_source text)
returns void language sql security definer set search_path = public, private, pg_temp as $$
  insert into private.waitlist (email, locale, source) values (p_email, p_locale, p_source)
  on conflict (email) do nothing;
$$;

-- ---------------------------------------------------------------- RLS

do $$
declare t text;
begin
  foreach t in array array[
    'profiles', 'user_preferences', 'devices', 'plans', 'subscriptions', 'subscription_events',
    'recordings', 'transcriptions', 'ai_processing_jobs', 'extracted_items', 'usage_records',
    'categories', 'tags', 'item_tags', 'tasks', 'subtasks', 'notes', 'events', 'reminders',
    'shopping_lists', 'shopping_items', 'synchronization_changes']
  loop
    execute format('alter table public.%I enable row level security', t);
    execute format('alter table public.%I force row level security', t);
  end loop;
end $$;

-- Plans are public reference data.
create policy plans_read on public.plans for select to anon, authenticated using (true);

-- Own profile / preferences: read + update. Rows are created by trigger.
create policy profiles_own_select on public.profiles for select to authenticated using (id = auth.uid());
create policy profiles_own_update on public.profiles for update to authenticated
  using (id = auth.uid()) with check (id = auth.uid());
create policy prefs_own_select on public.user_preferences for select to authenticated using (user_id = auth.uid());
create policy prefs_own_update on public.user_preferences for update to authenticated
  using (user_id = auth.uid()) with check (user_id = auth.uid());

-- Devices, categories, tags: full CRUD on own rows.
do $$
declare t text;
begin
  foreach t in array array['devices', 'categories', 'tags', 'item_tags']
  loop
    execute format('create policy %I on public.%I for all to authenticated using (user_id = auth.uid()) with check (user_id = auth.uid())', t || '_own', t);
  end loop;
end $$;

-- Read-only for owners; written only by Edge Functions (service role).
do $$
declare t text;
begin
  foreach t in array array['subscriptions', 'recordings', 'transcriptions', 'ai_processing_jobs',
                           'extracted_items', 'usage_records', 'synchronization_changes']
  loop
    execute format('create policy %I on public.%I for select to authenticated using (user_id = auth.uid())', t || '_own_select', t);
  end loop;
end $$;
-- subscription_events: no client policy at all (service role only).

-- Synced items: read own always; insert/update own only with Pro (cloud sync).
-- No DELETE policy: clients soft-delete (deleted_at) so deletions sync.
do $$
declare t text;
begin
  foreach t in array array['tasks', 'subtasks', 'notes', 'events', 'reminders', 'shopping_lists', 'shopping_items']
  loop
    execute format('create policy %I on public.%I for select to authenticated using (user_id = auth.uid())', t || '_own_select', t);
    execute format('create policy %I on public.%I for insert to authenticated with check (user_id = auth.uid() and public.is_pro())', t || '_pro_insert', t);
    execute format('create policy %I on public.%I for update to authenticated using (user_id = auth.uid() and public.is_pro()) with check (user_id = auth.uid() and public.is_pro())', t || '_pro_update', t);
  end loop;
end $$;

-- ---------------------------------------------------------------- grants

revoke all on all tables in schema public from anon;
grant select on public.plans to anon;
grant usage on schema public to anon, authenticated, service_role;

grant select, insert, update on
  public.tasks, public.subtasks, public.notes, public.events, public.reminders,
  public.shopping_lists, public.shopping_items, public.devices, public.categories,
  public.tags, public.item_tags
  to authenticated;
grant delete on public.devices, public.categories, public.tags, public.item_tags to authenticated;
grant select, update on public.profiles, public.user_preferences to authenticated;
grant select on public.plans, public.subscriptions, public.recordings, public.transcriptions,
  public.ai_processing_jobs, public.extracted_items, public.usage_records,
  public.synchronization_changes to authenticated;
revoke all on public.subscription_events from authenticated;

-- Privileged functions: service role only.
revoke execute on function public.reserve_ai_job(uuid, text, text, int) from public, anon, authenticated;
revoke execute on function public.complete_ai_job(uuid, boolean, jsonb, text, text, text, int, int, int, numeric) from public, anon, authenticated;
revoke execute on function public.apply_subscription_event(text, uuid, text, text, timestamptz, timestamptz, text, text, text, jsonb) from public, anon, authenticated;
revoke execute on function public.join_waitlist(text, text, text) from public, anon, authenticated;
revoke execute on function public.effective_plan(uuid) from public, anon, authenticated;
revoke execute on function public.is_pro(uuid) from public, anon;
grant execute on function public.reserve_ai_job(uuid, text, text, int),
  public.complete_ai_job(uuid, boolean, jsonb, text, text, text, int, int, int, numeric),
  public.apply_subscription_event(text, uuid, text, text, timestamptz, timestamptz, text, text, text, jsonb),
  public.join_waitlist(text, text, text),
  public.effective_plan(uuid)
  to service_role;
grant execute on function public.is_pro(uuid), public.get_my_entitlements() to authenticated, service_role;
revoke execute on function public.get_my_entitlements() from public, anon;
grant all on all tables in schema public to service_role;
grant all on all sequences in schema public to service_role;
grant usage on schema private to service_role;
grant all on all tables in schema private to service_role;
