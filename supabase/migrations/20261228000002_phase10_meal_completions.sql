-- SOMNIVA Phase 10: Per-meal completion tracking across Days 1–90.
-- Keeps existing `public.diet_progress` intact for daily plan tracking.

create table if not exists public.meal_completions (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  meal_option_id uuid not null references public.meal_options(id) on delete cascade,
  day_number integer not null check (day_number >= 1 and day_number <= 90),
  meal_slot text not null check (
    meal_slot in ('morning', 'breakfast', 'lunch', 'evening_snack', 'dinner', 'bedtime_drink')
  ),
  completed boolean not null default true,
  completed_at timestamptz not null default now(),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (user_id, meal_option_id, day_number)
);

create index if not exists idx_meal_completions_user_day
  on public.meal_completions (user_id, day_number);

create index if not exists idx_meal_completions_meal_option_id
  on public.meal_completions (meal_option_id);

drop trigger if exists set_updated_at_meal_completions on public.meal_completions;
create trigger set_updated_at_meal_completions
  before update on public.meal_completions
  for each row execute function app_internal.set_updated_at();

alter table public.meal_completions enable row level security;

revoke all on table public.meal_completions from anon, authenticated;
grant select, insert, update, delete on table public.meal_completions to authenticated;

drop policy if exists meal_completions_select_own_or_admin on public.meal_completions;
create policy meal_completions_select_own_or_admin
  on public.meal_completions for select
  to authenticated
  using ((select auth.uid()) = user_id or (select app_internal.is_admin()));

drop policy if exists meal_completions_insert_own_or_admin on public.meal_completions;
create policy meal_completions_insert_own_or_admin
  on public.meal_completions for insert
  to authenticated
  with check ((select auth.uid()) = user_id or (select app_internal.is_admin()));

drop policy if exists meal_completions_update_own_or_admin on public.meal_completions;
create policy meal_completions_update_own_or_admin
  on public.meal_completions for update
  to authenticated
  using ((select auth.uid()) = user_id or (select app_internal.is_admin()))
  with check ((select auth.uid()) = user_id or (select app_internal.is_admin()));

drop policy if exists meal_completions_delete_own_or_admin on public.meal_completions;
create policy meal_completions_delete_own_or_admin
  on public.meal_completions for delete
  to authenticated
  using ((select auth.uid()) = user_id or (select app_internal.is_admin()));
