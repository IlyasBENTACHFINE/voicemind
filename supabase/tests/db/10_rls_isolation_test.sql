-- User isolation, Pro-gated sync, LWW and privilege tests.
-- Every check raises on failure; the runner stops at the first error.
\set ON_ERROR_STOP on
begin;

insert into auth.users (id, email) values
  ('11111111-1111-1111-1111-111111111111', 'alice@test.invalid'),
  ('22222222-2222-2222-2222-222222222222', 'bob@test.invalid');

-- Alice is Pro (as the webhook would set), Bob is Free.
update public.subscriptions set plan_id = 'pro', status = 'active', expires_at = now() + interval '30 days'
  where user_id = '11111111-1111-1111-1111-111111111111';

create or replace function pg_temp.as_user(uid uuid) returns void language plpgsql as $$
begin
  perform set_config('request.jwt.claims', json_build_object('sub', uid, 'role', 'authenticated')::text, true);
  execute 'set local role authenticated';
end $$;
create or replace function pg_temp.assert(cond boolean, msg text) returns void language plpgsql as $$
begin
  if cond is not true then raise exception 'ASSERTION FAILED: %', msg; end if;
end $$;

-- trigger created profile/preferences/subscription
select pg_temp.assert((select count(*) from public.profiles) = 2, 'profiles auto-created');
select pg_temp.assert((select audio_retention from public.user_preferences
  where user_id = '22222222-2222-2222-2222-222222222222') = false, 'audio retention off by default');

-- ---- Alice (Pro) writes and syncs
select pg_temp.as_user('11111111-1111-1111-1111-111111111111');
insert into public.tasks (id, title, client_updated_at)
  values ('aaaaaaaa-0000-0000-0000-000000000001', 'Alice task', '2026-12-14T10:00:00Z');
-- user_id spoofing is overridden by the owner trigger
insert into public.notes (id, user_id, title, client_updated_at)
  values ('aaaaaaaa-0000-0000-0000-000000000002', '22222222-2222-2222-2222-222222222222', 'spoof', now());
select pg_temp.assert((select user_id from public.notes where id = 'aaaaaaaa-0000-0000-0000-000000000002')
  = '11111111-1111-1111-1111-111111111111', 'user_id forced to auth.uid()');
select pg_temp.assert((select public.is_pro()), 'alice is pro');
select pg_temp.assert((select get_my_entitlements() ->> 'plan') = 'pro', 'entitlements say pro');

-- LWW: an older client edit is ignored, a newer one applies
update public.tasks set title = 'stale', client_updated_at = '2026-12-14T09:00:00Z'
  where id = 'aaaaaaaa-0000-0000-0000-000000000001';
select pg_temp.assert((select title from public.tasks where id = 'aaaaaaaa-0000-0000-0000-000000000001') = 'Alice task', 'stale write ignored');
update public.tasks set title = 'fresh', client_updated_at = '2026-12-14T11:00:00Z'
  where id = 'aaaaaaaa-0000-0000-0000-000000000001';
select pg_temp.assert((select title from public.tasks where id = 'aaaaaaaa-0000-0000-0000-000000000001') = 'fresh', 'newer write applied');
-- upsert path used by the client
insert into public.tasks (id, title, client_updated_at)
  values ('aaaaaaaa-0000-0000-0000-000000000001', 'via upsert', '2026-12-14T12:00:00Z')
  on conflict (id) do update set title = excluded.title, client_updated_at = excluded.client_updated_at;
select pg_temp.assert((select title from public.tasks where id = 'aaaaaaaa-0000-0000-0000-000000000001') = 'via upsert', 'upsert applied');

-- soft delete via update; hard delete is not permitted
update public.tasks set deleted_at = now(), client_updated_at = '2026-12-14T13:00:00Z'
  where id = 'aaaaaaaa-0000-0000-0000-000000000001';
select pg_temp.assert((select count(*) from public.synchronization_changes where operation = 'delete') = 1, 'deletion recorded in change feed');
do $$ begin
  delete from public.tasks;
  raise exception 'ASSERTION FAILED: hard delete allowed';
exception when insufficient_privilege then null;
end $$;

-- clients cannot touch subscriptions or call privileged functions
do $$ begin
  update public.subscriptions set plan_id = 'pro';
  raise exception 'ASSERTION FAILED: subscription writable';
exception when insufficient_privilege then null;
end $$;
do $$ begin
  perform public.reserve_ai_job(auth.uid(), 'extraction', 'abcdefgh-key', 0);
  raise exception 'ASSERTION FAILED: reserve_ai_job callable by client';
exception when insufficient_privilege then null;
end $$;
do $$ begin
  perform * from private.app_config;
  raise exception 'ASSERTION FAILED: config readable';
exception when insufficient_privilege then null;
end $$;
reset role;

-- ---- Bob (Free) sees nothing of Alice and cannot sync
select pg_temp.as_user('22222222-2222-2222-2222-222222222222');
select pg_temp.assert((select count(*) from public.tasks) = 0, 'bob cannot read alice tasks');
select pg_temp.assert((select count(*) from public.notes) = 0, 'bob cannot read alice notes');
select pg_temp.assert((select count(*) from public.profiles) = 1, 'bob sees only his profile');
select pg_temp.assert((select count(*) from public.synchronization_changes) = 0, 'bob cannot read alice changes');
update public.notes set title = 'hacked';  -- silently affects 0 rows under RLS
reset role;
select pg_temp.assert((select title from public.notes where id = 'aaaaaaaa-0000-0000-0000-000000000002') = 'spoof', 'bob update had no effect');
select pg_temp.as_user('22222222-2222-2222-2222-222222222222');
do $$ begin
  insert into public.tasks (title) values ('free sync attempt');
  raise exception 'ASSERTION FAILED: free user could sync';
exception when insufficient_privilege then null;
end $$;
select pg_temp.assert((select get_my_entitlements() ->> 'plan') = 'free', 'bob is free');
reset role;

-- Cross-user parent: Alice cannot attach a subtask to Bob's task (made by service role)
insert into public.tasks (id, user_id, title) values
  ('bbbbbbbb-0000-0000-0000-000000000001', '22222222-2222-2222-2222-222222222222', 'Bob task');
select pg_temp.as_user('11111111-1111-1111-1111-111111111111');
do $$ begin
  insert into public.subtasks (task_id, title) values ('bbbbbbbb-0000-0000-0000-000000000001', 'x');
  raise exception 'ASSERTION FAILED: cross-user subtask';
exception when insufficient_privilege then null;
end $$;
reset role;

-- ---- anon sees plans only
set local role anon;
select pg_temp.assert((select count(*) from public.plans) = 2, 'anon reads plans');
do $$ begin
  perform * from public.tasks;
  raise exception 'ASSERTION FAILED: anon read tasks';
exception when insufficient_privilege then null;
end $$;
reset role;

-- ---- expired Pro loses sync but keeps read access
update public.subscriptions set expires_at = now() - interval '1 day'
  where user_id = '11111111-1111-1111-1111-111111111111';
select pg_temp.as_user('11111111-1111-1111-1111-111111111111');
select pg_temp.assert(not public.is_pro(), 'expired is not pro');
select pg_temp.assert((select count(*) from public.notes) = 1, 'expired user still reads own data');
reset role;

rollback;
\echo 'RLS isolation tests: PASS'
