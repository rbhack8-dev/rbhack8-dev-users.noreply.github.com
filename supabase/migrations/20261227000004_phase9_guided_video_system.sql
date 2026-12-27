-- SOMNIVA Phase 9: Guided Relaxation & Hypnosis-Style Video System
--
-- Extends `public.hypnosis_videos` with:
--   * 90-day mapping (`day_number` 1..90 + existing `therapy_day_id`)
--   * Bilingual metadata, scripts/transcripts, and WebVTT captions (EN/HI)
--   * Session style distinguishing `hypnosis_style` vs `non_hypnosis_relaxation`
--   * Secure Storage path fields (no fake URLs, no service_role key in client)
--   * License/attribution & admin publishing workflow (`content_status`)
--   * Target duration constraint (5–6 minutes / 300–360s for non-sample published videos)
--
-- Adds per-user `public.video_progress` for resume playback and course completion sync
-- with strict owner/admin RLS and least-privilege grants.

alter table public.hypnosis_videos
  add column if not exists description_hi text not null default '',
  add column if not exists session_style text not null default 'non_hypnosis_relaxation',
  add column if not exists day_number integer,
  add column if not exists video_url_hi text not null default '',
  add column if not exists storage_bucket text,
  add column if not exists storage_path text,
  add column if not exists storage_path_hi text,
  add column if not exists transcript_en text not null default '',
  add column if not exists transcript_hi text not null default '',
  add column if not exists caption_vtt_en text not null default '',
  add column if not exists caption_vtt_hi text not null default '',
  add column if not exists license_name text not null default '',
  add column if not exists license_url text,
  add column if not exists attribution_text text not null default '',
  add column if not exists content_status text not null default 'draft',
  add column if not exists published_at timestamptz;

alter table public.hypnosis_videos
  drop constraint if exists hypnosis_videos_session_style_check;

alter table public.hypnosis_videos
  add constraint hypnosis_videos_session_style_check check (
    session_style in ('hypnosis_style', 'non_hypnosis_relaxation')
  );

alter table public.hypnosis_videos
  drop constraint if exists hypnosis_videos_day_number_check;

alter table public.hypnosis_videos
  add constraint hypnosis_videos_day_number_check check (
    day_number is null or (day_number >= 1 and day_number <= 90)
  );

alter table public.hypnosis_videos
  drop constraint if exists hypnosis_videos_content_status_check;

alter table public.hypnosis_videos
  add constraint hypnosis_videos_content_status_check check (
    content_status in ('draft', 'in_review', 'published', 'archived')
  );

-- Target duration for published production videos is 5–6 minutes (300–360s).
-- Sample metadata rows (`is_sample = true`) are exempt while real media is prepared.
alter table public.hypnosis_videos
  drop constraint if exists hypnosis_videos_duration_target_check;

alter table public.hypnosis_videos
  add constraint hypnosis_videos_duration_target_check check (
    is_sample = true
    or is_published = false
    or (
      duration_seconds is not null
      and duration_seconds >= 300
      and duration_seconds <= 360
    )
  );

create index if not exists idx_hypnosis_videos_day_published
  on public.hypnosis_videos (is_published, day_number, session_style);

create index if not exists idx_hypnosis_videos_status
  on public.hypnosis_videos (content_status, updated_at desc);

-- Per-user video playback progress for resume & course completion synchronization
create table if not exists public.video_progress (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  video_id uuid not null references public.hypnosis_videos(id) on delete cascade,
  therapy_day_id uuid references public.therapy_days(id) on delete set null,
  preferred_locale text not null default 'en' check (preferred_locale in ('en', 'hi')),
  last_position_seconds integer not null default 0 check (last_position_seconds >= 0),
  duration_seconds integer check (duration_seconds is null or duration_seconds >= 0),
  completed boolean not null default false,
  completed_at timestamptz,
  last_watched_at timestamptz not null default now(),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (user_id, video_id)
);

create index if not exists idx_video_progress_user_watched
  on public.video_progress (user_id, last_watched_at desc);

create index if not exists idx_video_progress_video_id
  on public.video_progress (video_id);

create index if not exists idx_video_progress_therapy_day_id
  on public.video_progress (therapy_day_id);

drop trigger if exists set_updated_at_video_progress on public.video_progress;
create trigger set_updated_at_video_progress
  before update on public.video_progress
  for each row execute function app_internal.set_updated_at();

alter table public.video_progress enable row level security;

revoke all on table public.video_progress from anon, authenticated;
grant select, insert, update, delete on table public.video_progress to authenticated;

drop policy if exists video_progress_select_own_or_admin on public.video_progress;
create policy video_progress_select_own_or_admin
  on public.video_progress for select
  to authenticated
  using ((select auth.uid()) = user_id or (select app_internal.is_admin()));

