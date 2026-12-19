-- ============================================================
-- Snortify — Persistent favourites & playback state
-- ============================================================
-- Target: PostgreSQL (Supabase)
--
-- Run: Supabase Dashboard > SQL Editor > New query > paste > Run
--   (or: psql "$SUPABASE_DB_URL" -f supabase/user_data.sql)
--
-- What this file does
--   1. Reuses the existing `user_favorites` table, gives it a unique
--      (user_id, song_id) key and own-row RLS policies. No rows are dropped
--      except exact duplicates of the same favourite.
--   2. Creates `user_playback_state`, one row per user, with a foreign key to
--      `songs` that becomes NULL if the track is later deleted.
--   3. Enables RLS on both tables: a signed-in user can only see and write
--      their own rows. `auth.uid()` is the only source of the user id — no
--      client-supplied value is trusted.
--
-- The script is idempotent: it is safe to run more than once.
-- It does NOT modify or delete catalogue data (songs, albums, artists).
-- ============================================================

begin;

-- ------------------------------------------------------------
-- 1. user_favorites
-- ------------------------------------------------------------
-- The table already exists on this project (the app reads and writes it).
-- CREATE TABLE IF NOT EXISTS only matters on a fresh project.
create table if not exists public.user_favorites (
  user_id    uuid not null references auth.users (id) on delete cascade,
  song_id    uuid not null references public.songs (id) on delete cascade,
  created_at timestamptz not null default now()
);

-- Re-point ownership at auth.users on a freshly created table only; on the
-- existing table the columns are already there and this is a no-op.
alter table public.user_favorites add column if not exists user_id uuid;
alter table public.user_favorites add column if not exists song_id uuid;
alter table public.user_favorites
  add column if not exists created_at timestamptz not null default now();

-- Remove exact duplicate favourites so the unique key below can be created.
-- Keeps the oldest row of each (user, song) pair. This removes no distinct
-- favourite: a duplicate pair is the same favourite written twice.
delete from public.user_favorites a
using public.user_favorites b
where a.user_id = b.user_id
  and a.song_id = b.song_id
  and a.ctid > b.ctid;

-- Conflict target used by the app's upsert
-- (onConflict: 'user_id,song_id', ignoreDuplicates: true).
create unique index if not exists user_favorites_user_id_song_id_key
  on public.user_favorites (user_id, song_id);

create index if not exists user_favorites_user_id_idx
  on public.user_favorites (user_id);

alter table public.user_favorites enable row level security;

drop policy if exists "user_favorites_select_own" on public.user_favorites;
create policy "user_favorites_select_own" on public.user_favorites
  for select using (auth.uid() = user_id);

drop policy if exists "user_favorites_insert_own" on public.user_favorites;
create policy "user_favorites_insert_own" on public.user_favorites
  for insert with check (auth.uid() = user_id);

drop policy if exists "user_favorites_delete_own" on public.user_favorites;
create policy "user_favorites_delete_own" on public.user_favorites
  for delete using (auth.uid() = user_id);

-- No UPDATE policy: favourites are only ever inserted or deleted.

grant select, insert, delete on public.user_favorites to authenticated;

-- ------------------------------------------------------------
-- 2. user_playback_state
-- ------------------------------------------------------------
-- Exactly one row per user (primary key on user_id), so every save is an
-- upsert rather than a growing log of positions.
create table if not exists public.user_playback_state (
  user_id         uuid primary key references auth.users (id) on delete cascade,
  -- ON DELETE SET NULL keeps the row when a track is removed, so the app can
  -- read it and restore nothing instead of hitting a foreign-key error.
  song_id         uuid references public.songs (id) on delete set null,
  position_ms     bigint not null default 0 check (position_ms >= 0),
  -- {"song_ids": ["uuid", ...], "current_index": 3}
  queue_data      jsonb,
  shuffle_enabled boolean not null default false,
  -- Matches the Dart LoopMode enum names.
  repeat_mode     text not null default 'off'
                    check (repeat_mode in ('off', 'all', 'one')),
  updated_at      timestamptz not null default now()
);

-- A project that already had the table from an earlier attempt may lack the
-- unique user key; add it without touching existing rows.
do $$
begin
  if not exists (
    select 1
    from pg_constraint c
    join pg_class t on t.oid = c.conrelid
    join pg_namespace n on n.oid = t.relnamespace
    where n.nspname = 'public'
      and t.relname = 'user_playback_state'
      and c.contype in ('p', 'u')
      and pg_get_constraintdef(c.oid) like '%(user_id)%'
  ) then
    alter table public.user_playback_state
      add constraint user_playback_state_user_id_key unique (user_id);
  end if;
end
$$;

-- Server-side timestamp so client clock skew cannot move updated_at backwards.
create or replace function public.touch_user_playback_state()
returns trigger
language plpgsql
as $$
begin
  new.updated_at = now();
  return new;
end;
$$;

drop trigger if exists user_playback_state_touch on public.user_playback_state;
create trigger user_playback_state_touch
  before insert or update on public.user_playback_state
  for each row execute function public.touch_user_playback_state();

alter table public.user_playback_state enable row level security;

drop policy if exists "user_playback_state_select_own" on public.user_playback_state;
create policy "user_playback_state_select_own" on public.user_playback_state
  for select using (auth.uid() = user_id);

drop policy if exists "user_playback_state_insert_own" on public.user_playback_state;
create policy "user_playback_state_insert_own" on public.user_playback_state
  for insert with check (auth.uid() = user_id);

-- The upsert path (on conflict (user_id) do update) needs UPDATE as well.
drop policy if exists "user_playback_state_update_own" on public.user_playback_state;
create policy "user_playback_state_update_own" on public.user_playback_state
  for update using (auth.uid() = user_id)
  with check (auth.uid() = user_id);

drop policy if exists "user_playback_state_delete_own" on public.user_playback_state;
create policy "user_playback_state_delete_own" on public.user_playback_state
  for delete using (auth.uid() = user_id);

grant select, insert, update, delete on public.user_playback_state to authenticated;

commit;

-- ------------------------------------------------------------
-- Verification (optional, run separately)
-- ------------------------------------------------------------
-- select tablename, policyname, cmd from pg_policies
--   where tablename in ('user_favorites', 'user_playback_state');
-- select indexname from pg_indexes
--   where tablename = 'user_favorites';
-- select * from public.user_playback_state limit 5;
