-- SOMNIVA Phase 10: 90-Day Nutrition & Meal Planning System
--
-- Extends:
--   * `public.user_preferences` with dietary filters, allergies, intolerances,
--     foods to avoid, budget, cooking time, and meal reminder preferences.
--   * `public.meal_options` with 90-day mapping, Breakfast/Lunch/Evening Snack/
--     Dinner slots, bilingual ingredients & prep steps, allergen tags,
--     substitutions, budget/time tags, and mandatory qualified dietitian review
--     metadata before production publication.
--
-- Also adds `public.dietitian_review_queue` (security_invoker = true) and
-- clearly labelled `[SAMPLE]` meal records (pending dietitian review).
-- No restrictive diets, medicines, or supplements are recommended.

-- 1. Extend user_preferences for nutrition personalization
alter table public.user_preferences
  add column if not exists cuisine_preferences text[] not null default '{}',
  add column if not exists allergies text[] not null default '{}',
  add column if not exists intolerances text[] not null default '{}',
  add column if not exists avoid_foods text[] not null default '{}',
  add column if not exists budget_preference text not null default 'moderate',
  add column if not exists max_cooking_minutes integer not null default 30,
  add column if not exists meal_reminders_enabled boolean not null default false,
  add column if not exists meal_reminder_times jsonb not null default '{"breakfast":480,"lunch":780,"evening_snack":1020,"dinner":1200}'::jsonb;

alter table public.user_preferences
  drop constraint if exists user_preferences_budget_check;
alter table public.user_preferences
  add constraint user_preferences_budget_check check (
    budget_preference in ('budget', 'moderate', 'flexible')
  );

alter table public.user_preferences
  drop constraint if exists user_preferences_max_cooking_check;
alter table public.user_preferences
  add constraint user_preferences_max_cooking_check check (
    max_cooking_minutes >= 5 and max_cooking_minutes <= 180
  );

-- 2. Extend meal_options for 90-day bilingual meal planning & dietitian review
alter table public.meal_options
  add column if not exists day_number integer,
  add column if not exists diet_type text not null default 'vegetarian',
  add column if not exists cuisine_type text not null default 'indian_regional',
  add column if not exists region_label text not null default '',
  add column if not exists description_hi text not null default '',
  add column if not exists ingredients_hi text[] not null default '{}',
  add column if not exists preparation_steps text[] not null default '{}',
  add column if not exists preparation_steps_hi text[] not null default '{}',
  add column if not exists allergens text[] not null default '{}',
  add column if not exists substitutions text not null default '',
  add column if not exists substitutions_hi text not null default '',
  add column if not exists budget_tier text not null default 'moderate',
  add column if not exists prep_time_minutes integer not null default 20,
  add column if not exists dietitian_reviewed boolean not null default false,
  add column if not exists reviewed_by text,
  add column if not exists reviewed_at timestamptz;

alter table public.meal_options
  drop constraint if exists meal_options_meal_slot_check;
alter table public.meal_options
  add constraint meal_options_meal_slot_check check (
    meal_slot in ('morning', 'breakfast', 'lunch', 'evening_snack', 'dinner', 'bedtime_drink')
  );

alter table public.meal_options
  drop constraint if exists meal_options_day_number_check;
alter table public.meal_options
  add constraint meal_options_day_number_check check (
    day_number is null or (day_number >= 1 and day_number <= 90)
  );

alter table public.meal_options
  drop constraint if exists meal_options_diet_type_check;
alter table public.meal_options
  add constraint meal_options_diet_type_check check (
    diet_type in ('vegetarian', 'vegan', 'egg_based', 'non_vegetarian', 'sattvic')
  );

alter table public.meal_options
  drop constraint if exists meal_options_cuisine_type_check;
alter table public.meal_options
  add constraint meal_options_cuisine_type_check check (
    cuisine_type in ('indian_regional', 'international')
  );

alter table public.meal_options
  drop constraint if exists meal_options_budget_tier_check;
