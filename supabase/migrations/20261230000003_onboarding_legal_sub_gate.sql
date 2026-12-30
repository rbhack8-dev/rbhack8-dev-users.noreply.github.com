-- NidraQuell: Complete One-Time Onboarding, Legal Acceptance, Age Verification
-- & Subscription Tier columns on public.profiles (safe, non-destructive).

alter table public.profiles
  add column if not exists email text,
  add column if not exists is_age_verified boolean not null default false,
  add column if not exists terms_accepted boolean not null default false,
  add column if not exists terms_accepted_at timestamptz,
  add column if not exists privacy_accepted boolean not null default false,
  add column if not exists privacy_accepted_at timestamptz,
  add column if not exists onboarding_completed boolean not null default false,
  add column if not exists subscription_tier text not null default 'free',
  add column if not exists subscription_status text not null default 'active';

alter table public.profiles drop constraint if exists profiles_subscription_tier_check;
alter table public.profiles
  add constraint profiles_subscription_tier_check
  check (subscription_tier in ('free', 'standard', 'pro', 'premium'));

alter table public.profiles drop constraint if exists profiles_subscription_status_check;
alter table public.profiles
  add constraint profiles_subscription_status_check
  check (
    subscription_status in (
      'active',
      'inactive',
      'trialing',
      'grace_period',
      'past_due',
      'cancelled'
    )
  );

-- Update handle_new_user() to auto-save email, full_name, mobile_number,
-- date_of_birth, is_age_verified, and any onboarding answers from Sign Up.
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
  v_mobile text;
  v_is_adult boolean := false;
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
  v_mobile := coalesce(btrim(new.raw_user_meta_data ->> 'mobile_number'), '');
  v_dob_text := nullif(btrim(new.raw_user_meta_data ->> 'date_of_birth'), '');
  if v_dob_text is not null then
    v_dob := v_dob_text::date;
    v_is_adult := age(current_date, v_dob) >= interval '18 years';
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
    email,
    full_name,
    display_name,
    mobile_number,
    date_of_birth,
    is_age_verified,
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
    onboarding_answers,
    subscription_tier,
    subscription_status
  )
  values (
    new.id,
    new.email,
    v_full_name,
    v_full_name,
    v_mobile,
    v_dob,
    v_is_adult,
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
    v_answers,
    'free',
    'active'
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
