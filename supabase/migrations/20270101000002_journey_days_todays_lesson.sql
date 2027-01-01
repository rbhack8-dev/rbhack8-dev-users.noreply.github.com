-- Add Today's Lesson columns to public.journey_days (non-destructive)
ALTER TABLE public.journey_days
    ADD COLUMN IF NOT EXISTS cultural_history TEXT NOT NULL DEFAULT '',
    ADD COLUMN IF NOT EXISTS modern_adaptation TEXT NOT NULL DEFAULT '',
    ADD COLUMN IF NOT EXISTS safety_information TEXT NOT NULL DEFAULT '';

-- Populate clean editable placeholder text only where empty
UPDATE public.journey_days
SET
    cultural_history = 'Day ' || day_number || ' explores the traditional origins of ' || tradition_category || ' as practiced historically to calm the mind and prepare the body for deep evening rest.',
    modern_adaptation = 'In a modern routine, spend 5–10 quiet minutes practicing this ' || tradition_category || ' technique in dim light before bedtime—away from screens and notifications.',
    safety_information = 'Practice gently at your own comfort level. This educational wellness content does not diagnose or treat medical sleep disorders. Consult a qualified healthcare professional for persistent sleep concerns.'
WHERE cultural_history = ''
   OR modern_adaptation = ''
   OR safety_information = '';
