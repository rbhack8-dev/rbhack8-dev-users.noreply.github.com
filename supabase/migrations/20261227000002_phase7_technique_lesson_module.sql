-- SOMNIVA Phase 7: Daily Lesson & Traditional Technique Module
--
-- Adds:
--   * Detailed traditional technique fields (original_name, cultural_origin,
--     evidence_grade, historical_background, traditional_purpose,
--     modern_interpretation, contraindications, beginner_modifications, steps)
--   * Resume position tracking on `therapy_progress`
--   * `user_saved_items` for per-user favourites & bookmarks with strict RLS

alter table public.techniques
  add column if not exists original_name text,
  add column if not exists cultural_origin text not null default '',
  add column if not exists evidence_grade text check (evidence_grade is null or evidence_grade in ('A', 'B', 'C', 'D'));

alter table public.technique_translations
  add column if not exists historical_background text not null default '',
  add column if not exists traditional_purpose text not null default '',
  add column if not exists modern_interpretation text not null default '',
  add column if not exists contraindications text not null default '',
  add column if not exists beginner_modifications text not null default '',
  add column if not exists steps text[] not null default '{}';

alter table public.therapy_progress
  add column if not exists last_position_seconds integer not null default 0 check (last_position_seconds >= 0);

create table if not exists public.user_saved_items (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  item_type text not null check (item_type in ('lesson', 'technique', 'audio', 'video')),
  item_id uuid not null,
  save_kind text not null check (save_kind in ('favourite', 'bookmark')),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (user_id, item_type, item_id, save_kind)
);

create index if not exists idx_user_saved_items_user_lookup
  on public.user_saved_items (user_id, item_type, item_id);

drop trigger if exists set_updated_at_user_saved_items on public.user_saved_items;
create trigger set_updated_at_user_saved_items
  before update on public.user_saved_items
  for each row execute function app_internal.set_updated_at();

alter table public.user_saved_items enable row level security;
revoke all on table public.user_saved_items from anon, authenticated;
grant select, insert, update, delete on table public.user_saved_items to authenticated;

drop policy if exists "user_saved_items_select_own_or_admin" on public.user_saved_items;
create policy "user_saved_items_select_own_or_admin" on public.user_saved_items
  for select to authenticated
  using ((select auth.uid()) = user_id or (select app_internal.is_admin()));

drop policy if exists "user_saved_items_insert_own_or_admin" on public.user_saved_items;
create policy "user_saved_items_insert_own_or_admin" on public.user_saved_items
  for insert to authenticated
  with check ((select auth.uid()) = user_id or (select app_internal.is_admin()));

drop policy if exists "user_saved_items_update_own_or_admin" on public.user_saved_items;
create policy "user_saved_items_update_own_or_admin" on public.user_saved_items
  for update to authenticated
  using ((select auth.uid()) = user_id or (select app_internal.is_admin()))
  with check ((select auth.uid()) = user_id or (select app_internal.is_admin()));

drop policy if exists "user_saved_items_delete_own_or_admin" on public.user_saved_items;
create policy "user_saved_items_delete_own_or_admin" on public.user_saved_items
  for delete to authenticated
  using ((select auth.uid()) = user_id or (select app_internal.is_admin()));