drop policy if exists video_progress_insert_own_or_admin on public.video_progress;
create policy video_progress_insert_own_or_admin
  on public.video_progress for insert
  to authenticated
  with check ((select auth.uid()) = user_id or (select app_internal.is_admin()));

drop policy if exists video_progress_update_own_or_admin on public.video_progress;
create policy video_progress_update_own_or_admin
  on public.video_progress for update
  to authenticated
  using ((select auth.uid()) = user_id or (select app_internal.is_admin()))
  with check ((select auth.uid()) = user_id or (select app_internal.is_admin()));

drop policy if exists video_progress_delete_own_or_admin on public.video_progress;
create policy video_progress_delete_own_or_admin
  on public.video_progress for delete
  to authenticated
  using ((select auth.uid()) = user_id or (select app_internal.is_admin()));

-- Admin-only editorial helper view (respects caller RLS via security_invoker)
create or replace view public.video_publishing_queue
with (security_invoker = true) as
select
  id,
  day_number,
  therapy_day_id,
  slug,
  title,
  title_hi,
  session_style,
  duration_seconds,
  is_premium,
  is_sample,
  is_published,
  content_status,
  (video_url <> '' or storage_path is not null) as has_english_media,
  (video_url_hi <> '' or storage_path_hi is not null) as has_hindi_media,
  (transcript_en <> '') as has_english_transcript,
  (transcript_hi <> '') as has_hindi_transcript,
  (caption_vtt_en <> '') as has_english_captions,
  (caption_vtt_hi <> '') as has_hindi_captions,
  license_name,
  published_at,
  updated_at
from public.hypnosis_videos
order by coalesce(day_number, 999), slug;

-- Update existing sample video row with clearly labelled metadata (NO fake video URL!)
update public.hypnosis_videos
set
  day_number = 1,
  session_style = 'hypnosis_style',
  description = '[SAMPLE] Guided hypnosis-style evening wind-down metadata placeholder (target 5–6 min). Wellness content only — not medical treatment. Upload a licensed video before publishing for streaming.',
  description_hi = '[SAMPLE] निर्देशित हिप्नोसिस-शैली शाम विश्राम सत्र मेटाडेटा प्लेसहोल्डर (लक्ष्य 5–6 मिनट)। यह केवल वेलनेस सामग्री है, चिकित्सकीय उपचार नहीं।',
  duration_seconds = 330,
  transcript_en = '[SAMPLE] Welcome to tonight''s calm evening pause. Settle into a comfortable position and let your breathing slow naturally. Notice the weight of your shoulders resting down...',
  transcript_hi = '[SAMPLE] आज रात के इस शांत विश्राम सत्र में आपका स्वागत है। आरामदायक स्थिति में बैठें या लेटें और अपनी सांस को स्वाभाविक रूप से धीमा होने दें...',
  caption_vtt_en = E'WEBVTT\n\n00:00:00.000 --> 00:00:12.000\n[SAMPLE] Welcome to tonight''s calm evening pause.\n\n00:00:12.000 --> 00:00:26.000\nSettle into a comfortable position and let your breathing slow naturally.',
  caption_vtt_hi = E'WEBVTT\n\n00:00:00.000 --> 00:00:12.000\n[SAMPLE] आज रात के शांत विश्राम सत्र में आपका स्वागत है।\n\n00:00:12.000 --> 00:00:26.000\nआरामदायक स्थिति में रहें और सांस को स्वाभाविक रूप से धीमा होने दें।',
  license_name = 'Pending original/licensed upload',
  attribution_text = '[SAMPLE] Replace with verified creator & license record before production release.',
  content_status = 'published',
  published_at = coalesce(published_at, now())
where id = '60000000-0000-0000-0000-000000000001';

