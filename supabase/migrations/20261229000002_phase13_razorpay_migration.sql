-- SOMNIVA Phase 13 (Updated): Switch Billing Exclusively to Razorpay
--
-- Removes Google Play / Apple App Store product ID columns from
-- `public.subscription_plans` and adds `razorpay_plan_id`.
-- Updates `public.subscriptions` default provider to `'razorpay'`.

alter table public.subscription_plans
  drop column if exists android_product_id,
  drop column if exists ios_product_id,
  add column if not exists razorpay_plan_id text;

alter table public.subscriptions
  alter column provider set default 'none';

-- Populate configurable Razorpay Plan ID placeholders (replace with real IDs
-- created in Razorpay Dashboard -> Subscriptions -> Plans).
update public.subscription_plans
set razorpay_plan_id = null
where plan_code = 'free';

update public.subscription_plans
set razorpay_plan_id = 'plan_SOMNIVA_STANDARD_90D'
where plan_code = 'standard' and razorpay_plan_id is null;

update public.subscription_plans
set razorpay_plan_id = 'plan_SOMNIVA_PREMIUM_90D'
where plan_code = 'premium' and razorpay_plan_id is null;
