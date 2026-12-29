-- Step A: Onboarding columns on public.profiles + Permanent Account Deletion RPC
-- Applied directly to project yrhkmiwprgveztxosfss.

-- 1. Add onboarding columns matching all existing SOMNIVA onboarding questions
alter table public.profiles
  add column if not exists language_code text not null default 'en',
  add column if not exists sleep_goals text[] not null default '{}',
  add column if not exists bedtime_minutes integer not null default 1350,
  add column if not exists wake_time_minutes integer not null default 390,
  add column if not exists dietary_preference text,
  add column if not exists relaxation_preferences text[] not null default '{}',
  add column if not exists onboarding_answers jsonb not null default '{}'::jsonb;

alter table public.profiles drop constraint if exists profiles_language_code_check;
alter table public.profiles
  add constraint profiles_language_code_check check (language_code in ('en', 'hi'));

alter table public.profiles drop constraint if exists profiles_bedtime_minutes_check;
alter table public.profiles
  add constraint profiles_bedtime_minutes_check check (bedtime_minutes >= 0 and bedtime_minutes <= 1439);

alter table public.profiles drop constraint if exists profiles_wake_time_minutes_check;
alter table public.profiles
  add constraint profiles_wake_time_minutes_check check (wake_time_minutes >= 0 and wake_time_minutes <= 1439);

-- 2. Update handle_new_user() to capture all onboarding answers from signup metadata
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
  v_answers jsonb;
  v_lang text;
  v_goals text[];
  v_bedtime int;
  v_wake int;
  v_diet text;
  v_relax text[];
  v_age_group text;
begin
  v_full_name := coalesce(
    nullif(btrim(new.raw_user_meta_data ->> 'full_name'), ''),
    coalesce(btrim(new.raw_user_meta_data ->> 'display_name'), '')
  );
  v_dob_text := nullif(btrim(new.raw_user_meta_data ->> 'date_of_birth'), '');
  if v_dob_text is not null then
    v_dob := v_dob_text::date;
  end if;

  v_answers := coalesce(new.raw_user_meta_data -> 'onboarding_answers', '{}'::jsonb);
  v_lang := case
    when (v_answers ->> 'language_code') in ('en', 'hi') then v_answers ->> 'language_code'
    else 'en'
  end;
  v_bedtime := coalesce((v_answers ->> 'bedtime_minutes')::int, 1350);
  v_wake := coalesce((v_answers ->> 'wake_time_minutes')::int, 390);
  v_diet := nullif(btrim(v_answers ->> 'dietary_preference'), '');
  v_age_group := nullif(btrim(v_answers ->> 'age_group'), '');

  select coalesce(array_agg(value), '{}')
    into v_goals
    from jsonb_array_elements_text(coalesce(v_answers -> 'sleep_goals', '[]'::jsonb));

  select coalesce(array_agg(value), '{}')
    into v_relax
    from jsonb_array_elements_text(coalesce(v_answers -> 'relaxation_preferences', '[]'::jsonb));

  insert into public.profiles (
    id,
    full_name,
    display_name,
    date_of_birth,
    unique_id,
    role,
    language_code,
    locale,
    sleep_goals,
    bedtime_minutes,
    wake_time_minutes,
    dietary_preference,
    relaxation_preferences,
    age_group,
    onboarding_answers
  )
  values (
    new.id,
    v_full_name,
    v_full_name,
    v_dob,
    public.generate_somniva_unique_id(),
    'user',
    v_lang,
    v_lang,
    v_goals,
    v_bedtime,
    v_wake,
    v_diet,
    v_relax,
    v_age_group,
    v_answers
  )
  on conflict (id) do nothing;

  insert into public.user_preferences (
    user_id,
    language_code,
    sleep_goals,
    bedtime_minutes,
    wake_time_minutes,
    dietary_preference,
    relaxation_preferences
  )
  values (
    new.id,
    v_lang,
    v_goals,
    v_bedtime,
    v_wake,
    v_diet,
    v_relax
  )
  on conflict (user_id) do nothing;

  return new;
end;
$$;

-- 3. Secure RPC: permanently delete the caller's avatars, profile (cascade), and auth.users row
create or replace function public.delete_own_account()
returns boolean
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_uid uuid;
begin
  v_uid := (select auth.uid());
  if v_uid is null then
    raise exception 'Authentication required to delete account.'
      using errcode = '42501';
  end if;

  -- Remove all avatar objects inside the caller's folder
  delete from storage.objects
  where bucket_id = 'avatars'
    and (storage.foldername(name))[1] = v_uid::text;

  -- Deleting auth.users cascades to public.profiles and all user-owned tables
  delete from auth.users
  where id = v_uid;

  return true;
end;
$$;

revoke all on function public.delete_own_account() from public, anon;
grant execute on function public.delete_own_account() to authenticated;
