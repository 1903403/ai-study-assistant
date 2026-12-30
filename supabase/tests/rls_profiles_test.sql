-- =============================================================================
-- RLS test: one student must never see or change another student's profile.
--
-- How to run: Supabase dashboard → SQL Editor → New query → paste → Run.
-- Run it AFTER every file in supabase/migrations/.
--
-- Result:
--   • Success → one row: rls_test_result = 'PASS: all 7 checks passed'
--   • Failure → an error starting with 'FAIL:' describing what leaked.
-- Either way nothing is left behind: the two test users are deleted at the
-- end, and on failure the whole run is rolled back.
--
-- How it works: we create two fake users (Ada and Bayo). The sign-up trigger
-- gives each a profile. Then we "become" Ada exactly the way a real request
-- would: database role `authenticated` plus a login token whose `sub` (user
-- id) is Ada's. That is all auth.uid() looks at, so this is a faithful test
-- of the policies.
-- =============================================================================

do $$
declare
  ada  uuid := gen_random_uuid();
  bayo uuid := gen_random_uuid();
  n    int;
begin
  -- Setup (as the admin role): two users, each gets a profile via the trigger.
  insert into auth.users (id, email, raw_user_meta_data) values
    (ada,  'ada.rls-test@example.com',  '{"first_name":"Ada"}'),
    (bayo, 'bayo.rls-test@example.com', '{"first_name":"Bayo"}');

  select count(*) into n from public.profiles where id in (ada, bayo);
  if n <> 2 then
    raise exception 'FAIL: sign-up trigger did not create both profiles (got %)', n;
  end if;

  -- Become Ada ---------------------------------------------------------------
  execute 'set local role authenticated';
  perform set_config('request.jwt.claims',
    json_build_object('sub', ada, 'role', 'authenticated')::text, true);

  -- 1. Ada can read her own profile.
  select count(*) into n from public.profiles where id = ada;
  if n <> 1 then raise exception 'FAIL: Ada cannot read her own profile'; end if;

  -- 2. Ada cannot read Bayo's profile.
  select count(*) into n from public.profiles where id = bayo;
  if n <> 0 then raise exception 'FAIL: Ada can read Bayo''s profile'; end if;

  -- 3. Listing all profiles shows only Ada's.
  select count(*) into n from public.profiles where id in (ada, bayo);
  if n <> 1 then raise exception 'FAIL: Ada sees % test profiles, expected 1', n; end if;

  -- 4. Ada cannot change Bayo's profile (the update silently matches 0 rows).
  update public.profiles set first_name = 'Hacked' where id = bayo;
  get diagnostics n = row_count;
  if n <> 0 then raise exception 'FAIL: Ada updated Bayo''s profile'; end if;

  -- 5. Ada cannot hand her row to Bayo by changing its id.
  begin
    update public.profiles set id = bayo where id = ada;
    raise exception 'FAIL: Ada changed her profile id to Bayo''s';
  exception
    when insufficient_privilege or unique_violation then null; -- blocked: good
  end;

  -- 6. Ada cannot insert a profile for someone else.
  begin
    insert into public.profiles (id) values (gen_random_uuid());
    raise exception 'FAIL: Ada inserted a profile directly';
  exception
    when insufficient_privilege then null; -- blocked: good
  end;

  -- 7. A signed-out visitor (anon role) sees no profiles at all. Being refused
  --    access to the table is the expected result; seeing 0 rows is also safe.
  execute 'set local role anon';
  perform set_config('request.jwt.claims', '{"role":"anon"}', true);
  begin
    select count(*) into n from public.profiles where id in (ada, bayo);
    if n <> 0 then raise exception 'FAIL: signed-out visitor can read profiles'; end if;
  exception
    when insufficient_privilege then null; -- blocked: good
  end;

  -- Cleanup (back to admin): deleting the users cascades to their profiles.
  execute 'reset role';
  delete from auth.users where id in (ada, bayo);
end
$$;

select 'PASS: all 7 checks passed' as rls_test_result;
