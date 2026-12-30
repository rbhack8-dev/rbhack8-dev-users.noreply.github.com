-- Rebrand SOMNIVA -> Nidraquell in Supabase functions and triggers
-- Safe: preserves all existing rows, tables, and legacy SMN- IDs.

-- 1. Create new Nidraquell Unique ID generator (NDQ-XXXXXX)
create or replace function public.generate_nidraquell_unique_id()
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
    v_candidate := 'NDQ-';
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

revoke all on function public.generate_nidraquell_unique_id() from public, anon, authenticated;

-- 2. Update prepare_profile_row() to use NDQ- generator and Nidraquell message
create or replace function app_internal.prepare_profile_row()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  if new.unique_id is null or btrim(new.unique_id) = '' then
    new.unique_id := public.generate_nidraquell_unique_id();
  end if;

  if new.date_of_birth is not null then
    if age(current_date, new.date_of_birth) < interval '18 years' then
      raise exception 'You must be at least 18 years old to use Nidraquell.'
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

-- 3. Update handle_new_user() to call generate_nidraquell_unique_id()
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
    public.generate_nidraquell_unique_id(),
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

-- 4. Drop old Somniva function safely (no trigger references it anymore)
drop function if exists public.generate_somniva_unique_id();
