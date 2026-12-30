-- Add subscription_step_completed column & rebrand live subscription_plans rows
-- Safe, non-destructive migration.

alter table public.profiles
  add column if not exists subscription_step_completed boolean not null default false;

-- Backfill any existing users who already completed onboarding so they never repeat it
update public.profiles
set
  terms_accepted = true,
  privacy_accepted = true,
  subscription_step_completed = true
where onboarding_completed = true
  and subscription_step_completed = false;

-- Remove remaining SOMNIVA text from live public.subscription_plans rows
update public.subscription_plans
set
  description = replace(replace(description, 'SOMNIVA', 'NidraQuell'), 'Somniva', 'NidraQuell'),
  description_hi = replace(replace(description_hi, 'SOMNIVA', 'NidraQuell'), 'Somniva', 'NidraQuell'),
  razorpay_plan_id = case
    when razorpay_plan_id is not null then replace(razorpay_plan_id, 'SOMNIVA', 'NIDRAQUELL')
    else null
  end,
  features = (
    select coalesce(jsonb_agg(replace(replace(elem, 'SOMNIVA', 'NidraQuell'), 'Somniva', 'NidraQuell')), '[]'::jsonb)
    from jsonb_array_elements_text(features) as elem
  ),
  features_hi = (
    select coalesce(jsonb_agg(replace(replace(elem, 'SOMNIVA', 'NidraQuell'), 'Somniva', 'NidraQuell')), '[]'::jsonb)
    from jsonb_array_elements_text(features_hi) as elem
  )
where description ilike '%somniva%'
   or description_hi ilike '%somniva%'
   or coalesce(razorpay_plan_id, '') ilike '%somniva%'
   or features::text ilike '%somniva%'
   or features_hi::text ilike '%somniva%';
