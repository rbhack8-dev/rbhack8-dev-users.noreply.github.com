-- SOMNIVA Phase 4: SAMPLE SEED DATA (NOT FOR PRODUCTION USE)
--
-- Every row inserted here has `is_sample = true` and is explicitly labelled
-- `[SAMPLE]` in its title/name so it is unmistakable from production content.
-- All statements are idempotent (`on conflict do nothing`).

-- Traditions (Sample)
insert into public.traditions (id, slug, name, description, origin_region, sort_order, is_sample, is_published)
values
  (
    '10000000-0000-0000-0000-000000000001',
    'sample-yogic-rest',
    '[SAMPLE] Yogic Rest & Pranayama',
    '[SAMPLE] Placeholder educational tradition describing slow breathing and restorative yoga practices.',
    'India',
    1,
    true,
    true
  ),
  (
    '10000000-0000-0000-0000-000000000002',
    'sample-cbt-i',
    '[SAMPLE] Cognitive Behavioral Sleep Hygiene',
    '[SAMPLE] Placeholder modern behavioral framework for consistent sleep schedules and stimulus control.',
    'Global',
    2,
    true,
    true
  ),
  (
    '10000000-0000-0000-0000-000000000003',
    'sample-draft-tradition',
    '[SAMPLE] Unpublished Draft Tradition',
    '[SAMPLE] Draft record used to verify RLS hides unpublished content from non-admin users.',
    'Global',
    99,
    true,
    false
  )
on conflict (slug) do nothing;

-- Techniques (Sample)
insert into public.techniques (id, tradition_id, slug, category, difficulty, duration_minutes, is_sample, is_published)
values
  (
    '20000000-0000-0000-0000-000000000001',
    '10000000-0000-0000-0000-000000000001',
    'sample-nadi-shodhana',
    'breathwork',
    'beginner',
    8,
    true,
    true
  ),
  (
    '20000000-0000-0000-0000-000000000002',
    '10000000-0000-0000-0000-000000000002',
    'sample-stimulus-control',
    'sleep_hygiene',
    'beginner',
    5,
    true,
    true
  )
on conflict (slug) do nothing;

-- Technique Translations (Sample EN + HI)
insert into public.technique_translations (technique_id, locale, title, summary, instructions, benefits, precautions, is_sample, is_published)
values
  (
    '20000000-0000-0000-0000-000000000001',
    'en',
    '[SAMPLE] Alternate Nostril Breathing',
    '[SAMPLE] Gentle slow-paced breathing exercise for evening wind-down.',
    '[SAMPLE] Sit comfortably, gently alternate nostrils with calm, unhurried breaths for 5–8 minutes.',
    '[SAMPLE] Supports evening calm and breath awareness.',
    '[SAMPLE] Stop if you feel dizzy or uncomfortable.',
    true,
    true
  ),
  (
    '20000000-0000-0000-0000-000000000001',
    'hi',
    '[SAMPLE] अनुलोम-विलोम श्वास अभ्यास',
    '[SAMPLE] शाम को मन शांत करने के लिए धीमी और सहज श्वास अभ्यास।',
    '[SAMPLE] आराम से बैठें और 5–8 मिनट तक शांत गति से बारी-बारी से श्वास लें।',
    '[SAMPLE] विश्राम और श्वास जागरूकता में सहायक।',
    '[SAMPLE] चक्कर या असुविधा महसूस होने पर तुरंत रुकें।',
    true,
    true
  ),
  (
    '20000000-0000-0000-0000-000000000002',
    'en',
    '[SAMPLE] Bed-for-Sleep Stimulus Control',
    '[SAMPLE] Placeholder guide on reserving the bed environment for rest.',
    '[SAMPLE] Keep screens and work outside the bed area to strengthen sleep cues.',
    '[SAMPLE] Reinforces consistent bedtime association.',
    '[SAMPLE] Educational placeholder — not medical advice.',
    true,
    true
  )
on conflict (technique_id, locale) do nothing;

-- Evidence Sources (Sample)
insert into public.evidence_sources (id, technique_id, title, authors, publication, publication_year, source_url, evidence_level, summary, is_sample, is_published)
values
  (
    '30000000-0000-0000-0000-000000000001',
    '20000000-0000-0000-0000-000000000002',
    '[SAMPLE] Placeholder Citation for Sleep Hygiene Guidelines',
    'Sample Author List',
    'Sample Journal (Replace Before Production)',
    2024,
    null,
    'moderate',
    '[SAMPLE] Replace with verified peer-reviewed citation during content review.',
    true,
    true
  )
on conflict (id) do nothing;

-- Therapy Days (Sample)
insert into public.therapy_days (id, day_number, title, title_hi, theme, summary, summary_hi, is_sample, is_published)
values
  (
    '40000000-0000-0000-0000-000000000001',
    1,
    '[SAMPLE] Day 1: Evening Awareness',
    '[SAMPLE] दिन 1: संध्या जागरूकता',
    'foundation',
    '[SAMPLE] Introduces gentle wind-down awareness and baseline sleep logging.',
    '[SAMPLE] शाम की शांत दिनचर्या और नींद डायरी की शुरुआत।',
    true,
    true
  ),
  (
    '40000000-0000-0000-0000-000000000002',
    2,
    '[SAMPLE] Day 2: Breath & Rhythm',
    '[SAMPLE] दिन 2: श्वास और लय',
    'breathwork',
    '[SAMPLE] Explores slow breathing before bed.',
    '[SAMPLE] सोने से पहले धीमी श्वास का अभ्यास।',
    true,
    true
  )
