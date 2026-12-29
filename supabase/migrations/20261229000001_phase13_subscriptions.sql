-- SOMNIVA Phase 13: Subscription & Payment System
--
-- Adds:
--   * `public.subscription_plans` — server-configurable plans, product IDs,
--     experimental pricing, billing duration, and entitlement flags.
--   * Extends `public.subscriptions` with `grace_period_ends_at`,
--     `auto_renewing`, and `last_verified_at`.
--
-- SECURITY: Clients may ONLY READ `subscription_plans` and their own
-- `subscriptions` / `payment_events` rows. Never allow clients to write
-- active subscription entitlements directly (server-side Edge Function only).

create table if not exists public.subscription_plans (
  plan_code text primary key check (plan_code in ('free', 'standard', 'premium')),
  display_name text not null,
  display_name_hi text not null default '',
  description text not null default '',
  description_hi text not null default '',
  price_minor integer not null default 0 check (price_minor >= 0),
  currency text not null default 'INR',
  billing_period_days integer not null default 90 check (billing_period_days >= 0),
  is_experimental_pricing boolean not null default true,
  android_product_id text,
  ios_product_id text,
  ai_hourly_limit integer not null default 5 check (ai_hourly_limit >= 0),
  features jsonb not null default '[]'::jsonb,
  features_hi jsonb not null default '[]'::jsonb,
  sort_order integer not null default 0,
  is_active boolean not null default true,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

drop trigger if exists set_updated_at_subscription_plans on public.subscription_plans;
create trigger set_updated_at_subscription_plans
  before update on public.subscription_plans
  for each row execute function app_internal.set_updated_at();

alter table public.subscription_plans enable row level security;
revoke all on table public.subscription_plans from anon, authenticated;
grant select on table public.subscription_plans to anon, authenticated;

drop policy if exists subscription_plans_select_active on public.subscription_plans;
create policy subscription_plans_select_active
  on public.subscription_plans for select
  to anon, authenticated
  using (is_active = true or (select app_internal.is_admin()));

-- Extend subscriptions for grace periods, renewal & verification timestamps
alter table public.subscriptions
  add column if not exists grace_period_ends_at timestamptz,
  add column if not exists auto_renewing boolean not null default false,
  add column if not exists last_verified_at timestamptz;

-- Ensure clients cannot spoof active entitlements on public.subscriptions
revoke insert, update, delete on table public.subscriptions from anon, authenticated;
revoke insert, update, delete on table public.payment_events from anon, authenticated;

-- Seed configurable experimental plans (NOT final approved prices)
insert into public.subscription_plans (
  plan_code, display_name, display_name_hi,
  description, description_hi,
  price_minor, currency, billing_period_days, is_experimental_pricing,
  android_product_id, ios_product_id, ai_hourly_limit,
  features, features_hi, sort_order, is_active
) values
(
  'free',
  'Free',
  'निःशुल्क',
  'Explore SOMNIVA with introductory lessons and core tools.',
  'परिचयात्मक पाठों और बुनियादी टूल के साथ SOMNIVA देखें।',
  0, 'INR', 0, true,
  null, null, 5,
  '["Introductory lessons","First three programme days","Limited audio previews","Sample guided video","Basic sleep diary","Limited AI allowance (5/hr)"]'::jsonb,
  '["परिचयात्मक पाठ","पहले तीन कोर्स दिन","सीमित ऑडियो प्रीव्यू","सैंपल निर्देशित वीडियो","बेसिक स्लीप डायरी","सीमित AI सीमा (5/घंटा)"]'::jsonb,
  1, true
),
(
  'standard',
  'Standard',
  'स्टैंडर्ड',
  'Complete 90-day sleep wellness journey (experimental pricing proposal).',
  'पूर्ण 90-दिवसीय नींद वेलनेस यात्रा (प्रायोगिक मूल्य प्रस्ताव)।',
  49900, 'INR', 90, true,
  'somniva_standard_90d', 'com.somniva.app.standard.90d', 20,
  '["Full 90-day programme","Core daily lessons","Guided video library","Core sleep sounds","Nutrition guidance","Routine planner","Sleep diary","Standard AI allowance (20/hr)"]'::jsonb,
  '["पूर्ण 90-दिवसीय कोर्स","मुख्य दैनिक पाठ","निर्देशित वीडियो पुस्तकालय","मुख्य स्लीप साउंड","पोषण मार्गदर्शन","दिनचर्या प्लानर","स्लीप डायरी","मानक AI सीमा (20/घंटा)"]'::jsonb,
  2, true
),
(
  'premium',
  'Premium',
  'प्रीमियम',
  'Full access with offline sounds, advanced insights & higher AI limits (experimental pricing proposal).',
  'ऑफ़लाइन ध्वनियों, उन्नत इनसाइट्स और उच्च AI सीमा के साथ पूर्ण पहुँच (प्रायोगिक मूल्य प्रस्ताव)।',
  99900, 'INR', 90, true,
  'somniva_premium_90d', 'com.somniva.app.premium.90d', 60,
  '["All Standard features","Premium sound library","Offline playback where licensed","Advanced progress insights","Higher AI usage limits (60/hr)","Additional personalisation"]'::jsonb,
  '["सभी स्टैंडर्ड सुविधाएँ","प्रीमियम ध्वनि पुस्तकालय","लाइसेंस होने पर ऑफ़लाइन प्लेबैक","उन्नत प्रगति इनसाइट्स","उच्च AI उपयोग सीमा (60/घंटा)","अतिरिक्त वैयक्तिकरण"]'::jsonb,
  3, true
)
on conflict (plan_code) do update set
  display_name = excluded.display_name,
  display_name_hi = excluded.display_name_hi,
  description = excluded.description,
  description_hi = excluded.description_hi,
  price_minor = excluded.price_minor,
  currency = excluded.currency,
  billing_period_days = excluded.billing_period_days,
  is_experimental_pricing = excluded.is_experimental_pricing,
  android_product_id = excluded.android_product_id,
  ios_product_id = excluded.ios_product_id,
  ai_hourly_limit = excluded.ai_hourly_limit,
  features = excluded.features,
  features_hi = excluded.features_hi,
  sort_order = excluded.sort_order,
  is_active = excluded.is_active;