alter table public.meal_options
  add constraint meal_options_budget_tier_check check (
    budget_tier in ('budget', 'moderate', 'flexible')
  );

alter table public.meal_options
  drop constraint if exists meal_options_prep_time_check;
alter table public.meal_options
  add constraint meal_options_prep_time_check check (
    prep_time_minutes >= 1 and prep_time_minutes <= 180
  );

-- Production published meals MUST be reviewed by a qualified dietitian.
-- Sample metadata rows (`is_sample = true`) remain clearly labelled as pending review.
alter table public.meal_options
  drop constraint if exists meal_options_dietitian_review_check;
alter table public.meal_options
  add constraint meal_options_dietitian_review_check check (
    is_sample = true
    or is_published = false
    or dietitian_reviewed = true
  );

create index if not exists idx_meal_options_day_slot
  on public.meal_options (is_published, day_number, meal_slot, diet_type);

-- Editorial review queue view (respects caller RLS via security_invoker)
create or replace view public.dietitian_review_queue
with (security_invoker = true) as
select
  id,
  day_number,
  meal_slot,
  diet_type,
  cuisine_type,
  title,
  dietitian_reviewed,
  reviewed_by,
  reviewed_at,
  is_sample,
  is_published,
  updated_at
from public.meal_options
order by coalesce(day_number, 999), meal_slot, title;

