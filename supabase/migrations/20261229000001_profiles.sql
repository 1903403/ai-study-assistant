-- =============================================================================
-- Migration 1: student profiles
--
-- How to apply: Supabase dashboard → SQL Editor → New query → paste this whole
-- file → Run. It is safe to run once on a fresh project.
--
-- What it creates:
--   1. public.profiles: one row per user with their onboarding answers.
--   2. Row Level Security (RLS): a user can read/update ONLY their own row.
--   3. A trigger that creates the profile automatically at sign-up, from the
--      answers the app sends as user metadata.
--   4. A trigger that keeps updated_at current.
-- =============================================================================

-- 1. The table ----------------------------------------------------------------
create table public.profiles (
  -- Same id as the auth user; deleting the user deletes their profile.
  id uuid primary key references auth.users (id) on delete cascade,

  first_name text not null default ''
    check (char_length(first_name) <= 50),
  last_name  text not null default ''
    check (char_length(last_name) <= 50),

  education_level text
    check (education_level in ('secondary', 'university')),

  -- Secondary-school fields
  school_class text
    check (school_class in ('JSS1','JSS2','JSS3','SS1','SS2','SS3')),
  stream text
    check (stream in ('science', 'arts', 'commercial')),
  exams text[] not null default '{}',

  -- University fields
  institution      text check (char_length(institution) <= 120),
  course           text check (char_length(course) <= 120),
  university_level text
    check (university_level in ('100L','200L','300L','400L','500L','600L')),

  -- AI preferences
  hard_subjects     text[] not null default '{}',
  explanation_style text
    check (explanation_style in ('simple', 'detailed', 'step_by_step')),
  study_goal        text check (char_length(study_goal) <= 300),

  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

comment on table public.profiles is
  'One row per student: onboarding answers used to personalise the AI tutor.';

-- 2. Row Level Security --------------------------------------------------------
-- With RLS on and no policy, NOBODY can read or write. Each policy below opens
-- exactly one door. auth.uid() is the id inside the caller's login token, so
-- it cannot be faked by the app.
alter table public.profiles enable row level security;

create policy "Users can read their own profile"
  on public.profiles for select
  to authenticated
  using ((select auth.uid()) = id);

create policy "Users can update their own profile"
  on public.profiles for update
  to authenticated
  using ((select auth.uid()) = id)
  with check ((select auth.uid()) = id);

-- No insert policy: rows are created only by the trigger below.
-- No delete policy: profiles disappear when the auth user is deleted.

-- 3. Create the profile at sign-up ----------------------------------------------
-- Runs inside Supabase whenever a row is added to auth.users. The app sends
-- the onboarding answers as `raw_user_meta_data` (supabase.auth.signUp(data:)).
-- `security definer` lets it insert despite RLS; `search_path = ''` is a
-- Supabase-recommended hardening so it can't be tricked into using
-- look-alike objects.
create function public.handle_new_user()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  meta jsonb := coalesce(new.raw_user_meta_data, '{}'::jsonb);
begin
  -- If any value breaks a check constraint, the insert fails and so does the
  -- whole sign-up, so a half-created account can never exist. The app
  -- validates first, so this only guards against tampered requests.
  insert into public.profiles (
    id, first_name, last_name, education_level,
    school_class, stream, exams,
    institution, course, university_level,
    hard_subjects, explanation_style, study_goal
  )
  values (
    new.id,
    left(coalesce(meta ->> 'first_name', ''), 50),
    left(coalesce(meta ->> 'last_name', ''), 50),
    nullif(meta ->> 'education_level', ''),
    nullif(meta ->> 'school_class', ''),
    nullif(meta ->> 'stream', ''),
    coalesce(
      array(select jsonb_array_elements_text(
        case when jsonb_typeof(meta -> 'exams') = 'array'
             then meta -> 'exams' else '[]'::jsonb end)),
      '{}'),
    nullif(meta ->> 'institution', ''),
    nullif(meta ->> 'course', ''),
    nullif(meta ->> 'university_level', ''),
    coalesce(
      array(select jsonb_array_elements_text(
        case when jsonb_typeof(meta -> 'hard_subjects') = 'array'
             then meta -> 'hard_subjects' else '[]'::jsonb end)),
      '{}'),
    nullif(meta ->> 'explanation_style', ''),
    nullif(meta ->> 'study_goal', '')
  );
  return new;
end;
$$;

create trigger on_auth_user_created
  after insert on auth.users
  for each row execute function public.handle_new_user();

-- 4. Keep updated_at fresh ---------------------------------------------------------
create function public.set_updated_at()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  new.updated_at := now();
  return new;
end;
$$;

create trigger profiles_set_updated_at
  before update on public.profiles
  for each row execute function public.set_updated_at();
