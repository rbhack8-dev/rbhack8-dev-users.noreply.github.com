-- SOMNIVA Phase 6: SAMPLE 90-Day Course Seed Data (NOT PRODUCTION CONTENT)
--
-- IMPORTANT:
--   * Every record has `is_sample = true` and `[SAMPLE]` labels.
--   * No historical facts are invented; fields clearly mark where reviewed
--     cultural history, modern adaptations, citations, and safety guidance
--     must be entered by administrators before publishing.
--   * All statements are idempotent (`on conflict ... do update`).

-- 6 Programme Sections (Days 1-15, 16-30, 31-45, 46-60, 61-75, 76-90)
insert into public.traditions (
  id, slug, name, name_hi, description, description_hi,
  origin_region, day_range_start, day_range_end, sort_order,
  cultural_history_en, cultural_history_hi,
  modern_adaptation_en, modern_adaptation_hi,
  safety_notes_en, safety_notes_hi,
  evidence_grade, is_sample, is_published
)
values
  (
    '11000000-0000-0000-0000-000000000001',
    'phase6-sample-indian-traditions',
    '[SAMPLE] Indian Traditions',
    '[SAMPLE] भारतीय परंपराएँ',
    '[SAMPLE] Days 1–15 programme section placeholder covering breathwork, rest awareness, and evening routines.',
    '[SAMPLE] दिन 1–15 कार्यक्रम अनुभाग प्लेसहोल्डर: श्वास अभ्यास, विश्राम जागरूकता और संध्या दिनचर्या।',
    'South Asia',
    1, 15, 1,
    '[SAMPLE] Editorial placeholder — add verified, cited historical context before production publishing.',
    '[SAMPLE] संपादकीय प्लेसहोल्डर — प्रकाशन से पहले सत्यापित और संदर्भित ऐतिहासिक विवरण जोड़ें।',
    '[SAMPLE] Modern wellness adaptation placeholder describing gentle, non-medical evening relaxation practices.',
    '[SAMPLE] आधुनिक कल्याण रूपांतरण प्लेसहोल्डर: शाम के सहज विश्राम अभ्यास।',
    '[SAMPLE] Educational content only; not medical advice. Stop any practice that causes discomfort and consult a qualified clinician for persistent insomnia.',
    '[SAMPLE] केवल शैक्षिक सामग्री; यह चिकित्सीय सलाह नहीं है। असुविधा होने पर अभ्यास रोकें और लगातार अनिद्रा में चिकित्सक से परामर्श लें।',
    'B', true, true
  ),
  (
    '11000000-0000-0000-0000-000000000002',
    'phase6-sample-chinese-traditions',
    '[SAMPLE] Chinese Traditions',
    '[SAMPLE] चीनी परंपराएँ',
    '[SAMPLE] Days 16–30 programme section placeholder for gentle movement and evening balance themes.',
    '[SAMPLE] दिन 16–30 कार्यक्रम अनुभाग प्लेसहोल्डर: सौम्य गति और संध्या संतुलन विषय।',
    'East Asia',
    16, 30, 2,
    '[SAMPLE] Editorial placeholder — add verified, cited historical context before production publishing.',
    '[SAMPLE] संपादकीय प्लेसहोल्डर — प्रकाशन से पहले सत्यापित ऐतिहासिक विवरण जोड़ें।',
    '[SAMPLE] Modern adaptation placeholder focusing on calm pacing and body awareness before sleep.',
    '[SAMPLE] आधुनिक रूपांतरण प्लेसहोल्डर: सोने से पहले शांत गति और शरीर जागरूकता।',
    '[SAMPLE] Educational content only; adapt gentle movements to personal comfort.',
    '[SAMPLE] केवल शैक्षिक सामग्री; सौम्य अभ्यास अपनी सहजता के अनुसार करें।',
    'C', true, true
  ),
  (
    '11000000-0000-0000-0000-000000000003',
    'phase6-sample-japanese-traditions',
    '[SAMPLE] Japanese Traditions',
    '[SAMPLE] जापानी परंपराएँ',
    '[SAMPLE] Days 31–45 programme section placeholder exploring calm sensory environments and wind-down habits.',
    '[SAMPLE] दिन 31–45 कार्यक्रम अनुभाग प्लेसहोल्डर: शांत संवेदी वातावरण और संध्या आदतें।',
    'East Asia',
    31, 45, 3,
    '[SAMPLE] Editorial placeholder — add verified, cited historical context before production publishing.',
    '[SAMPLE] संपादकीय प्लेसहोल्डर — प्रकाशन से पहले सत्यापित ऐतिहासिक विवरण जोड़ें।',
    '[SAMPLE] Modern adaptation placeholder describing simplified evening transition cues.',
    '[SAMPLE] आधुनिक रूपांतरण प्लेसहोल्डर: सरल संध्या विश्राम संकेत।',
    '[SAMPLE] Educational content only; avoid overly hot baths if advised by a clinician.',
    '[SAMPLE] केवल शैक्षिक सामग्री; अत्यधिक गर्म स्नान से पहले स्वास्थ्य स्थिति का ध्यान रखें।',
    'C', true, true
  ),
  (
    '11000000-0000-0000-0000-000000000004',
    'phase6-sample-tibetan-himalayan',
    '[SAMPLE] Tibetan and Himalayan-inspired Practices',
    '[SAMPLE] तिब्बती एवं हिमालय-प्रेरित अभ्यास',
    '[SAMPLE] Days 46–60 programme section placeholder for quiet reflection and breath pacing.',
    '[SAMPLE] दिन 46–60 कार्यक्रम अनुभाग प्लेसहोल्डर: शांत चिंतन और श्वास लय।',
    'Himalayan Region',
    46, 60, 4,
    '[SAMPLE] Editorial placeholder — add verified, cited historical context before production publishing.',
    '[SAMPLE] संपादकीय प्लेसहोल्डर — प्रकाशन से पहले सत्यापित ऐतिहासिक विवरण जोड़ें।',
    '[SAMPLE] Modern adaptation placeholder for brief, accessible mindfulness exercises.',
    '[SAMPLE] आधुनिक रूपांतरण प्लेसहोल्डर: संक्षिप्त और सुलभ सचेतनता अभ्यास।',
    '[SAMPLE] Educational content only; discontinue if reflective exercises feel distressing.',
    '[SAMPLE] केवल शैक्षिक सामग्री; यदि कोई अभ्यास असहज लगे तो रुक जाएं।',
    'D', true, true
  ),
  (
    '11000000-0000-0000-0000-000000000005',
    'phase6-sample-ancient-mediterranean',
    '[SAMPLE] Ancient Mediterranean Traditions',
    '[SAMPLE] प्राचीन भूमध्यसागरीय परंपराएँ',
    '[SAMPLE] Days 61–75 programme section placeholder for journaling and evening reflection themes.',
    '[SAMPLE] दिन 61–75 कार्यक्रम अनुभाग प्लेसहोल्डर: लेखन और संध्या आत्मचिंतन।',
    'Mediterranean',
    61, 75, 5,
    '[SAMPLE] Editorial placeholder — add verified, cited historical context before production publishing.',
    '[SAMPLE] संपादकीय प्लेसहोल्डर — प्रकाशन से पहले सत्यापित ऐतिहासिक विवरण जोड़ें।',
    '[SAMPLE] Modern adaptation placeholder for brief worry-dump and gratitude journaling.',
    '[SAMPLE] आधुनिक रूपांतरण प्लेसहोल्डर: संक्षिप्त विचार-लेखन और कृतज्ञता डायरी।',
    '[SAMPLE] Educational content only; seek professional support for persistent anxiety or mood concerns.',
    '[SAMPLE] केवल शैक्षिक सामग्री; लगातार चिंता या तनाव के लिए विशेषज्ञ से परामर्श लें।',
    'B', true, true
  ),
  (
    '11000000-0000-0000-0000-000000000006',
    'phase6-sample-nordic-world',
    '[SAMPLE] Nordic and Other World Traditions',
    '[SAMPLE] नॉर्डिक और अन्य विश्व परंपराएँ',
    '[SAMPLE] Days 76–90 programme section placeholder for cozy routines, light cues, and long-term integration.',
    '[SAMPLE] दिन 76–90 कार्यक्रम अनुभाग प्लेसहोल्डर: आरामदायक दिनचर्या, प्रकाश संकेत और दीर्घकालिक अभ्यास।',
    'Nordic & Global',
    76, 90, 6,
    '[SAMPLE] Editorial placeholder — add verified, cited historical context before production publishing.',
    '[SAMPLE] संपादकीय प्लेसहोल्डर — प्रकाशन से पहले सत्यापित ऐतिहासिक विवरण जोड़ें।',
    '[SAMPLE] Modern adaptation placeholder pairing cool, dim bedroom cues with sustainable habits.',
    '[SAMPLE] आधुनिक रूपांतरण प्लेसहोल्डर: ठंडे, शांत शयनकक्ष वातावरण और टिकाऊ आदतें।',
    '[SAMPLE] Educational content only; maintain safe indoor temperatures and lighting.',
    '[SAMPLE] केवल शैक्षिक सामग्री; सुरक्षित कमरे का तापमान और प्रकाश व्यवस्था बनाए रखें।',
    'A', true, true
  )
