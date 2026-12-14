-- Quotas, idempotency, kill switch, budget and subscription event handling.
\set ON_ERROR_STOP on
begin;

create or replace function pg_temp.assert(cond boolean, msg text) returns void language plpgsql as $$
begin
  if cond is not true then raise exception 'ASSERTION FAILED: %', msg; end if;
end $$;
create or replace function pg_temp.expect_error(sql text, expected text) returns void language plpgsql as $$
begin
  execute sql;
  raise exception 'ASSERTION FAILED: expected error %', expected;
exception when others then
  if sqlerrm not like 'ASSERTION FAILED%' and sqlerrm = expected then return; end if;
  raise exception 'ASSERTION FAILED: expected %, got %', expected, sqlerrm;
end $$;

insert into auth.users (id, email) values ('33333333-3333-3333-3333-333333333333', 'carol@test.invalid');
update private.app_config set value = '1000' where key in ('rate_limit_per_minute', 'rate_limit_per_day');

-- Free: 10 recordings / month, 60 s max
select pg_temp.expect_error($$select public.reserve_ai_job('33333333-3333-3333-3333-333333333333', 'transcription', 'too-long-key-1', 90)$$, 'too_long');
do $$
declare i int; r jsonb;
begin
  for i in 1..10 loop
    r := public.reserve_ai_job('33333333-3333-3333-3333-333333333333', 'transcription', 'rec-key-' || i, 30);
    perform public.complete_ai_job((r ->> 'job_id')::uuid, true, '{"transcript":"x"}', null, 'openai', 'whisper-1', 30, 0, 0, 0.003);
  end loop;
end $$;
select pg_temp.expect_error($$select public.reserve_ai_job('33333333-3333-3333-3333-333333333333', 'transcription', 'rec-key-11', 30)$$, 'quota_exceeded');

-- Idempotent replay returns the stored result and does not consume quota
select pg_temp.assert(
  (public.reserve_ai_job('33333333-3333-3333-3333-333333333333', 'transcription', 'rec-key-3', 30) ->> 'replay')::boolean,
  'same key replays');
select pg_temp.assert((select count(*) from public.ai_processing_jobs where kind = 'transcription') = 10, 'no duplicate job');

-- Failed jobs do not count; retry reuses the job
do $$
declare r jsonb;
begin
  r := public.reserve_ai_job('33333333-3333-3333-3333-333333333333', 'extraction', 'ext-key-1', 0);
  perform public.complete_ai_job((r ->> 'job_id')::uuid, false, null, 'provider_error', 'openai', 'gpt', 0, 100, 0, 0.0001);
end $$;
select pg_temp.assert((select status from public.ai_processing_jobs where idempotency_key = 'ext-key-1') = 'failed', 'job failed');
select pg_temp.assert(
  (public.reserve_ai_job('33333333-3333-3333-3333-333333333333', 'extraction', 'ext-key-1', 0) ->> 'replay')::boolean = false,
  'failed job retried');
select pg_temp.assert((select attempts from public.ai_processing_jobs where idempotency_key = 'ext-key-1') = 2, 'attempts incremented');
select pg_temp.assert((select count(*) from public.usage_records) = 11, 'failed provider call still costed');

-- Rate limiting
update private.app_config set value = '1' where key = 'rate_limit_per_minute';
select pg_temp.expect_error($$select public.reserve_ai_job('33333333-3333-3333-3333-333333333333', 'extraction', 'ext-key-rl', 0)$$, 'rate_limited');
update private.app_config set value = '1000' where key = 'rate_limit_per_minute';

-- Kill switch
update private.app_config set value = 'false' where key = 'ai_enabled';
select pg_temp.expect_error($$select public.reserve_ai_job('33333333-3333-3333-3333-333333333333', 'extraction', 'ext-key-2', 0)$$, 'service_disabled');
update private.app_config set value = 'true' where key = 'ai_enabled';

