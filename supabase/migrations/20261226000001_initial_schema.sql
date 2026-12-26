-- SOMNIVA Phase 4: Initial Database Schema
-- Project: SOMNIVA (Sleep Wellness)
-- Engine: PostgreSQL 17 (Supabase)
--
-- Conventions:
--   * UUID primary keys (`gen_random_uuid()` or `auth.users.id` for `profiles`)
--   * Foreign keys with explicit ON DELETE behavior
--   * Indexes on all foreign keys and RLS lookup columns
--   * `created_at` and `updated_at` timestamps maintained via trigger
--   * Internal helper functions live in non-exposed `app_internal` schema

create extension if not exists pgcrypto;

-- Non-exposed internal schema for trigger & helper functions
create schema if not exists app_internal;
revoke all on schema app_internal from public, anon, authenticated;

-- Automatic `updated_at` trigger function (SECURITY INVOKER, locked search_path)
create or replace function app_internal.set_updated_at()
returns trigger
language plpgsql
security invoker
set search_path = ''
as $$
begin
  new.updated_at = pg_catalog.now();
  return new;
end;
$$;

-- Server-side admin check strictly using JWT `app_metadata.role`
-- NEVER reads user-editable `user_metadata` or client-writable table columns.
create or replace function app_internal.is_admin()
returns boolean
language sql
stable
security invoker
set search_path = ''
as $$
  select coalesce(
    ((select auth.jwt()) -> 'app_metadata' ->> 'role') = 'admin',
    false
  );
$$;

-- Allow authenticated/anon roles to execute only the read-only predicate
-- needed by RLS policy evaluation (returns boolean only).
grant usage on schema app_internal to anon, authenticated;
grant execute on function app_internal.is_admin() to anon, authenticated;
revoke all on function app_internal.set_updated_at() from public, anon, authenticated;

-- ============================================================================
-- 1. PRIVATE USER & ACCOUNT TABLES
-- ============================================================================