on conflict (slug) do update set
  name = excluded.name,
  name_hi = excluded.name_hi,
  description = excluded.description,
  description_hi = excluded.description_hi,
  day_range_start = excluded.day_range_start,
  day_range_end = excluded.day_range_end,
  sort_order = excluded.sort_order,
  cultural_history_en = excluded.cultural_history_en,
  cultural_history_hi = excluded.cultural_history_hi,
  modern_adaptation_en = excluded.modern_adaptation_en,
  modern_adaptation_hi = excluded.modern_adaptation_hi,
  safety_notes_en = excluded.safety_notes_en,
  safety_notes_hi = excluded.safety_notes_hi,
  evidence_grade = excluded.evidence_grade,
  is_sample = true,
  is_published = true;

-- Link existing sample therapy days 1 & 2 to Section 1 (Indian Traditions)
update public.therapy_days
set tradition_id = '11000000-0000-0000-0000-000000000001',
    evidence_grade = 'B'
where day_number in (1, 2) and is_sample = true;

-- Representative sample days for sections 2–6 (so every tradition page shows real backend data)
insert into public.therapy_days (id, tradition_id, day_number, title, title_hi, theme, summary, summary_hi, evidence_grade, is_sample, is_published)
values
  ('41000000-0000-0000-0000-000000000016', '11000000-0000-0000-0000-000000000002', 16, '[SAMPLE] Day 16: Section 2 Intro', '[SAMPLE] दिन 16: अनुभाग 2 परिचय', 'gentle_movement', '[SAMPLE] Sample opening day for Chinese Traditions (Days 16–30).', '[SAMPLE] चीनी परंपराएँ (दिन 16–30) का नमूना प्रारंभिक दिन।', 'C', true, true),
  ('41000000-0000-0000-0000-000000000031', '11000000-0000-0000-0000-000000000003', 31, '[SAMPLE] Day 31: Section 3 Intro', '[SAMPLE] दिन 31: अनुभाग 3 परिचय', 'environment', '[SAMPLE] Sample opening day for Japanese Traditions (Days 31–45).', '[SAMPLE] जापानी परंपराएँ (दिन 31–45) का नमूना प्रारंभिक दिन।', 'C', true, true),
  ('41000000-0000-0000-0000-000000000046', '11000000-0000-0000-0000-000000000004', 46, '[SAMPLE] Day 46: Section 4 Intro', '[SAMPLE] दिन 46: अनुभाग 4 परिचय', 'reflection', '[SAMPLE] Sample opening day for Tibetan & Himalayan-inspired Practices (Days 46–60).', '[SAMPLE] तिब्बती एवं हिमालय-प्रेरित अभ्यास (दिन 46–60) का नमूना प्रारंभिक दिन।', 'D', true, true),
  ('41000000-0000-0000-0000-000000000061', '11000000-0000-0000-0000-000000000005', 61, '[SAMPLE] Day 61: Section 5 Intro', '[SAMPLE] दिन 61: अनुभाग 5 परिचय', 'journaling', '[SAMPLE] Sample opening day for Ancient Mediterranean Traditions (Days 61–75).', '[SAMPLE] प्राचीन भूमध्यसागरीय परंपराएँ (दिन 61–75) का नमूना प्रारंभिक दिन।', 'B', true, true),
  ('41000000-0000-0000-0000-000000000076', '11000000-0000-0000-0000-000000000006', 76, '[SAMPLE] Day 76: Section 6 Intro', '[SAMPLE] दिन 76: अनुभाग 6 परिचय', 'integration', '[SAMPLE] Sample opening day for Nordic & Other World Traditions (Days 76–90).', '[SAMPLE] नॉर्डिक और अन्य विश्व परंपराएँ (दिन 76–90) का नमूना प्रारंभिक दिन।', 'A', true, true)