-- Budget ceiling + alerts
update private.app_config set value = '0.1' where key = 'monthly_ai_budget_usd';
do $$
declare r jsonb;
begin
  r := public.reserve_ai_job('33333333-3333-3333-3333-333333333333', 'extraction', 'ext-key-3', 0);
  perform public.complete_ai_job((r ->> 'job_id')::uuid, true, '{}', null, 'openai', 'gpt', 0, 10, 10, 0.08);
end $$;
select pg_temp.assert((select count(*) from private.budget_alerts) = 3, 'budget alerts at 50/80/100%');
select pg_temp.expect_error($$select public.reserve_ai_job('33333333-3333-3333-3333-333333333333', 'extraction', 'ext-key-4', 0)$$, 'budget_exceeded');
update private.app_config set value = '200' where key = 'monthly_ai_budget_usd';

-- RevenueCat events: purchase → Pro, duplicate ignored, stale ignored, expiration → Free
select pg_temp.assert(public.apply_subscription_event('evt-1', '33333333-3333-3333-3333-333333333333', 'INITIAL_PURCHASE',
  'vm_pro_monthly', now() - interval '1 hour', now() + interval '30 days', 'app_store', 'TRIAL', 'SANDBOX', '{}') = 'applied', 'purchase applied');
select pg_temp.assert(public.is_pro('33333333-3333-3333-3333-333333333333'), 'pro after purchase');
select pg_temp.assert((select status from public.subscriptions where user_id = '33333333-3333-3333-3333-333333333333') = 'trialing', 'trial status');
select pg_temp.assert(public.apply_subscription_event('evt-1', '33333333-3333-3333-3333-333333333333', 'INITIAL_PURCHASE',
  'vm_pro_monthly', now(), now() + interval '30 days', 'app_store', 'TRIAL', 'SANDBOX', '{}') = 'duplicate', 'duplicate ignored');
select pg_temp.assert(public.apply_subscription_event('evt-0', '33333333-3333-3333-3333-333333333333', 'EXPIRATION',
  'vm_pro_monthly', now() - interval '2 hours', now() - interval '2 hours', 'app_store', 'NORMAL', 'SANDBOX', '{}') = 'stale', 'out-of-order event ignored');
select pg_temp.assert(public.is_pro('33333333-3333-3333-3333-333333333333'), 'still pro after stale event');
-- Pro raises quota: the 11th recording is now allowed
select pg_temp.assert(public.reserve_ai_job('33333333-3333-3333-3333-333333333333', 'transcription', 'rec-key-11', 200) ? 'job_id', 'pro quota applies');
select public.apply_subscription_event('evt-2', '33333333-3333-3333-3333-333333333333', 'CANCELLATION',
  'vm_pro_monthly', now() - interval '30 minutes', now() + interval '30 days', 'app_store', 'NORMAL', 'SANDBOX', '{}');
select pg_temp.assert(public.is_pro('33333333-3333-3333-3333-333333333333'), 'cancelled stays pro until expiry');
select public.apply_subscription_event('evt-3', '33333333-3333-3333-3333-333333333333', 'EXPIRATION',
  'vm_pro_monthly', now(), now(), 'app_store', 'NORMAL', 'SANDBOX', '{}');
select pg_temp.assert(not public.is_pro('33333333-3333-3333-3333-333333333333'), 'free after expiration');
select pg_temp.assert(public.apply_subscription_event('evt-4', '99999999-9999-9999-9999-999999999999', 'RENEWAL',
  'vm_pro_monthly', now(), now(), 'app_store', 'NORMAL', 'SANDBOX', '{}') = 'unknown_user', 'unknown user handled');

-- Account deletion cascades everything personal
delete from auth.users where id = '33333333-3333-3333-3333-333333333333';
select pg_temp.assert((select count(*) from public.ai_processing_jobs) = 0, 'jobs deleted with account');
select pg_temp.assert((select count(*) from public.subscriptions) = 0, 'subscription deleted with account');
select pg_temp.assert((select count(*) from public.usage_records where user_id is not null) = 0, 'usage anonymized');

rollback;
\echo 'Quota & billing tests: PASS'