-- 3. Seed clearly labelled [SAMPLE] meal records covering all 4 daily slots,
--    all 4 diet types, and Indian regional + International cuisines.
insert into public.meal_options (
  id, diet_plan_id, day_number, meal_slot, diet_type, cuisine_type, region_label,
  title, title_hi, description, description_hi,
  ingredients, ingredients_hi,
  preparation_steps, preparation_steps_hi,
  allergens, substitutions, substitutions_hi,
  budget_tier, prep_time_minutes, sleep_benefit_note,
  dietitian_reviewed, sort_order, is_sample, is_published
) values
-- Breakfast (Vegetarian, Indian Regional)
(
  '81000000-0000-0000-0000-000000000101',
  '80000000-0000-0000-0000-000000000001',
  1, 'breakfast', 'vegetarian', 'indian_regional', 'West India',
  '[SAMPLE] Vegetable Poha with Peanuts',
  '[SAMPLE] मूंगफली वाला सब्ज़ी पोहा',
  '[SAMPLE] Warm flattened rice breakfast with mild spices and vegetables. Pending qualified dietitian review.',
  '[SAMPLE] हल्के मसालों और सब्ज़ियों के साथ गरम पोहा। योग्य आहार विशेषज्ञ की समीक्षा लंबित है।',
  array['Flattened rice (poha)', 'Onion', 'Peas', 'Peanuts', 'Curry leaves', 'Lemon juice'],
  array['पोहा', 'प्याज़', 'मटर', 'मूंगफली', 'करी पत्ता', 'नींबू रस'],
  array['Rinse poha gently and drain.', 'Saute curry leaves, onion, peas, and peanuts.', 'Fold in poha, warm 3 minutes, finish with lemon.'],
  array['पोहा हल्के से धोकर पानी निकाल दें।', 'करी पत्ता, प्याज़, मटर और मूंगफली भूनें।', 'पोहा मिलाकर 3 मिनट गरम करें और नींबू डालें।'],
  array['peanuts'],
  'Replace peanuts with roasted pumpkin seeds or skip for nut-free option.',
  'मूंगफली के स्थान पर भुने कद्दू के बीज उपयोग करें या बिना मेवे के बनाएं।',
  'budget', 15, '[SAMPLE] Balanced morning energy supports steady daytime rhythm.',
  false, 1, true, true
),
-- Breakfast (Vegan, International)
(
  '81000000-0000-0000-0000-000000000102',
  '80000000-0000-0000-0000-000000000001',
  1, 'breakfast', 'vegan', 'international', 'Global',
  '[SAMPLE] Warm Rolled Oats with Banana & Chia',
  '[SAMPLE] केला और चिया के साथ गरम ओट्स',
  '[SAMPLE] Simple plant-based oat bowl with fresh banana. Pending qualified dietitian review.',
  '[SAMPLE] ताज़ा केले के साथ सरल प्लांट-आधारित ओट्स बाउल। योग्य आहार विशेषज्ञ की समीक्षा लंबित है।',
  array['Rolled oats', 'Oat or almond milk', 'Banana', 'Chia seeds', 'Cinnamon'],
  array['रोल्ड ओट्स', 'ओट या बादाम दूध', 'केला', 'चिया बीज', 'दालचीनी'],
  array['Simmer oats in plant milk for 5–7 minutes.', 'Top with sliced banana, chia seeds, and a pinch of cinnamon.'],
  array['ओट्स को प्लांट मिल्क में 5–7 मिनट पकाएँ।', 'ऊपर से केला, चिया बीज और चुटकी दालचीनी डालें।'],
  array['tree_nuts', 'gluten'],
  'Use certified gluten-free oats and oat/soy-free milk as needed.',
  'आवश्यकतानुसार ग्लूटेन-फ्री ओट्स और सुरक्षित प्लांट मिल्क लें।',
  'budget', 10, '[SAMPLE] Gentle morning complex carbohydrates.',
  false, 2, true, true
),
-- Breakfast (Egg-based, International)
(
  '81000000-0000-0000-0000-000000000103',
  '80000000-0000-0000-0000-000000000001',
  1, 'breakfast', 'egg_based', 'international', 'Global',
  '[SAMPLE] Soft Scrambled Eggs on Whole-Grain Toast',
  '[SAMPLE] होल-ग्रेन टोस्ट पर सॉफ्ट स्क्रैम्बल्ड अंडे',
  '[SAMPLE] Protein-rich breakfast option with cooked spinach. Pending qualified dietitian review.',
  '[SAMPLE] पालक के साथ प्रोटीन-युक्त नाश्ता। योग्य आहार विशेषज्ञ की समीक्षा लंबित है।',
  array['Eggs', 'Spinach', 'Whole-grain bread', 'Olive oil', 'Black pepper'],
  array['अंडे', 'पालक', 'होल-ग्रेन ब्रेड', 'ऑलिव ऑयल', 'काली मिर्च'],
  array['Wilt spinach briefly in olive oil.', 'Scramble eggs softly over low heat.', 'Serve over toasted whole-grain bread.'],
  array['पालक को हल्के तेल में नरम करें।', 'धीमी आंच पर अंडे पकाएँ।', 'टोस्ट की हुई ब्रेड पर परोसें।'],
  array['eggs', 'gluten'],
  'Use gluten-free toast or swap eggs for spiced tofu scramble.',
  'ग्लूटेन-फ्री टोस्ट लें या अंडे के स्थान पर टोफू भुर्जी उपयोग करें।',
  'moderate', 15, '[SAMPLE] Steady morning protein option.',
  false, 3, true, true
),
-- Lunch (Vegetarian, Indian Regional)
(
  '81000000-0000-0000-0000-000000000104',
  '80000000-0000-0000-0000-000000000001',
  1, 'lunch', 'vegetarian', 'indian_regional', 'North India',
  '[SAMPLE] Yellow Moong Dal, Steamed Rice & Cucumber Salad',
  '[SAMPLE] पीली मूंग दाल, भाप वाले चावल और खीरा सलाद',
  '[SAMPLE] Light, comforting homestyle midday meal. Pending qualified dietitian review.',
  '[SAMPLE] हल्का और सुपाच्य घर जैसा दोपहर का भोजन। योग्य आहार विशेषज्ञ की समीक्षा लंबित है।',
  array['Split yellow moong dal', 'Basmati rice', 'Cucumber', 'Cumin', 'Turmeric', 'Coriander'],
  array['पीली मूंग दाल', 'बासमती चावल', 'खीरा', 'जीरा', 'हल्दी', 'धनिया'],
  array['Cook rinsed moong dal with turmeric until soft.', 'Prepare light cumin tempering.', 'Serve warm with steamed rice and sliced cucumber.'],
  array['मूंग दाल को हल्दी के साथ नरम होने तक पकाएँ।', 'हल्का जीरा तड़का लगाएँ।', 'गरम चावल और खीरे के साथ परोसें।'],
  array[]::text[],
  'Swap white rice for millets or whole-wheat roti if preferred.',
  'चावल की जगह मिलेट्स या गेहूँ की रोटी ले सकते हैं।',
  'budget', 30, '[SAMPLE] Regular midday meal supports evening wind-down.',
  false, 4, true, true
),
-- Lunch (Non-Vegetarian, Indian Regional)
(
  '81000000-0000-0000-0000-000000000105',
  '80000000-0000-0000-0000-000000000001',
  1, 'lunch', 'non_vegetarian', 'indian_regional', 'Pan-India',
  '[SAMPLE] Mild Home-Style Chicken Stew & Rice',
  '[SAMPLE] हल्का घरेलू चिकन स्ट्यू और चावल',
  '[SAMPLE] Gently spiced chicken and vegetable stew. Pending qualified dietitian review.',
  '[SAMPLE] हल्के मसालों में पका चिकन और सब्ज़ियों का स्ट्यू। योग्य आहार विशेषज्ञ की समीक्षा लंबित है।',
  array['Skinless chicken', 'Carrots', 'Potatoes', 'Ginger', 'Garlic', 'Rice'],
  array['बिना त्वचा वाला चिकन', 'गाजर', 'आलू', 'अदरक', 'लहसुन', 'चावल'],
  array['Simmer chicken with ginger, garlic, and diced vegetables.', 'Cook gently until tender and lightly seasoned.', 'Serve with steamed rice.'],
  array['अदरक, लहसुन और सब्ज़ियों के साथ चिकन धीमी आंच पर पकाएँ।', 'नरम होने पर हल्का नमक मिलाकर चावल के साथ परोसें।'],
  array[]::text[],
  'Replace chicken with paneer or chickpeas for a vegetarian bowl.',
  'शाकाहारी विकल्प के लिए चिकन के स्थान पर पनीर या छोले उपयोग करें।',
  'moderate', 40, '[SAMPLE] Moderate, lightly spiced midday meal.',
  false, 5, true, true
),
-- Evening Snack (Vegan, Indian Regional)
(
  '81000000-0000-0000-0000-000000000106',
  '80000000-0000-0000-0000-000000000001',
  1, 'evening_snack', 'vegan', 'indian_regional', 'North & East India',
  '[SAMPLE] Roasted Makhana (Fox Nuts) & Herbal Tea',
  '[SAMPLE] भुने मखाने और हर्बल चाय',
  '[SAMPLE] Light caffeine-free evening snack. Pending qualified dietitian review.',
  '[SAMPLE] कैफीन-मुक्त हल्का शाम का नाश्ता। योग्य आहार विशेषज्ञ की समीक्षा लंबित है।',
  array['Fox nuts (makhana)', 'Cold-pressed oil', 'Pinch of salt', 'Caffeine-free herbal tea'],
  array['मखाने', 'थोड़ा तेल', 'चुटकी नमक', 'कैफीन-मुक्त हर्बल चाय'],
  array['Dry roast makhana on low heat until crisp.', 'Season lightly and pair with warm caffeine-free tea.'],
  array['मखानों को धीमी आंच पर कुरकुरा होने तक भूनें।', 'हल्का नमक डालकर कैफीन-मुक्त चाय के साथ लें।'],
  array[]::text[],
  'Swap makhana for roasted chana or fresh seasonal fruit.',
  'मखाने की जगह भुने चने या ताज़ा मौसमी फल ले सकते हैं।',
  'budget', 10, '[SAMPLE] Avoids late-day caffeine before sleep.',
  false, 6, true, true
),
-- Dinner (Vegetarian, Indian Regional)
(
  '81000000-0000-0000-0000-000000000107',
  '80000000-0000-0000-0000-000000000001',
  1, 'dinner', 'vegetarian', 'indian_regional', 'Pan-India',
  '[SAMPLE] Warm Moong Dal Khichdi with Bottle Gourd',
  '[SAMPLE] लौकी वाली गरम मूंग दाल खिचड़ी',
  '[SAMPLE] Simple warm one-pot evening meal. Pending qualified dietitian review.',
  '[SAMPLE] सरल और हल्का रात का एक-बर्तन भोजन। योग्य आहार विशेषज्ञ की समीक्षा लंबित है।',
  array['Rice', 'Yellow moong dal', 'Bottle gourd (lauki)', 'Cumin', 'Turmeric', 'Ghee (optional)'],
  array['चावल', 'पीली मूंग दाल', 'लौकी', 'जीरा', 'हल्दी', 'घी (वैकल्पिक)'],
  array['Rinse rice and dal together.', 'Cook with diced bottle gourd, turmeric, and water until soft.', 'Finish with mild cumin seasoning.'],
  array['चावल और दाल को साथ धोकर रखें।', 'लौकी, हल्दी और पानी के साथ नरम होने तक पकाएँ।', 'हल्के जीरा तड़के के साथ गरम परोसें।'],
  array['dairy'],
  'Omit ghee for a fully dairy-free/vegan khichdi.',
  'डेयरी-फ्री या वीगन विकल्प के लिए घी न डालें।',
  'budget', 25, '[SAMPLE] Easy-to-digest evening meal eaten 2–3 hours before bed.',
  false, 7, true, true
),
-- Dinner (Vegan, International)
(
  '81000000-0000-0000-0000-000000000108',
  '80000000-0000-0000-0000-000000000001',
  1, 'dinner', 'vegan', 'international', 'Mediterranean',
  '[SAMPLE] Warm Lentil & Carrot Soup',
  '[SAMPLE] गरम मसूर और गाजर का सूप',
  '[SAMPLE] Gentle plant-based evening soup. Pending qualified dietitian review.',
  '[SAMPLE] हल्का प्लांट-आधारित रात का सूप। योग्य आहार विशेषज्ञ की समीक्षा लंबित है।',
  array['Red lentils', 'Carrots', 'Celery', 'Olive oil', 'Vegetable broth'],
  array['लाल मसूर', 'गाजर', 'सेलेरी', 'ऑलिव ऑयल', 'वेजिटेबल ब्रॉथ'],
  array['Soften diced carrots and celery in olive oil.', 'Simmer with red lentils and broth for 20 minutes.', 'Blend lightly or serve chunky while warm.'],
  array['ऑलिव ऑयल में गाजर और सेलेरी को हल्का पकाएँ।', 'मसूर और ब्रॉथ के साथ 20 मिनट उबालें।', 'हल्का ब्लेंड करके गरम परोसें।'],
  array[]::text[],
  'Use yellow split peas if red lentils are unavailable.',
  'लाल मसूर न हो तो पीली दाल उपयोग करें।',
  'moderate', 30, '[SAMPLE] Warm, gentle evening bowl without heavy spice.',
  false, 8, true, true
)
on conflict (id) do update set
  day_number = excluded.day_number,
  meal_slot = excluded.meal_slot,
  diet_type = excluded.diet_type,
  cuisine_type = excluded.cuisine_type,
  region_label = excluded.region_label,
  title = excluded.title,
  title_hi = excluded.title_hi,
  description = excluded.description,
  description_hi = excluded.description_hi,
  ingredients = excluded.ingredients,
  ingredients_hi = excluded.ingredients_hi,
  preparation_steps = excluded.preparation_steps,
  preparation_steps_hi = excluded.preparation_steps_hi,
  allergens = excluded.allergens,
  substitutions = excluded.substitutions,
  substitutions_hi = excluded.substitutions_hi,
  budget_tier = excluded.budget_tier,
  prep_time_minutes = excluded.prep_time_minutes,
  dietitian_reviewed = excluded.dietitian_reviewed;
