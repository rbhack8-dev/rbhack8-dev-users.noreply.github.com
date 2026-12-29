-- Step 1: Complete Auth, 18+ Age Verification, Minimal Profile & Avatars Storage
-- Applied to project yrhkmiwprgveztxosfss while preserving Phase 14 RBAC.

-- 1. Extend public.profiles with required fields
alter table public.profiles
  add column if not exists unique_id text,
  add column if not exists full_name text not null default '',
  add column if not exists date_of_birth date,
  add column if not exists address text not null default '',
  add column if not exists mobile_number text not null default '',
  add column if not exists role text not null default 'user';

create unique index if not exists idx_profiles_unique_id
  on public.profiles (unique_id);

alter table public.profiles drop constraint if exists profiles_role_check;
alter table public.profiles
  add constraint profiles_role_check check (role in ('user', 'admin'));

-- 2. Unique ID generator (SMN-XXXXXX)
create or replace function public.generate_somniva_unique_id()
returns text
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_candidate text;
  v_chars text := 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
  i integer;
begin
  loop
    v_candidate := 'SMN-';
    for i in 1..6 loop
      v_candidate := v_candidate || substr(
        v_chars,
        floor(random() * length(v_chars) + 1)::int,
        1
      );
    end loop;
    exit when not exists (
      select 1 from public.profiles where unique_id = v_candidate
    );
  end loop;
  return v_candidate;
end;
$$;

revoke all on function public.generate_somniva_unique_id() from public, anon, authenticated;

-- 3. SECURITY DEFINER public.is_admin() (avoids RLS recursion & integrates with Phase 14 RBAC)
create or replace function public.is_admin()
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1
    from public.profiles p
    where p.id = (select auth.uid())
      and p.role = 'admin'
  ) or app_internal.is_admin();
$$;

revoke all on function public.is_admin() from public, anon;
grant execute on function public.is_admin() to authenticated;

-- 4. BEFORE INSERT OR UPDATE trigger:
--    - Auto-generates SMN-XXXXXX unique_id if missing
--    - Enforces exact 18+ age verification at the database level
--    - Prevents non-admins from changing their own role or unique_id
create or replace function app_internal.prepare_profile_row()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  if new.unique_id is null or btrim(new.unique_id) = '' then
    new.unique_id := public.generate_somniva_unique_id();
  end if;

  if new.date_of_birth is not null then
    if age(current_date, new.date_of_birth) < interval '18 years' then
      raise exception 'You must be at least 18 years old to use SOMNIVA.'
        using errcode = '23514';
    end if;
    if new.date_of_birth < date '1900-01-01' then
      raise exception 'Please enter a valid date of birth.'
        using errcode = '22007';
    end if;
  end if;

  if tg_op = 'UPDATE' then
    if not public.is_admin() then
      new.role := old.role;
      new.unique_id := old.unique_id;
    end if;
  elsif tg_op = 'INSERT' then
    if not public.is_admin() then
      new.role := 'user';
    end if;
  end if;

  return new;
end;
$$;

drop trigger if exists trg_profiles_prepare_row on public.profiles;
create trigger trg_profiles_prepare_row
  before insert or update on public.profiles
  for each row execute function app_internal.prepare_profile_row();

-- 5. Keep existing handle_new_user() in sync with unique_id, full_name, date_of_birth
create or replace function app_internal.handle_new_user()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_dob_text text;
  v_dob date;
  v_full_name text;
begin
  v_full_name := coalesce(
    nullif(btrim(new.raw_user_meta_data ->> 'full_name'), ''),
    coalesce(btrim(new.raw_user_meta_data ->> 'display_name'), '')
  );
  v_dob_text := nullif(btrim(new.raw_user_meta_data ->> 'date_of_birth'), '');
  if v_dob_text is not null then
    v_dob := v_dob_text::date;
  end if;

  insert into public.profiles (
    id,
    full_name,
    display_name,
    date_of_birth,
    unique_id,
    role
  )
  values (
    new.id,
    v_full_name,
    v_full_name,
    v_dob,
    public.generate_somniva_unique_id(),
    'user'
  )
  on conflict (id) do nothing;

  insert into public.user_preferences (user_id)
  values (new.id)
  on conflict (user_id) do nothing;

  return new;
end;
$$;

-- 6. Strict RLS policies on public.profiles
alter table public.profiles enable row level security;

drop policy if exists profiles_select_own_or_admin on public.profiles;
create policy profiles_select_own_or_admin on public.profiles
  for select to authenticated
  using ((select auth.uid()) = id or (select public.is_admin()));

drop policy if exists profiles_insert_own_or_admin on public.profiles;
create policy profiles_insert_own_or_admin on public.profiles
  for insert to authenticated
  with check ((select auth.uid()) = id or (select public.is_admin()));

drop policy if exists profiles_update_own_or_admin on public.profiles;
create policy profiles_update_own_or_admin on public.profiles
  for update to authenticated
  using ((select auth.uid()) = id or (select public.is_admin()))
  with check ((select auth.uid()) = id or (select public.is_admin()));

drop policy if exists profiles_delete_own_or_admin on public.profiles;
create policy profiles_delete_own_or_admin on public.profiles
  for delete to authenticated
  using ((select auth.uid()) = id or (select public.is_admin()));

-- 7. Supabase Storage bucket: avatars (public read, owner-scoped folder write/update/delete)
insert into storage.buckets (id, name, public)
values ('avatars', 'avatars', true)
on conflict (id) do update set public = true;

drop policy if exists avatars_public_read on storage.objects;
create policy avatars_public_read on storage.objects
  for select
  using (bucket_id = 'avatars');

drop policy if exists avatars_user_insert on storage.objects;
create policy avatars_user_insert on storage.objects
  for insert to authenticated
  with check (
    bucket_id = 'avatars'
    and (
      (select auth.uid())::text = (storage.foldername(name))[1]
      or (select public.is_admin())
    )
  );

drop policy if exists avatars_user_update on storage.objects;
create policy avatars_user_update on storage.objects
  for update to authenticated
  using (
    bucket_id = 'avatars'
    and (
      (select auth.uid())::text = (storage.foldername(name))[1]
      or (select public.is_admin())
    )
  )
  with check (
    bucket_id = 'avatars'
    and (
      (select auth.uid())::text = (storage.foldername(name))[1]
      or (select public.is_admin())
    )
  );

drop policy if exists avatars_user_delete on storage.objects;
create policy avatars_user_delete on storage.objects
  for delete to authenticated
  using (
    bucket_id = 'avatars'
    and (
      (select auth.uid())::text = (storage.foldername(name))[1]
      or (select public.is_admin())
    )
  );
