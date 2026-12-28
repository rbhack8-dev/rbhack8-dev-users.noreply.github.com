-- SOMNIVA Phase 11: Sleep Diary & Progress Tracking
--
-- Extends `public.sleep_diaries` with optional self-reported fields:
--   * `morning_energy` (1..5 rating)
--   * `night_awakenings` (>= 0 count)
--   * `relaxation_completed`, `routine_completed`, `course_completed`
--   * `entry_timezone` (IANA timezone name for accurate overnight calculations)
--   * `duration_is_calculated` (distinguishes calculated vs self-reported duration)
--
-- All sleep estimates are self-reported or calculated wellness logs.
-- SOMNIVA does not diagnose sleep disorders.

alter table public.sleep_diaries
  add column if not exists morning_energy smallint,
  add column if not exists night_awakenings smallint,
  add column if not exists relaxation_completed boolean not null default false,
  add column if not exists routine_completed boolean not null default false,
  add column if not exists course_completed boolean not null default false,
  add column if not exists entry_timezone text not null default 'UTC',
  add column if not exists duration_is_calculated boolean not null default false;

alter table public.sleep_diaries
  drop constraint if exists sleep_diaries_morning_energy_check;
alter table public.sleep_diaries
  add constraint sleep_diaries_morning_energy_check check (
    morning_energy is null or (morning_energy >= 1 and morning_energy <= 5)
  );

alter table public.sleep_diaries
  drop constraint if exists sleep_diaries_night_awakenings_check;
alter table public.sleep_diaries
  add constraint sleep_diaries_night_awakenings_check check (
    night_awakenings is null or (night_awakenings >= 0 and night_awakenings <= 50)
  );

create index if not exists idx_sleep_diaries_user_date_desc
  on public.sleep_diaries (user_id, entry_date desc);
