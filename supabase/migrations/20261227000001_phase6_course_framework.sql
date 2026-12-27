-- SOMNIVA Phase 6: 90-Day Sleep Wellness Course Framework
--
-- Extends existing `traditions`, `therapy_days`, `lessons`, and `evidence_sources`
-- tables to support:
--   * 6 programme sections (Days 1-15, 16-30, 31-45, 46-60, 61-75, 76-90)
--   * Strict separation of cultural history vs. modern adaptation
--   * Evidence grades A, B, C, and D
--   * Editable English & Hindi fields (publishable by admins without app updates)
--   * Safety notes & references per tradition/lesson

alter table public.traditions
  add column if not exists name_hi text not null default '',
  add column if not exists description_hi text not null default '',
  add column if not exists day_range_start integer check (day_range_start is null or day_range_start between 1 and 90),
  add column if not exists day_range_end integer check (day_range_end is null or day_range_end between 1 and 90),
  add column if not exists cultural_history_en text not null default '',
  add column if not exists cultural_history_hi text not null default '',
  add column if not exists modern_adaptation_en text not null default '',
  add column if not exists modern_adaptation_hi text not null default '',
  add column if not exists safety_notes_en text not null default '',
  add column if not exists safety_notes_hi text not null default '',
  add column if not exists evidence_grade text check (evidence_grade is null or evidence_grade in ('A', 'B', 'C', 'D'));

alter table public.therapy_days
  add column if not exists tradition_id uuid references public.traditions(id) on delete set null,
  add column if not exists evidence_grade text check (evidence_grade is null or evidence_grade in ('A', 'B', 'C', 'D'));

create index if not exists idx_therapy_days_tradition_id on public.therapy_days (tradition_id);

alter table public.lessons
  add column if not exists cultural_history_en text not null default '',
  add column if not exists cultural_history_hi text not null default '',
  add column if not exists modern_adaptation_en text not null default '',
  add column if not exists modern_adaptation_hi text not null default '',
  add column if not exists evidence_grade text check (evidence_grade is null or evidence_grade in ('A', 'B', 'C', 'D')),
  add column if not exists safety_notes_en text not null default '',
  add column if not exists safety_notes_hi text not null default '',
  add column if not exists reference_notes text not null default '';

alter table public.evidence_sources
  add column if not exists evidence_grade text check (evidence_grade is null or evidence_grade in ('A', 'B', 'C', 'D'));

create index if not exists idx_traditions_day_range on public.traditions (day_range_start, day_range_end);
create index if not exists idx_lessons_evidence_grade on public.lessons (evidence_grade);
