-- =============================================================================
-- RLS test: one student must never read or touch another student's chats, and
-- nobody can reset their own daily limit.
--
-- How to run: Supabase dashboard → SQL Editor → New query → paste → Run.
-- Run it AFTER every file in supabase/migrations/.
--
-- Result: one row 'PASS: all 10 checks passed', or an error starting 'FAIL:'.
-- Nothing is left behind either way (see rls_profiles_test.sql for how the
-- "become Ada" trick works).
-- =============================================================================

do $$
declare
  ada  uuid := gen_random_uuid();
  bayo uuid := gen_random_uuid();
  ada_chat  uuid;
  bayo_chat uuid;
  n int;
begin
  insert into auth.users (id, email, raw_user_meta_data) values
    (ada,  'ada.chat-test@example.com',  '{"first_name":"Ada"}'),
    (bayo, 'bayo.chat-test@example.com', '{"first_name":"Bayo"}');
  insert into public.chats (user_id, title) values (bayo, 'Bayo private')
    returning id into bayo_chat;
  insert into public.messages (chat_id, user_id, role, content)
    values (bayo_chat, bayo, 'user', 'Bayo secret question');

  -- Become Ada ---------------------------------------------------------------
  execute 'set local role authenticated';
  perform set_config('request.jwt.claims',
    json_build_object('sub', ada, 'role', 'authenticated')::text, true);

  -- 1. Ada can create a chat without sending a user id.
  insert into public.chats (title) values ('Ada chat') returning id into ada_chat;

  -- 2. Ada can add a message to it and read it back.
  insert into public.messages (chat_id, role, content)
    values (ada_chat, 'user', 'Hello');
  select count(*) into n from public.messages where chat_id = ada_chat;
  if n <> 1 then raise exception 'FAIL: Ada cannot read her own message'; end if;

  -- 3. Ada cannot see Bayo's chat.
  select count(*) into n from public.chats where id = bayo_chat;
  if n <> 0 then raise exception 'FAIL: Ada can see Bayo''s chat'; end if;

  -- 4. Ada cannot read Bayo's messages.
  select count(*) into n from public.messages where chat_id = bayo_chat;
  if n <> 0 then raise exception 'FAIL: Ada can read Bayo''s messages'; end if;

  -- 5. Ada cannot write into Bayo's chat.
  begin
    insert into public.messages (chat_id, role, content)
      values (bayo_chat, 'user', 'Intruder');
    raise exception 'FAIL: Ada wrote into Bayo''s chat';
  exception when insufficient_privilege then null; -- blocked: good
  end;

  -- 6. Ada cannot rename or delete Bayo's chat.
  update public.chats set title = 'Hacked' where id = bayo_chat;
  get diagnostics n = row_count;
  if n <> 0 then raise exception 'FAIL: Ada renamed Bayo''s chat'; end if;
  delete from public.chats where id = bayo_chat;
  get diagnostics n = row_count;
  if n <> 0 then raise exception 'FAIL: Ada deleted Bayo''s chat'; end if;

  -- 7. Ada cannot give her chat to Bayo.
  begin
    update public.chats set user_id = bayo where id = ada_chat;
    raise exception 'FAIL: Ada moved her chat to Bayo';
  exception when insufficient_privilege then null; -- blocked: good
  end;

  -- 8. The daily limit counts down, then refuses.
  if public.use_daily_message(2) <> 1 then raise exception 'FAIL: 1st message'; end if;
  if public.use_daily_message(2) <> 0 then raise exception 'FAIL: 2nd message'; end if;
  if public.use_daily_message(2) <> -1 then raise exception 'FAIL: limit ignored'; end if;

  -- 9. Ada cannot reset her own count.
  begin
    update public.daily_usage set message_count = 0 where user_id = ada;
    raise exception 'FAIL: Ada reset her daily count';
  exception when insufficient_privilege then null; -- blocked: good
  end;

  -- 10. A signed-out visitor cannot read chats.
  execute 'set local role anon';
  perform set_config('request.jwt.claims', '{"role":"anon"}', true);
  begin
    select count(*) into n from public.chats;
    if n <> 0 then raise exception 'FAIL: signed-out visitor can read chats'; end if;
  exception when insufficient_privilege then null; -- blocked: good
  end;

  -- Cleanup: deleting the users cascades to chats, messages and usage.
  execute 'reset role';
  delete from auth.users where id in (ada, bayo);
end
$$;

select 'PASS: all 10 checks passed' as rls_test_result;