on conflict (day_number) do update set
  tradition_id = excluded.tradition_id,
  evidence_grade = excluded.evidence_grade,
  is_sample = true,
  is_published = true;

-- Update existing sample lessons with separated cultural history / modern adaptation / safety / grade
update public.lessons
set cultural_history_en = '[SAMPLE] Editorial placeholder — insert cited historical background during content review.',
    cultural_history_hi = '[SAMPLE] संपादकीय प्लेसहोल्डर — समीक्षा के दौरान संदर्भित ऐतिहासिक पृष्ठभूमि जोड़ें।',
    modern_adaptation_en = '[SAMPLE] Modern wellness adaptation placeholder — practical non-medical evening routine guidance.',
    modern_adaptation_hi = '[SAMPLE] आधुनिक कल्याण रूपांतरण प्लेसहोल्डर — व्यावहारिक गैर-चिकित्सीय संध्या दिनचर्या।',
    evidence_grade = 'B',
    safety_notes_en = '[SAMPLE] Educational content only; consult a healthcare professional for chronic sleep disorders.',
    safety_notes_hi = '[SAMPLE] केवल शैक्षिक सामग्री; दीर्घकालिक नींद समस्याओं के लिए चिकित्सक से परामर्श लें।',
    reference_notes = '[SAMPLE] Replace with verified peer-reviewed citations before launch.'
