-- SOMNIVA Phase 7: Safe [SAMPLE] updates for technique detail fields.
-- Zero invented references or medical-effectiveness claims.

update public.techniques
set original_name = case
      when slug = 'sample-nadi-shodhana' then 'Nāḍī Śodhana (verify orthography before publish)'
      else null
    end,
    cultural_origin = '[SAMPLE] Editorial placeholder — specify verified cultural origin before production publishing.',
    evidence_grade = case
      when slug = 'sample-nadi-shodhana' then 'B'
      else 'B'
    end
where is_sample = true;

update public.technique_translations
set historical_background = case
      when locale = 'hi' then '[SAMPLE] संपादकीय प्लेसहोल्डर — सत्यापित ऐतिहासिक पृष्ठभूमि जोड़ें।'
      else '[SAMPLE] Editorial placeholder — add verified historical background with sources.'
    end,
    traditional_purpose = case
      when locale = 'hi' then '[SAMPLE] पारंपरिक उद्देश्य के बारे में सत्यापित विवरण जोड़ें।'
      else '[SAMPLE] Editorial placeholder — document verified traditional purpose.'
    end,
    modern_interpretation = case
      when locale = 'hi' then '[SAMPLE] गैर-चिकित्सीय आधुनिक कल्याण दृष्टिकोण प्लेसहोल्डर।'
      else '[SAMPLE] Non-medical modern sleep-wellness interpretation placeholder.'
    end,
    contraindications = case
      when locale = 'hi' then '[SAMPLE] यदि चक्कर, श्वास कष्ट या असुविधा हो तो अभ्यास न करें।'
      else '[SAMPLE] Pause or skip if experiencing dizziness, breathing discomfort, or acute illness.'
    end,
    beginner_modifications = case
      when locale = 'hi' then '[SAMPLE] छोटी अवधि (2–3 मिनट) और सामान्य सहज श्वास से शुरू करें।'
      else '[SAMPLE] Start with 2–3 minutes at a relaxed, unforced pace.'
    end,
    steps = case
      when locale = 'hi' then array[
        '[SAMPLE] शांत और आरामदायक मुद्रा में बैठें।',
        '[SAMPLE] स्वाभाविक गति से श्वास पर ध्यान दें।',
        '[SAMPLE] समय पूरा होने पर धीरे से सामान्य श्वास में लौटें।'
      ]
      else array[
        '[SAMPLE] Sit or rest in a comfortable, relaxed position.',
        '[SAMPLE] Observe a calm, unforced breathing pace.',
        '[SAMPLE] Return gradually to natural breathing when finished.'
      ]
    end
where is_sample = true;
