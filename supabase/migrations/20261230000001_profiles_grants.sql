-- =============================================================================
-- Migration 2: table permissions for profiles
--
-- How to apply: Supabase dashboard → SQL Editor → New query → paste this whole
-- file → Run. Run it after migration 1. Running it twice does no harm.
--
-- Why it is needed: Postgres checks two things on every request.
--   1. GRANT: may this role use the table at all?
--   2. RLS policy: which rows may it see or change?
-- Migration 1 only added the policies. Some Supabase projects do not grant
-- access to new tables automatically, so we state the permissions ourselves.
-- =============================================================================

-- Start from nothing, so the result is the same on every Supabase project.
revoke all on table public.profiles from anon, authenticated;

-- Signed-in students may read and update. RLS still limits them to their own
-- row. There is no insert or delete: the sign-up trigger creates the row, and
-- deleting the user removes it.
grant select, update on table public.profiles to authenticated;

-- `anon` (signed-out visitors) gets nothing.