on conflict (day_number) do nothing;

-- Lessons (Sample)
insert into public.lessons (id, therapy_day_id, technique_id, slug, title, title_hi, content, content_hi, lesson_order, duration_minutes, is_premium, is_sample, is_published)
values
  (
    '50000000-0000-0000-0000-000000000001',
    '40000000-0000-0000-0000-000000000001',
    '20000000-0000-0000-0000-000000000002',
    'sample-lesson-day-1-intro',
    '[SAMPLE] Setting Up Your Sleep Sanctuary',
    '[SAMPLE] अपने विश्राम स्थान की तैयारी',
    '[SAMPLE] Placeholder lesson body for Phase 4 backend verification.',
    '[SAMPLE] चरण 4 बैकएंड सत्यापन के लिए नमूना पाठ सामग्री।',
    1,
    6,
    false,
    true,
    true
  ),
  (
    '50000000-0000-0000-0000-000000000002',
    '40000000-0000-0000-0000-000000000002',
    '20000000-0000-0000-0000-000000000001',
    'sample-lesson-day-2-breath',
    '[SAMPLE] Calm Breathing Practice',
    '[SAMPLE] शांत श्वास अभ्यास',
    '[SAMPLE] Placeholder lesson body for evening breathwork.',
    '[SAMPLE] शाम के श्वास अभ्यास के लिए नमूना पाठ सामग्री।',
    1,
    8,
    false,
    true,
    true
  )
on conflict (slug) do nothing;

-- Hypnosis Videos (Sample metadata only — no fake media URLs)
insert into public.hypnosis_videos (id, therapy_day_id, slug, title, title_hi, description, video_url, duration_seconds, locale, is_premium, is_sample, is_published)
values
  (
    '60000000-0000-0000-0000-000000000001',
    '40000000-0000-0000-0000-000000000001',
    'sample-video-evening-drift',
    '[SAMPLE] Evening Drift Visual Guide',
    '[SAMPLE] शाम का शांत दृश्य मार्गदर्शन',
    '[SAMPLE] Metadata placeholder — attach real hosted video URL in Phase 6.',
    '',
    600,
    'en',
    false,
    true,
    true
  )
on conflict (slug) do nothing;

-- Audio Tracks (Sample metadata only — no fake media URLs)
insert into public.audio_tracks (id, technique_id, slug, title, title_hi, category, audio_url, duration_seconds, locale, is_premium, is_sample, is_published)
values
  (
    '70000000-0000-0000-0000-000000000001',
    '20000000-0000-0000-0000-000000000001',
    'sample-audio-rain-calm',
    '[SAMPLE] Gentle Rain Soundscape',
    '[SAMPLE] हल्की बारिश की शांत ध्वनि',
    'soundscape',
    '',
    900,
    'en',
    false,
    true,
    true
  )
on conflict (slug) do nothing;

-- Diet Plans (Sample)
insert into public.diet_plans (id, slug, name, name_hi, diet_type, description, description_hi, is_sample, is_published)
values
  (
    '80000000-0000-0000-0000-000000000001',
    'sample-sattvic-evening-plan',
    '[SAMPLE] Light Evening Sattvic Guide',
    '[SAMPLE] हल्का संध्या सात्विक आहार मार्गदर्शन',
    'sattvic',
    '[SAMPLE] Placeholder educational meal structure for calm digestion before sleep.',
    '[SAMPLE] सोने से पहले हल्के और शांत पाचन के लिए नमूना आहार योजना।',
    true,
    true
  )
on conflict (slug) do nothing;

-- Meal Options (Sample)
insert into public.meal_options (id, diet_plan_id, meal_slot, title, title_hi, description, ingredients, sleep_benefit_note, sort_order, is_sample, is_published)
values
  (
    '81000000-0000-0000-0000-000000000001',
    '80000000-0000-0000-0000-000000000001',
    'bedtime_drink',
    '[SAMPLE] Warm Chamomile or Herbal Infusion',
    '[SAMPLE] गुनगुनी हर्बल चाय',
    '[SAMPLE] Caffeine-free evening warm drink placeholder.',
    array['warm water', 'chamomile or tulsi'],
    '[SAMPLE] Educational placeholder — verify dietary suitability individually.',
    1,
    true,
    true
  )
on conflict (id) do nothing;

-- Daily Routines (Sample)
insert into public.daily_routines (id, technique_id, slug, title, title_hi, time_window, description, description_hi, duration_minutes, sort_order, is_sample, is_published)
values
  (
    '90000000-0000-0000-0000-000000000001',
    '20000000-0000-0000-0000-000000000001',
    'sample-routine-dim-lights',
    '[SAMPLE] Dim Screens & Lights',
    '[SAMPLE] स्क्रीन और रोशनी धीमी करें',
    'wind_down',
    '[SAMPLE] Lower room brightness 60 minutes before target bedtime.',
    '[SAMPLE] सोने से 60 मिनट पहले कमरे की रोशनी कम करें।',
    5,
    1,
    true,
    true
  )
on conflict (slug) do nothing;
