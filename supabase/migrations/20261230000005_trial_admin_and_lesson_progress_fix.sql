-- 1. Add 7-day free trial tracking column to public.profiles
ALTER TABLE public.profiles
    ADD COLUMN IF NOT EXISTS trial_started_at TIMESTAMPTZ NOT NULL DEFAULT NOW();

-- 2. Sync Rupesh Bhardwaj (active owner in admin_role_members) to role = 'admin'
UPDATE public.profiles
SET role = 'admin'
WHERE id = '96032809-8037-4a7d-b16f-c823b99003ba'
   OR id IN (
       SELECT user_id
       FROM public.admin_role_members
       WHERE is_active = true
         AND role IN ('owner', 'admin', 'administrator')
   );

-- 3. Update Free plan details to reflect 7-Day Free Trial terms
UPDATE public.subscription_plans
SET
    display_name = '7-Day Free Trial',
    display_name_hi = '7-दिन का निःशुल्क ट्रायल',
    description = 'Full trial access to introductory lessons and core tools for 7 days. A paid subscription is required to continue after Day 7.',
    description_hi = '7 दिनों के लिए परिचयात्मक पाठों और बुनियादी टूल तक ट्रायल पहुँच। 7 दिन के बाद जारी रखने के लिए सशुल्क सदस्यता आवश्यक है।',
    billing_period_days = 7,
    features = '["7-day free trial access","Introductory lessons","First three programme days","Limited audio previews","Sample guided video","Basic sleep diary","Limited AI allowance (5/hr)","Subscription required after Day 7 to continue"]'::jsonb,
    features_hi = '["7-दिन का निःशुल्क ट्रायल एक्सेस","परिचयात्मक पाठ","पहले तीन कोर्स दिन","सीमित ऑडियो प्रीव्यू","सैंपल निर्देशित वीडियो","बेसिक स्लीप डायरी","सीमित AI सीमा (5/घंटा)","7 दिन के बाद जारी रखने के लिए सदस्यता आवश्यक"]'::jsonb
WHERE plan_code = 'free';

-- 4. Add non-partial UNIQUE constraint on therapy_progress(user_id, therapy_day_id, lesson_id)
-- so PostgREST ON CONFLICT upserts from the Flutter client work reliably.
DO $$
BEGIN
    IF NOT EXISTS (
        SELECT 1
        FROM pg_constraint
        WHERE conname = 'therapy_progress_user_day_lesson_key'
          AND conrelid = 'public.therapy_progress'::regclass
    ) THEN
        ALTER TABLE public.therapy_progress
            ADD CONSTRAINT therapy_progress_user_day_lesson_key
            UNIQUE (user_id, therapy_day_id, lesson_id);
    END IF;
END $$;