create table public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  display_name text not null default '',
  age_group text,
  avatar_url text,
  timezone text not null default 'UTC',
  locale text not null default 'en' check (locale in ('en', 'hi')),
  onboarding_completed boolean not null default false,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table public.user_preferences (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null unique references auth.users(id) on delete cascade,
  sleep_goals text[] not null default '{}',
  bedtime_minutes integer not null default 1350 check (bedtime_minutes between 0 and 1439),
  wake_time_minutes integer not null default 390 check (wake_time_minutes between 0 and 1439),
  dietary_preference text,
  relaxation_preferences text[] not null default '{}',
  theme_mode text not null default 'dark' check (theme_mode in ('dark', 'light', 'system')),
  language_code text not null default 'en' check (language_code in ('en', 'hi')),
  notifications_enabled boolean not null default true,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create index idx_user_preferences_user_id on public.user_preferences (user_id);

-- Auto-provision profile + preferences rows on new auth.users signup.
-- Kept in non-exposed `app_internal` schema with locked `search_path`.
create or replace function app_internal.handle_new_user()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  insert into public.profiles (id, display_name)
  values (
    new.id,
    coalesce(new.raw_user_meta_data ->> 'display_name', '')
  )
  on conflict (id) do nothing;

  insert into public.user_preferences (user_id)
  values (new.id)
  on conflict (user_id) do nothing;

  return new;
end;
$$;

revoke all on function app_internal.handle_new_user() from public, anon, authenticated;

drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created
  after insert on auth.users
  for each row execute function app_internal.handle_new_user();

-- ============================================================================
-- 2. PUBLIC PUBLISHED EDUCATIONAL CONTENT TABLES
-- ============================================================================

create table public.traditions (
  id uuid primary key default gen_random_uuid(),
  slug text not null unique,
  name text not null,
  description text not null default '',
  origin_region text,
  sort_order integer not null default 0,
  is_sample boolean not null default false,
  is_published boolean not null default false,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create index idx_traditions_published on public.traditions (is_published, sort_order);

create table public.techniques (
  id uuid primary key default gen_random_uuid(),
  tradition_id uuid references public.traditions(id) on delete set null,
  slug text not null unique,
  category text not null default 'general',
  difficulty text not null default 'beginner' check (difficulty in ('beginner', 'intermediate', 'advanced')),
  duration_minutes integer check (duration_minutes is null or duration_minutes > 0),
  is_sample boolean not null default false,
  is_published boolean not null default false,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create index idx_techniques_tradition_id on public.techniques (tradition_id);
create index idx_techniques_published on public.techniques (is_published, category);

create table public.technique_translations (
  id uuid primary key default gen_random_uuid(),
  technique_id uuid not null references public.techniques(id) on delete cascade,
  locale text not null check (locale in ('en', 'hi')),
  title text not null,
  summary text not null default '',
  instructions text not null default '',
  benefits text not null default '',
  precautions text not null default '',
  is_sample boolean not null default false,
  is_published boolean not null default false,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (technique_id, locale)
);

create index idx_technique_translations_technique_id on public.technique_translations (technique_id);
create index idx_technique_translations_published_locale on public.technique_translations (is_published, locale);

create table public.evidence_sources (
  id uuid primary key default gen_random_uuid(),
  technique_id uuid references public.techniques(id) on delete set null,
  title text not null,
  authors text,
  publication text,
  publication_year integer check (publication_year is null or publication_year between 1800 and 2100),
  source_url text,
  evidence_level text check (evidence_level is null or evidence_level in ('strong', 'moderate', 'preliminary', 'traditional')),
  summary text not null default '',
  is_sample boolean not null default false,
  is_published boolean not null default false,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create index idx_evidence_sources_technique_id on public.evidence_sources (technique_id);
create index idx_evidence_sources_published on public.evidence_sources (is_published);

create table public.therapy_days (
  id uuid primary key default gen_random_uuid(),
  day_number integer not null unique check (day_number > 0),
  title text not null,
  title_hi text not null default '',
  theme text not null default '',
  summary text not null default '',
  summary_hi text not null default '',
  is_sample boolean not null default false,
  is_published boolean not null default false,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create index idx_therapy_days_published on public.therapy_days (is_published, day_number);

create table public.lessons (
  id uuid primary key default gen_random_uuid(),
  therapy_day_id uuid not null references public.therapy_days(id) on delete cascade,
  technique_id uuid references public.techniques(id) on delete set null,
  slug text not null unique,
  title text not null,
  title_hi text not null default '',
  content text not null default '',
  content_hi text not null default '',
  lesson_order integer not null default 0,
  duration_minutes integer check (duration_minutes is null or duration_minutes > 0),
  is_premium boolean not null default false,
  is_sample boolean not null default false,
  is_published boolean not null default false,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create index idx_lessons_therapy_day_id on public.lessons (therapy_day_id);
create index idx_lessons_technique_id on public.lessons (technique_id);
create index idx_lessons_published on public.lessons (is_published, lesson_order);

create table public.hypnosis_videos (
  id uuid primary key default gen_random_uuid(),
  therapy_day_id uuid references public.therapy_days(id) on delete set null,
  slug text not null unique,
  title text not null,
  title_hi text not null default '',
  description text not null default '',
  video_url text not null default '',
  thumbnail_url text,
  duration_seconds integer check (duration_seconds is null or duration_seconds > 0),
  locale text not null default 'en' check (locale in ('en', 'hi')),
  is_premium boolean not null default false,
  is_sample boolean not null default false,
  is_published boolean not null default false,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create index idx_hypnosis_videos_therapy_day_id on public.hypnosis_videos (therapy_day_id);
create index idx_hypnosis_videos_published on public.hypnosis_videos (is_published, locale);

create table public.audio_tracks (
  id uuid primary key default gen_random_uuid(),
  technique_id uuid references public.techniques(id) on delete set null,
  slug text not null unique,
  title text not null,
  title_hi text not null default '',
  category text not null default 'soundscape',
  audio_url text not null default '',
  duration_seconds integer check (duration_seconds is null or duration_seconds > 0),
  locale text not null default 'en' check (locale in ('en', 'hi')),
  is_premium boolean not null default false,
  is_sample boolean not null default false,
  is_published boolean not null default false,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create index idx_audio_tracks_technique_id on public.audio_tracks (technique_id);
create index idx_audio_tracks_published on public.audio_tracks (is_published, category);

create table public.diet_plans (
  id uuid primary key default gen_random_uuid(),
  slug text not null unique,
  name text not null,
  name_hi text not null default '',
  diet_type text not null default 'no_preference',
  description text not null default '',
  description_hi text not null default '',
  is_sample boolean not null default false,
  is_published boolean not null default false,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create index idx_diet_plans_published on public.diet_plans (is_published, diet_type);

create table public.meal_options (
  id uuid primary key default gen_random_uuid(),
  diet_plan_id uuid not null references public.diet_plans(id) on delete cascade,
  meal_slot text not null check (meal_slot in ('morning', 'breakfast', 'lunch', 'evening_snack', 'dinner', 'bedtime_drink')),
  title text not null,
  title_hi text not null default '',
  description text not null default '',
  ingredients text[] not null default '{}',
  sleep_benefit_note text not null default '',
  sort_order integer not null default 0,
  is_sample boolean not null default false,
  is_published boolean not null default false,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create index idx_meal_options_diet_plan_id on public.meal_options (diet_plan_id);
create index idx_meal_options_published on public.meal_options (is_published, meal_slot, sort_order);

create table public.daily_routines (
  id uuid primary key default gen_random_uuid(),
  technique_id uuid references public.techniques(id) on delete set null,
  slug text not null unique,
  title text not null,
  title_hi text not null default '',
  time_window text not null check (time_window in ('morning', 'afternoon', 'evening', 'wind_down', 'bedtime')),
  description text not null default '',
  description_hi text not null default '',
  duration_minutes integer check (duration_minutes is null or duration_minutes > 0),
  sort_order integer not null default 0,
  is_sample boolean not null default false,
  is_published boolean not null default false,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create index idx_daily_routines_technique_id on public.daily_routines (technique_id);
create index idx_daily_routines_published on public.daily_routines (is_published, time_window, sort_order);

-- ============================================================================
-- 3. PRIVATE USER LOGGING, PROGRESS, BILLING, AI & FEEDBACK TABLES
-- ============================================================================

create table public.sleep_diaries (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  entry_date date not null,
  bedtime timestamptz,
  wake_time timestamptz,
  sleep_duration_minutes integer check (sleep_duration_minutes is null or sleep_duration_minutes between 0 and 1440),
  sleep_quality smallint check (sleep_quality is null or sleep_quality between 1 and 5),
  mood text,
  caffeine_late boolean not null default false,
  screen_time_before_bed_minutes integer check (screen_time_before_bed_minutes is null or screen_time_before_bed_minutes >= 0),
  notes text not null default '',
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (user_id, entry_date)
);

create index idx_sleep_diaries_user_date on public.sleep_diaries (user_id, entry_date desc);

create table public.therapy_progress (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  therapy_day_id uuid not null references public.therapy_days(id) on delete cascade,
  lesson_id uuid references public.lessons(id) on delete cascade,
  status text not null default 'not_started' check (status in ('not_started', 'in_progress', 'completed')),
  completion_percent smallint not null default 0 check (completion_percent between 0 and 100),
  completed_at timestamptz,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create unique index idx_therapy_progress_unique_with_lesson
  on public.therapy_progress (user_id, therapy_day_id, lesson_id)
  where lesson_id is not null;

create unique index idx_therapy_progress_unique_day_only
  on public.therapy_progress (user_id, therapy_day_id)
  where lesson_id is null;

create index idx_therapy_progress_user_id on public.therapy_progress (user_id);
create index idx_therapy_progress_therapy_day_id on public.therapy_progress (therapy_day_id);
create index idx_therapy_progress_lesson_id on public.therapy_progress (lesson_id);

create table public.routine_progress (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  routine_id uuid not null references public.daily_routines(id) on delete cascade,
  progress_date date not null,
  completed boolean not null default false,
  completed_at timestamptz,
  notes text not null default '',
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (user_id, routine_id, progress_date)
);

create index idx_routine_progress_user_date on public.routine_progress (user_id, progress_date desc);
create index idx_routine_progress_routine_id on public.routine_progress (routine_id);

create table public.diet_progress (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  diet_plan_id uuid not null references public.diet_plans(id) on delete cascade,
  meal_option_id uuid references public.meal_options(id) on delete set null,
  progress_date date not null,
  followed boolean not null default false,
  notes text not null default '',
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (user_id, diet_plan_id, progress_date)
);

create index idx_diet_progress_user_date on public.diet_progress (user_id, progress_date desc);
create index idx_diet_progress_diet_plan_id on public.diet_progress (diet_plan_id);
create index idx_diet_progress_meal_option_id on public.diet_progress (meal_option_id);

create table public.subscriptions (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  plan_code text not null,
  status text not null check (status in ('trialing', 'active', 'past_due', 'canceled', 'expired')),
  provider text not null default 'none',
  provider_customer_id text,
  provider_subscription_id text unique,
  current_period_start timestamptz,
  current_period_end timestamptz,
  cancel_at_period_end boolean not null default false,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create index idx_subscriptions_user_id on public.subscriptions (user_id, status);

create table public.payment_events (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  subscription_id uuid references public.subscriptions(id) on delete set null,
  provider text not null,
  provider_event_id text not null unique,
  event_type text not null,
  amount_minor integer check (amount_minor is null or amount_minor >= 0),
  currency text not null default 'INR',
  status text not null default 'received',
  payload jsonb not null default '{}'::jsonb,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create index idx_payment_events_user_id on public.payment_events (user_id, created_at desc);
create index idx_payment_events_subscription_id on public.payment_events (subscription_id);

create table public.ai_conversations (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  thread_id uuid not null default gen_random_uuid(),
  title text not null default '',
  role text not null check (role in ('user', 'assistant', 'system')),
  message_content text not null,
  metadata jsonb not null default '{}'::jsonb,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create index idx_ai_conversations_user_thread on public.ai_conversations (user_id, thread_id, created_at asc);

create table public.notifications (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  title text not null,
  body text not null,
  category text not null default 'reminder',
  is_read boolean not null default false,
  read_at timestamptz,
  scheduled_for timestamptz,
  action_route text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create index idx_notifications_user_unread on public.notifications (user_id, is_read, created_at desc);

create table public.user_feedback (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  category text not null default 'general',
  rating smallint check (rating is null or rating between 1 and 5),
  message text not null,
  app_version text,
  status text not null default 'new' check (status in ('new', 'reviewed', 'resolved')),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create index idx_user_feedback_user_id on public.user_feedback (user_id, created_at desc);
create index idx_user_feedback_status on public.user_feedback (status, created_at desc);

-- ============================================================================
-- 4. ADMIN-ONLY EDITORIAL REVIEW TABLE
-- ============================================================================

create table public.content_reviews (
  id uuid primary key default gen_random_uuid(),
  entity_type text not null check (
    entity_type in (
      'tradition',
      'technique',
      'technique_translation',
      'evidence_source',
      'therapy_day',
      'lesson',
      'hypnosis_video',
      'audio_track',
      'diet_plan',
      'meal_option',
      'daily_routine'
    )
  ),
  entity_id uuid not null,
  reviewer_id uuid references auth.users(id) on delete set null,
  status text not null default 'draft' check (status in ('draft', 'in_review', 'approved', 'rejected')),
  review_notes text not null default '',
  reviewed_at timestamptz,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create index idx_content_reviews_entity on public.content_reviews (entity_type, entity_id);
create index idx_content_reviews_reviewer_id on public.content_reviews (reviewer_id);
create index idx_content_reviews_status on public.content_reviews (status);

-- ============================================================================
-- 5. ATTACH `updated_at` TRIGGERS TO ALL 23 TABLES
-- ============================================================================

do $$
declare
  tbl text;
begin
  foreach tbl in array array[
    'profiles',
    'user_preferences',
    'traditions',
    'techniques',
    'technique_translations',
    'evidence_sources',
    'therapy_days',
    'lessons',
    'hypnosis_videos',
    'audio_tracks',
    'diet_plans',
    'meal_options',
    'daily_routines',
    'sleep_diaries',
    'therapy_progress',
    'routine_progress',
    'diet_progress',
    'subscriptions',
    'payment_events',
    'ai_conversations',
    'notifications',
    'user_feedback',
    'content_reviews'
  ]
  loop
    execute format('drop trigger if exists set_updated_at_%I on public.%I;', tbl, tbl);
    execute format(
      'create trigger set_updated_at_%I before update on public.%I for each row execute function app_internal.set_updated_at();',
      tbl,
      tbl
    );
  end loop;
end;
$$;
