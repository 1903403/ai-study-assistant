-- =============================================================================
-- Migration 3: chats, messages and the daily message limit
--
-- How to apply: Supabase dashboard → SQL Editor → New query → paste this whole
-- file → Run. Run it once, after migrations 1 and 2.
--
-- What it creates:
--   1. chats: one row per conversation, plus the AI's summary of older messages.
--   2. messages: every question and answer.
--   3. daily_usage: how many messages each student sent today.
--   4. use_daily_message(): counts one message, or refuses if over the limit.
-- As in migration 2, each table has grants (which actions) AND policies
-- (which rows).
-- =============================================================================

-- 1. Chats --------------------------------------------------------------------
create table public.chats (
  id uuid primary key default gen_random_uuid(),
  -- Filled in from the login token, so the app never sends it.
  user_id uuid not null default auth.uid()
    references auth.users (id) on delete cascade,
  title text not null default 'New chat'
    check (char_length(title) between 1 and 120),

  -- Chat memory: a summary of every message up to and including the one
  -- numbered summary_upto. Newer messages are sent to the AI word for word.
  summary text not null default '' check (char_length(summary) <= 8000),
  summary_upto bigint not null default 0,

  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create index chats_user_recent on public.chats (user_id, updated_at desc);

alter table public.chats enable row level security;
revoke all on table public.chats from anon, authenticated;
grant select, insert, delete on table public.chats to authenticated;
-- Only these columns can change, so a chat can never be moved to another user.
grant update (title, summary, summary_upto, updated_at)
  on table public.chats to authenticated;

create policy "Users manage their own chats"
  on public.chats for all
  to authenticated
  using ((select auth.uid()) = user_id)
  with check ((select auth.uid()) = user_id);

-- 2. Messages -------------------------------------------------------------------
create table public.messages (
  -- The app chooses the id, so retrying a failed send can't save it twice.
  id uuid primary key default gen_random_uuid(),
  chat_id uuid not null references public.chats (id) on delete cascade,
  user_id uuid not null default auth.uid()
    references auth.users (id) on delete cascade,
  -- Always increasing, so the order is exact even within one millisecond.
  seq bigint generated always as identity,
  role text not null check (role in ('user', 'assistant')),
  content text not null check (char_length(content) between 1 and 40000),
  created_at timestamptz not null default now()
);

create index messages_chat_order on public.messages (chat_id, seq);
create index messages_user on public.messages (user_id);

alter table public.messages enable row level security;
revoke all on table public.messages from anon, authenticated;
-- No update or delete: messages go only when their chat is deleted.
grant select, insert on table public.messages to authenticated;

create policy "Users read their own messages"
  on public.messages for select
  to authenticated
  using ((select auth.uid()) = user_id);

-- The message must be yours AND go into a chat that is yours.
create policy "Users add messages to their own chats"
  on public.messages for insert
  to authenticated
  with check (
    (select auth.uid()) = user_id
    and exists (
      select 1 from public.chats c
      where c.id = chat_id and c.user_id = (select auth.uid())
    )
  );

-- A new message moves its chat to the top of the list.
create function public.touch_chat()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  update public.chats set updated_at = now() where id = new.chat_id;
  return new;
end;
$$;

create trigger messages_touch_chat
  after insert on public.messages
  for each row execute function public.touch_chat();

-- 3. Daily usage ------------------------------------------------------------------
create table public.daily_usage (
  user_id uuid not null references auth.users (id) on delete cascade,
  day date not null,
  message_count int not null default 0,
  primary key (user_id, day)
);

alter table public.daily_usage enable row level security;
revoke all on table public.daily_usage from anon, authenticated;
-- Read-only for students: otherwise they could reset their own count.
grant select on table public.daily_usage to authenticated;

create policy "Users read their own usage"
  on public.daily_usage for select
  to authenticated
  using ((select auth.uid()) = user_id);

-- 4. Count one message ----------------------------------------------------------------
-- Called by the Python service before each AI request. Returns how many
-- messages are left today, or -1 if the limit was already reached.
--
-- `security definer` lets it write to daily_usage, which students can't.
-- Calling it directly is harmless: it can only ever add to your own count.
-- One statement does the check and the add, so two requests sent at the same
-- moment can't both take the last message.
create function public.use_daily_message(daily_limit int)
returns int
language plpgsql
security definer
set search_path = ''
as $$
declare
  used int;
begin
  if auth.uid() is null then
    raise exception 'Not signed in' using errcode = '42501';
  end if;

  if daily_limit < 1 then
    return -1;
  end if;

  insert into public.daily_usage as u (user_id, day, message_count)
  -- The day changes at midnight in Nigeria, not in UTC.
  values (auth.uid(), (now() at time zone 'Africa/Lagos')::date, 1)
  on conflict (user_id, day) do update
    set message_count = u.message_count + 1
    where u.message_count < daily_limit
  returning u.message_count into used;

  -- No row came back: the `where` above refused, so the limit is reached.
  return case when used is null then -1 else daily_limit - used end;
end;
$$;

-- Functions are callable by everyone by default; allow signed-in users only.
revoke execute on function public.use_daily_message(int) from public, anon;
grant execute on function public.use_daily_message(int) to authenticated;
