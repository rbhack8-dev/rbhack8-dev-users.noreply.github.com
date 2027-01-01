-- NidraQuell Luxury Redesign Schema & 90-Day Seed Migration
-- 1. Add intro_video_completed to public.profiles
ALTER TABLE public.profiles
    ADD COLUMN IF NOT EXISTS intro_video_completed BOOLEAN NOT NULL DEFAULT false;

-- 2. Standalone 5 Daily Relaxation Videos table (separate from 90-day course)
CREATE TABLE IF NOT EXISTS public.daily_relaxation_videos (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    video_order SMALLINT UNIQUE NOT NULL CHECK (video_order BETWEEN 1 AND 5),
    title TEXT NOT NULL,
    description TEXT NOT NULL DEFAULT '',
    video_url TEXT NOT NULL DEFAULT '',
    duration_seconds INTEGER NOT NULL DEFAULT 300,
    is_active BOOLEAN NOT NULL DEFAULT true,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- 3. 90-Day Journey Days table
CREATE TABLE IF NOT EXISTS public.journey_days (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    day_number SMALLINT UNIQUE NOT NULL CHECK (day_number BETWEEN 1 AND 90),
    tradition_category TEXT NOT NULL DEFAULT 'Yoga Nidra',
    tradition_title TEXT NOT NULL,
    tradition_video_url TEXT NOT NULL DEFAULT '',
    relaxation_title TEXT NOT NULL,
    relaxation_video_url TEXT NOT NULL DEFAULT '',
    hypnosis_title TEXT NOT NULL,
    hypnosis_video_url TEXT NOT NULL DEFAULT '',
    is_free_trial BOOLEAN NOT NULL DEFAULT false,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- 4. Selectable Sleeping Sounds catalog table
CREATE TABLE IF NOT EXISTS public.sleeping_sounds (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    slug TEXT UNIQUE NOT NULL,
    title TEXT NOT NULL,
    category TEXT NOT NULL DEFAULT 'Ambient',
    audio_url TEXT NOT NULL DEFAULT '',
    duration_seconds INTEGER NOT NULL DEFAULT 900,
    is_free_trial BOOLEAN NOT NULL DEFAULT true,
    sort_order SMALLINT NOT NULL DEFAULT 1,
    is_active BOOLEAN NOT NULL DEFAULT true,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- 5. Daily Nutrition & Supplements Plans (Days 1-90)
CREATE TABLE IF NOT EXISTS public.daily_nutrition_plans (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    day_number SMALLINT NOT NULL CHECK (day_number BETWEEN 1 AND 90),
    meal_type TEXT NOT NULL CHECK (meal_type IN ('breakfast', 'lunch', 'dinner', 'supplement')),
    diet_preference TEXT NOT NULL DEFAULT 'both' CHECK (diet_preference IN ('veg', 'non_veg', 'both')),
    title TEXT NOT NULL,
    description TEXT NOT NULL DEFAULT '',
    items JSONB NOT NULL DEFAULT '[]'::jsonb,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    UNIQUE (day_number, meal_type, diet_preference)
);

-- 6. User 90-Day Journey Progress table
CREATE TABLE IF NOT EXISTS public.user_journey_progress (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
    day_number SMALLINT NOT NULL CHECK (day_number BETWEEN 1 AND 90),
    completed_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    tradition_done BOOLEAN NOT NULL DEFAULT false,
    relaxation_done BOOLEAN NOT NULL DEFAULT false,
    sound_done BOOLEAN NOT NULL DEFAULT false,
    hypnosis_done BOOLEAN NOT NULL DEFAULT false,
    nutrition_done BOOLEAN NOT NULL DEFAULT false,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    UNIQUE (user_id, day_number)
);

-- 7. Enable RLS on all 5 new tables
ALTER TABLE public.daily_relaxation_videos ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.journey_days ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.sleeping_sounds ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.daily_nutrition_plans ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.user_journey_progress ENABLE ROW LEVEL SECURITY;

-- Grant Data API table privileges (RLS enforces row-level access)
GRANT SELECT, INSERT, UPDATE, DELETE ON TABLE public.daily_relaxation_videos TO authenticated;
GRANT SELECT, INSERT, UPDATE, DELETE ON TABLE public.journey_days TO authenticated;
GRANT SELECT, INSERT, UPDATE, DELETE ON TABLE public.sleeping_sounds TO authenticated;
GRANT SELECT, INSERT, UPDATE, DELETE ON TABLE public.daily_nutrition_plans TO authenticated;
GRANT SELECT, INSERT, UPDATE, DELETE ON TABLE public.user_journey_progress TO authenticated;

-- Catalog read policies (authenticated users read active/published; admins manage all)
DROP POLICY IF EXISTS "drv_select_active_or_admin" ON public.daily_relaxation_videos;
DROP POLICY IF EXISTS "drv_admin_all" ON public.daily_relaxation_videos;
CREATE POLICY "drv_select_active_or_admin" ON public.daily_relaxation_videos
    FOR SELECT TO authenticated
    USING (is_active = true OR public.is_admin());
CREATE POLICY "drv_admin_all" ON public.daily_relaxation_videos
    FOR ALL TO authenticated
    USING (public.is_admin()) WITH CHECK (public.is_admin());

DROP POLICY IF EXISTS "jd_select_all_or_admin" ON public.journey_days;
DROP POLICY IF EXISTS "jd_admin_all" ON public.journey_days;
CREATE POLICY "jd_select_all_or_admin" ON public.journey_days
    FOR SELECT TO authenticated
    USING (true);
CREATE POLICY "jd_admin_all" ON public.journey_days
    FOR ALL TO authenticated
    USING (public.is_admin()) WITH CHECK (public.is_admin());

DROP POLICY IF EXISTS "ss_select_active_or_admin" ON public.sleeping_sounds;
DROP POLICY IF EXISTS "ss_admin_all" ON public.sleeping_sounds;
CREATE POLICY "ss_select_active_or_admin" ON public.sleeping_sounds
    FOR SELECT TO authenticated
    USING (is_active = true OR public.is_admin());
CREATE POLICY "ss_admin_all" ON public.sleeping_sounds
    FOR ALL TO authenticated
    USING (public.is_admin()) WITH CHECK (public.is_admin());

DROP POLICY IF EXISTS "dnp_select_all_or_admin" ON public.daily_nutrition_plans;
DROP POLICY IF EXISTS "dnp_admin_all" ON public.daily_nutrition_plans;
CREATE POLICY "dnp_select_all_or_admin" ON public.daily_nutrition_plans
    FOR SELECT TO authenticated
    USING (true);
CREATE POLICY "dnp_admin_all" ON public.daily_nutrition_plans
    FOR ALL TO authenticated
    USING (public.is_admin()) WITH CHECK (public.is_admin());

-- User Journey Progress strict owner RLS
DROP POLICY IF EXISTS "ujp_select_own_or_admin" ON public.user_journey_progress;
DROP POLICY IF EXISTS "ujp_insert_own" ON public.user_journey_progress;
DROP POLICY IF EXISTS "ujp_update_own" ON public.user_journey_progress;
DROP POLICY IF EXISTS "ujp_delete_own_or_admin" ON public.user_journey_progress;
CREATE POLICY "ujp_select_own_or_admin" ON public.user_journey_progress
    FOR SELECT TO authenticated
    USING ((select auth.uid()) = user_id OR public.is_admin());
CREATE POLICY "ujp_insert_own" ON public.user_journey_progress
    FOR INSERT TO authenticated
    WITH CHECK ((select auth.uid()) = user_id);
CREATE POLICY "ujp_update_own" ON public.user_journey_progress
    FOR UPDATE TO authenticated
    USING ((select auth.uid()) = user_id)
    WITH CHECK ((select auth.uid()) = user_id);
CREATE POLICY "ujp_delete_own_or_admin" ON public.user_journey_progress
    FOR DELETE TO authenticated
    USING ((select auth.uid()) = user_id OR public.is_admin());

-- 8. Seed exact 5 standalone Daily Relaxation Videos
INSERT INTO public.daily_relaxation_videos (video_order, title, description, video_url, duration_seconds, is_active)
VALUES
    (1, 'Video 1 — Box Breathing', 'Calm 4-4-4-4 breathing rhythm to quiet a racing mind before bed.', '', 300, true),
    (2, 'Video 2 — 4-7-8 Evening Breath', 'Extended exhale technique designed to ease evening tension.', '', 360, true),
    (3, 'Video 3 — Alternate Nostril Flow', 'Gentle Nadi Shodhana balancing breath for restful transition.', '', 420, true),
    (4, 'Video 4 — Body Scan Release', 'Progressive head-to-toe muscle relaxation guided breath session.', '', 480, true),
    (5, 'Video 5 — Deep Belly Breathing', 'Slow diaphragmatic breathing to soften the nervous system.', '', 360, true)
ON CONFLICT (video_order) DO NOTHING;

-- 9. Seed all 90 Journey Days (Days 1-7 free trial, Days 8-90 paid)
INSERT INTO public.journey_days (
    day_number,
    tradition_category,
    tradition_title,
    tradition_video_url,
    relaxation_title,
    relaxation_video_url,
    hypnosis_title,
    hypnosis_video_url,
    is_free_trial
)
SELECT
    d,
    CASE ((d - 1) / 10)
        WHEN 0 THEN 'Yoga Nidra'
        WHEN 1 THEN 'Pranayama'
        WHEN 2 THEN 'Ayurvedic Wind-Down'
        WHEN 3 THEN 'Mindfulness'
        WHEN 4 THEN 'Daoist Rest'
        WHEN 5 THEN 'Stoic Reflection'
        WHEN 6 THEN 'Sufi Stillness'
        WHEN 7 THEN 'Tibetan Calm'
        ELSE 'Integrated Sleep Ritual'
    END,
    'Day ' || d || ' — Tradition Technique',
    '',
    'Day ' || d || ' — Daily Relaxation',
    '',
    'Day ' || d || ' — Guided Sleep Hypnosis',
    CASE WHEN d = 1 THEN
        'https://yrhkmiwprgveztxosfss.supabase.co/storage/v1/object/sign/somniva-videos/Day%20001/205921.mp4?token=eyJraWQiOiI0YmZhZDUxMC1iNGM1LTQ0YWYtODljOS0zN2Y0ZjdhODRiODAiLCJhbGciOiJFUzI1NiJ9.eyJ1cmwiOiJzb21uaXZhLXZpZGVvcy9EYXkgMDAxLzIwNTkyMS5tcDQiLCJzY29wZSI6ImRvd25sb2FkIiwiaWF0IjoxNzk4MzkzNzE5LCJleHAiOjE4Mjk5Mjk3MTl9.cDlyerwky7QoOPY42SKN-s2pl19PxvTDlwdr1UTEC5XCXnZZrEl33P03zFJlVHTZCuBs2WR7ZDf9zAKZhvIWmg'
    ELSE '' END,
    (d <= 7)
FROM generate_series(1, 90) AS d
ON CONFLICT (day_number) DO NOTHING;

-- 10. Seed selectable Sleeping Sounds catalog
INSERT INTO public.sleeping_sounds (slug, title, category, audio_url, duration_seconds, is_free_trial, sort_order, is_active)
VALUES
    ('calm-night-melody', 'Calm Night Relaxation', 'Ambient', 'https://yrhkmiwprgveztxosfss.supabase.co/storage/v1/object/sign/somniva%20audio/atlasaudio-relax-511892.mp3?token=eyJraWQiOiI0YmZhZDUxMC1iNGM1LTQ0YWYtODljOS0zN2Y0ZjdhODRiODAiLCJhbGciOiJFUzI1NiJ9.eyJ1cmwiOiJzb21uaXZhIGF1ZGlvL2F0bGFzYXVkaW8tcmVsYXgtNTExODkyLm1wMyIsInNjb3BlIjoiZG93bmxvYWQiLCJpYXQiOjE3OTgzODI4NDYsImV4cCI6MTk1NjA2Mjg0Nn0.V7nUFpLWy4dIaL9eulCMU4CK-EJR1glTiD2r0_9jFmxdgMO0UERBvEaBasBmKnsHLj4pywUAumGB5csRtLta2g', 900, true, 1, true),
    ('gentle-rain', 'Gentle Monsoon Rain', 'Nature', '', 1200, true, 2, true),
    ('ocean-waves', 'Midnight Ocean Waves', 'Nature', '', 1200, true, 3, true),
    ('soft-flute', 'Quiet Bamboo Flute', 'Instrumental', '', 900, false, 4, true),
    ('brown-noise', 'Deep Warm Brown Noise', 'Noise', '', 1800, false, 5, true),
    ('temple-chimes', 'Evening Temple Chimes', 'Ambient', '', 900, false, 6, true)
ON CONFLICT (slug) DO NOTHING;

-- 11. Seed Days 1-90 Daily Nutrition & Supplement Plans (Breakfast, Lunch, Dinner, Supplement)
INSERT INTO public.daily_nutrition_plans (day_number, meal_type, diet_preference, title, description, items)
SELECT
    d,
    'breakfast',
    'both',
    CASE (d % 3)
        WHEN 1 THEN 'Warm Oats & Almond Bowl'
        WHEN 2 THEN 'Moong Dal Chilla with Mint'
        ELSE 'Poha with Peanuts & Seeds'
    END,
    'Balanced, steady-energy morning meal to anchor daytime circadian alertness.',
    CASE (d % 3)
        WHEN 1 THEN '["Rolled oats","Soaked almonds","Pumpkin seeds","Pinch of cinnamon"]'::jsonb
        WHEN 2 THEN '["Moong dal batter","Spinach","Mint chutney","Coriander"]'::jsonb
        ELSE '["Flattened rice (poha)","Roasted peanuts","Flax seeds","Lemon"]'::jsonb
    END
FROM generate_series(1, 90) AS d
ON CONFLICT (day_number, meal_type, diet_preference) DO NOTHING;

INSERT INTO public.daily_nutrition_plans (day_number, meal_type, diet_preference, title, description, items)
SELECT
    d,
    'lunch',
    'veg',
    CASE (d % 3)
        WHEN 1 THEN 'Dal Tadka, Brown Rice & Salad'
        WHEN 2 THEN 'Paneer Bhurji & Multigrain Roti'
        ELSE 'Rajma Bowl with Curd'
    END,
    'Wholesome vegetarian midday meal supporting sustained afternoon focus.',
    CASE (d % 3)
        WHEN 1 THEN '["Yellow dal","Steamed brown rice","Cucumber salad","Ghee (1 tsp)"]'::jsonb
        WHEN 2 THEN '["Low-fat paneer","Multigrain roti","Mixed greens","Tomatoes"]'::jsonb
        ELSE '["Kidney bean curry","Jeera rice","Plain curd","Roasted cumin"]'::jsonb
    END
FROM generate_series(1, 90) AS d
ON CONFLICT (day_number, meal_type, diet_preference) DO NOTHING;

INSERT INTO public.daily_nutrition_plans (day_number, meal_type, diet_preference, title, description, items)
SELECT
    d,
    'lunch',
    'non_veg',
    CASE (d % 3)
        WHEN 1 THEN 'Grilled Chicken & Quinoa Salad'
        WHEN 2 THEN 'Egg Curry with Multigrain Roti'
        ELSE 'Steamed Fish with Herb Rice'
    END,
    'Protein-rich balanced lunch supporting steady energy through the afternoon.',
    CASE (d % 3)
        WHEN 1 THEN '["Grilled chicken breast","Quinoa","Leafy greens","Olive oil"]'::jsonb
        WHEN 2 THEN '["Boiled eggs","Light tomato gravy","Multigrain roti","Salad"]'::jsonb
        ELSE '["White fish fillet","Herb rice","Steamed broccoli","Lemon"]'::jsonb
    END
FROM generate_series(1, 90) AS d
ON CONFLICT (day_number, meal_type, diet_preference) DO NOTHING;

INSERT INTO public.daily_nutrition_plans (day_number, meal_type, diet_preference, title, description, items)
SELECT
    d,
    'dinner',
    'veg',
    CASE (d % 3)
        WHEN 1 THEN 'Warm Moong Khichdi & Soup'
        WHEN 2 THEN 'Palak Dal with Soft Phulka'
        ELSE 'Lauki Vegetable Stew & Millet'
    END,
    'Light, easy-to-digest evening meal at least 2–3 hours before bedtime.',
    CASE (d % 3)
        WHEN 1 THEN '["Moong dal khichdi","Clear vegetable soup","Pinch of turmeric"]'::jsonb
        WHEN 2 THEN '["Spinach lentil soup","2 soft phulkas","Steamed carrots"]'::jsonb
        ELSE '["Bottle gourd stew","Foxtail millet","Fresh coriander"]'::jsonb
    END
FROM generate_series(1, 90) AS d
ON CONFLICT (day_number, meal_type, diet_preference) DO NOTHING;

INSERT INTO public.daily_nutrition_plans (day_number, meal_type, diet_preference, title, description, items)
SELECT
    d,
    'dinner',
    'non_veg',
    CASE (d % 3)
        WHEN 1 THEN 'Light Chicken Clear Soup & Toast'
        WHEN 2 THEN 'Steamed Fish with Zucchini'
        ELSE 'Soft Boiled Egg & Veg Broth'
    END,
    'Light, protein-balanced evening meal at least 2–3 hours before sleep.',
    CASE (d % 3)
        WHEN 1 THEN '["Chicken broth","Shredded chicken","Carrots & celery","Whole-grain toast"]'::jsonb
        WHEN 2 THEN '["Steamed fish","Sauteed zucchini","Light herbs","Warm broth"]'::jsonb
        ELSE '["2 boiled eggs","Warm vegetable broth","Spinach","Black pepper"]'::jsonb
    END
FROM generate_series(1, 90) AS d
ON CONFLICT (day_number, meal_type, diet_preference) DO NOTHING;

INSERT INTO public.daily_nutrition_plans (day_number, meal_type, diet_preference, title, description, items)
SELECT
    d,
    'supplement',
    'both',
    CASE (d % 3)
        WHEN 1 THEN 'Warm Turmeric Milk & Hydration'
        WHEN 2 THEN 'Chamomile Herbal Infusion'
        ELSE 'Soaked Walnuts & Warm Water'
    END,
    'Gentle, food-first evening nourishment. Always consult a qualified healthcare professional before starting any supplement.',
    CASE (d % 3)
        WHEN 1 THEN '["Warm milk (or almond milk)","Pinch of turmeric","Pinch of nutmeg"]'::jsonb
        WHEN 2 THEN '["Caffeine-free chamomile tea","Warm water","Calm sip 60 min before bed"]'::jsonb
        ELSE '["2 soaked walnuts","3 soaked almonds","Warm water"]'::jsonb
    END
FROM generate_series(1, 90) AS d
ON CONFLICT (day_number, meal_type, diet_preference) DO NOTHING;