where is_sample = true;

-- Sample lessons for days 16, 31, 46, 61, 76
insert into public.lessons (
  id, therapy_day_id, slug, title, title_hi, content, content_hi,
  cultural_history_en, cultural_history_hi,
  modern_adaptation_en, modern_adaptation_hi,
  evidence_grade, safety_notes_en, safety_notes_hi, reference_notes,
  lesson_order, duration_minutes, is_premium, is_sample, is_published
)
values
  ('51000000-0000-0000-0000-000000000016', '41000000-0000-0000-0000-000000000016', 'phase6-sample-lesson-day-16', '[SAMPLE] Gentle Evening Pacing', '[SAMPLE] संध्या शांत गति', '[SAMPLE] Placeholder lesson body for Day 16.', '[SAMPLE] दिन 16 के लिए नमूना पाठ सामग्री।', '[SAMPLE] Verified historical notes pending editorial review.', '[SAMPLE] संपादकीय समीक्षा हेतु सत्यापित ऐतिहासिक टिप्पणी लंबित।', '[SAMPLE] Calm, slow pacing before bedtime.', '[SAMPLE] सोने से पहले धीमी और शांत गति।', 'C', '[SAMPLE] Educational only; listen to your body.', '[SAMPLE] केवल शैक्षिक; शरीर की सहजता का ध्यान रखें।', '[SAMPLE] Replace with verified citation.', 1, 7, false, true, true),
  ('51000000-0000-0000-0000-000000000031', '41000000-0000-0000-0000-000000000031', 'phase6-sample-lesson-day-31', '[SAMPLE] Quiet Sensory Wind-Down', '[SAMPLE] शांत संवेदी विश्राम', '[SAMPLE] Placeholder lesson body for Day 31.', '[SAMPLE] दिन 31 के लिए नमूना पाठ सामग्री।', '[SAMPLE] Verified historical notes pending editorial review.', '[SAMPLE] संपादकीय समीक्षा हेतु सत्यापित ऐतिहासिक टिप्पणी लंबित।', '[SAMPLE] Simplify evening light, sound, and clutter cues.', '[SAMPLE] शाम की रोशनी, ध्वनि और वातावरण को सरल बनाएं।', 'C', '[SAMPLE] Educational only; not medical advice.', '[SAMPLE] केवल शैक्षिक; चिकित्सीय सलाह नहीं।', '[SAMPLE] Replace with verified citation.', 1, 6, false, true, true),
  ('51000000-0000-0000-0000-000000000046', '41000000-0000-0000-0000-000000000046', 'phase6-sample-lesson-day-46', '[SAMPLE] Stillness & Breath Pacing', '[SAMPLE] स्थिरता और श्वास लय', '[SAMPLE] Placeholder lesson body for Day 46.', '[SAMPLE] दिन 46 के लिए नमूना पाठ सामग्री।', '[SAMPLE] Verified historical notes pending editorial review.', '[SAMPLE] संपादकीय समीक्षा हेतु सत्यापित ऐतिहासिक टिप्पणी लंबित।', '[SAMPLE] Brief quiet breath awareness practice.', '[SAMPLE] संक्षिप्त शांत श्वास जागरूकता अभ्यास।', 'D', '[SAMPLE] Stop if any breathing exercise feels uncomfortable.', '[SAMPLE] यदि श्वास अभ्यास असहज लगे तो रुकें।', '[SAMPLE] Replace with verified citation.', 1, 8, false, true, true),
  ('51000000-0000-0000-0000-000000000061', '41000000-0000-0000-0000-000000000061', 'phase6-sample-lesson-day-61', '[SAMPLE] Evening Reflective Journaling', '[SAMPLE] संध्या आत्मचिंतन डायरी', '[SAMPLE] Placeholder lesson body for Day 61.', '[SAMPLE] दिन 61 के लिए नमूना पाठ सामग्री।', '[SAMPLE] Verified historical notes pending editorial review.', '[SAMPLE] संपादकीय समीक्षा हेतु सत्यापित ऐतिहासिक टिप्पणी लंबित।', '[SAMPLE] Write brief notes to unload tomorrow''s tasks.', '[SAMPLE] कल के कार्यों को शांत मन से डायरी में लिखें।', 'B', '[SAMPLE] Seek professional support for persistent distress.', '[SAMPLE] लगातार तनाव में विशेषज्ञ की सहायता लें।', '[SAMPLE] Replace with verified citation.', 1, 6, false, true, true),
  ('51000000-0000-0000-0000-000000000076', '41000000-0000-0000-0000-000000000076', 'phase6-sample-lesson-day-76', '[SAMPLE] Light, Temperature & Habit Integration', '[SAMPLE] प्रकाश, तापमान और आदत संतुलन', '[SAMPLE] Placeholder lesson body for Day 76.', '[SAMPLE] दिन 76 के लिए नमूना पाठ सामग्री।', '[SAMPLE] Verified historical notes pending editorial review.', '[SAMPLE] संपादकीय समीक्षा हेतु सत्यापित ऐतिहासिक टिप्पणी लंबित।', '[SAMPLE] Align morning light cues with calm evening habits.', '[SAMPLE] सुबह के प्रकाश और शाम की शांत आदतों में संतुलन बनाएं।', 'A', '[SAMPLE] Educational only; maintain comfortable room safety.', '[SAMPLE] केवल शैक्षिक; कमरे के आरामदायक तापमान का ध्यान रखें।', '[SAMPLE] Replace with verified citation.', 1, 7, false, true, true)
on conflict (slug) do nothing;

-- Attach evidence grade to existing sample evidence source
update public.evidence_sources
set evidence_grade = 'B'
where id = '30000000-0000-0000-0000-000000000001' and is_sample = true;