-- Add a clearly labelled non-hypnosis relaxation sample metadata row (NO fake URL!)
insert into public.hypnosis_videos (
  id,
  therapy_day_id,
  day_number,
  slug,
  title,
  title_hi,
  description,
  description_hi,
  session_style,
  video_url,
  video_url_hi,
  thumbnail_url,
  duration_seconds,
  locale,
  is_premium,
  is_sample,
  is_published,
  transcript_en,
  transcript_hi,
  caption_vtt_en,
  caption_vtt_hi,
  license_name,
  attribution_text,
  content_status,
  published_at
) values (
  '60000000-0000-0000-0000-000000000002',
  '40000000-0000-0000-0000-000000000001',
  1,
  'sample-video-non-hypnosis-breathing',
  '[SAMPLE] Non-Hypnosis Gentle Breathing Release',
  '[SAMPLE] नॉन-हिप्नोसिस सौम्य श्वास विश्राम',
  '[SAMPLE] Straightforward breath and muscle relaxation session without hypnosis-style imagery (target 5–6 min). Wellness content only — not medical treatment.',
  '[SAMPLE] बिना हिप्नोसिस-शैली कल्पना के सरल श्वास और मांसपेशी विश्राम सत्र (लक्ष्य 5–6 मिनट)। यह केवल वेलनेस सामग्री है, चिकित्सकीय उपचार नहीं।',
  'non_hypnosis_relaxation',
  '',
  '',
  null,
  320,
  'en',
  false,
  true,
  true,
  '[SAMPLE] Take a gentle breath in for four counts, pause softly, and exhale for six counts. Relax your jaw, shoulders, and hands on each exhale.',
  '[SAMPLE] चार गिनती तक धीरे से सांस लें, कोमल विराम लें, और छह गिनती में सांस छोड़ें। हर सांस के साथ जबड़े, कंधों और हाथों को ढीला छोड़ें।',
  E'WEBVTT\n\n00:00:00.000 --> 00:00:12.000\n[SAMPLE] Take a gentle breath in for four counts.\n\n00:00:12.000 --> 00:00:26.000\nExhale slowly for six counts and soften your shoulders.',
  E'WEBVTT\n\n00:00:00.000 --> 00:00:12.000\n[SAMPLE] चार गिनती तक धीरे से सांस लें।\n\n00:00:12.000 --> 00:00:26.000\nछह गिनती में धीरे-धीरे छोड़ें और कंधों को ढीला करें।',
  'Pending original/licensed upload',
  '[SAMPLE] Replace with verified creator & license record before production release.',
  'published',
  now()
)
on conflict (id) do update set
  day_number = excluded.day_number,
  session_style = excluded.session_style,
  title = excluded.title,
  title_hi = excluded.title_hi,
  description = excluded.description,
  description_hi = excluded.description_hi,
  duration_seconds = excluded.duration_seconds,
  transcript_en = excluded.transcript_en,
  transcript_hi = excluded.transcript_hi,
  caption_vtt_en = excluded.caption_vtt_en,
  caption_vtt_hi = excluded.caption_vtt_hi,
  content_status = excluded.content_status,
  is_published = excluded.is_published,
  is_sample = excluded.is_sample;

-- Add a clearly labelled premium sample metadata row for entitlement verification
insert into public.hypnosis_videos (
  id,
  therapy_day_id,
  day_number,
  slug,
  title,
  title_hi,
  description,
  description_hi,
  session_style,
  video_url,
  video_url_hi,
  thumbnail_url,
  duration_seconds,
  locale,
  is_premium,
  is_sample,
  is_published,
  transcript_en,
  transcript_hi,
  caption_vtt_en,
  caption_vtt_hi,
  license_name,
  attribution_text,
  content_status,
  published_at
) values (
  '60000000-0000-0000-0000-000000000003',
  null,
  16,
  'sample-video-day16-quiet-lantern',
  '[SAMPLE] Day 16 — Quiet Lantern Wind-Down',
  '[SAMPLE] दिन 16 — शांत लालटेन विश्राम',
  '[SAMPLE] Premium hypnosis-style guided visualization placeholder for Day 16 (target 5–6 min). Wellness content only — not medical treatment.',
  '[SAMPLE] दिन 16 के लिए प्रीमियम हिप्नोसिस-शैली निर्देशित विश्राम प्लेसहोल्डर (लक्ष्य 5–6 मिनट)। यह केवल वेलनेस सामग्री है, चिकित्सकीय उपचार नहीं।',
  'hypnosis_style',
  '',
  '',
  null,
  345,
  'en',
  true,
  true,
  true,
  '[SAMPLE] Imagine a warm lantern dimming slowly as evening settles around you...',
  '[SAMPLE] कल्पना करें कि शाम के साथ एक गर्म लालटेन की रोशनी धीरे-धीरे मंद हो रही है...',
  E'WEBVTT\n\n00:00:00.000 --> 00:00:14.000\n[SAMPLE] Imagine a warm lantern dimming slowly around you.',
  E'WEBVTT\n\n00:00:00.000 --> 00:00:14.000\n[SAMPLE] कल्पना करें कि एक गर्म लालटेन धीरे-धीरे मंद हो रही है।',
  'Pending original/licensed upload',
  '[SAMPLE] Replace with verified creator & license record before production release.',
  'published',
  now()
)
on conflict (id) do update set
  day_number = excluded.day_number,
  session_style = excluded.session_style,
  is_premium = excluded.is_premium,
  title = excluded.title,
  title_hi = excluded.title_hi,
  description = excluded.description,
  description_hi = excluded.description_hi,
  duration_seconds = excluded.duration_seconds,
  transcript_en = excluded.transcript_en,
  transcript_hi = excluded.transcript_hi,
  caption_vtt_en = excluded.caption_vtt_en,
  caption_vtt_hi = excluded.caption_vtt_hi,
  content_status = excluded.content_status,
  is_published = excluded.is_published,
  is_sample = excluded.is_sample;
