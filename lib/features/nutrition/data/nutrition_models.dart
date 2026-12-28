import 'package:flutter/foundation.dart';

/// Daily meal slots required across the 90-day nutrition plan.
enum MealSlot {
  breakfast('breakfast', 'Breakfast', 'नाश्ता', 480),
  lunch('lunch', 'Lunch', 'दोपहर का भोजन', 780),
  eveningSnack('evening_snack', 'Evening Snack', 'शाम का नाश्ता', 1020),
  dinner('dinner', 'Dinner', 'रात का भोजन', 1200);

  const MealSlot(this.dbValue, this.labelEn, this.labelHi, this.defaultMinutes);

  final String dbValue;
  final String labelEn;
  final String labelHi;
  final int defaultMinutes;

  String label({required bool isHindi}) => isHindi ? labelHi : labelEn;

  static MealSlot? fromDb(String? raw) {
    for (final s in MealSlot.values) {
      if (s.dbValue == raw) return s;
    }
    return null;
  }
}

/// Supported dietary patterns.
enum DietType {
  all('all', 'All Diets', 'सभी आहार'),
  vegetarian('vegetarian', 'Vegetarian', 'शाकाहारी'),
  vegan('vegan', 'Vegan', 'वीगन'),
  eggBased('egg_based', 'Egg-Based', 'अंडा-आधारित'),
  nonVegetarian('non_vegetarian', 'Non-Vegetarian', 'मांसाहारी');

  const DietType(this.dbValue, this.labelEn, this.labelHi);
  final String dbValue;
  final String labelEn;
  final String labelHi;

  String label({required bool isHindi}) => isHindi ? labelHi : labelEn;

  static DietType fromDb(String? raw) {
    for (final t in DietType.values) {
      if (t.dbValue == raw) return t;
    }
    return DietType.all;
  }
}

/// Supported cuisine preferences.
enum CuisineType {
  indianRegional('indian_regional', 'Indian Regional', 'भारतीय क्षेत्रीय'),
  international('international', 'International', 'अंतर्राष्ट्रीय');

  const CuisineType(this.dbValue, this.labelEn, this.labelHi);
  final String dbValue;
  final String labelEn;
  final String labelHi;

  String label({required bool isHindi}) => isHindi ? labelHi : labelEn;

  static CuisineType fromDb(String? raw) {
    for (final c in CuisineType.values) {
      if (c.dbValue == raw) return c;
    }
    return CuisineType.indianRegional;
  }
}

/// Budget preference tiers.
enum BudgetTier {
  budget('budget', 'Budget', 'किफ़ायती'),
  moderate('moderate', 'Moderate', 'मध्यम'),
  flexible('flexible', 'Flexible', 'लचीला');

  const BudgetTier(this.dbValue, this.labelEn, this.labelHi);
  final String dbValue;
  final String labelEn;
  final String labelHi;

  int get rank => switch (this) {
    BudgetTier.budget => 1,
    BudgetTier.moderate => 2,
    BudgetTier.flexible => 3,
  };

  String label({required bool isHindi}) => isHindi ? labelHi : labelEn;

  static BudgetTier fromDb(String? raw) {
    for (final b in BudgetTier.values) {
      if (b.dbValue == raw) return b;
    }
    return BudgetTier.moderate;
  }
}

/// User nutrition preferences persisted to `public.user_preferences`.
@immutable
class NutritionPreferences {
  const NutritionPreferences({
    this.dietType = DietType.all,
    this.cuisinePreferences = const {},
    this.allergies = const {},
    this.intolerances = const {},
    this.avoidFoods = const {},
    this.budgetPreference = BudgetTier.flexible,
    this.maxCookingMinutes = 60,
    this.mealRemindersEnabled = false,
    this.mealReminderTimes = const {
      'breakfast': 480,
      'lunch': 780,
      'evening_snack': 1020,
      'dinner': 1200,
    },
  });

  final DietType dietType;
  final Set<CuisineType> cuisinePreferences;
  final Set<String> allergies;
  final Set<String> intolerances;
  final Set<String> avoidFoods;
  final BudgetTier budgetPreference;
  final int maxCookingMinutes;
  final bool mealRemindersEnabled;
  final Map<String, int> mealReminderTimes;

  NutritionPreferences copyWith({
    DietType? dietType,
    Set<CuisineType>? cuisinePreferences,
    Set<String>? allergies,
    Set<String>? intolerances,
    Set<String>? avoidFoods,
    BudgetTier? budgetPreference,
    int? maxCookingMinutes,
    bool? mealRemindersEnabled,
    Map<String, int>? mealReminderTimes,
  }) {
    return NutritionPreferences(
      dietType: dietType ?? this.dietType,
      cuisinePreferences: cuisinePreferences ?? this.cuisinePreferences,
      allergies: allergies ?? this.allergies,
      intolerances: intolerances ?? this.intolerances,
      avoidFoods: avoidFoods ?? this.avoidFoods,
      budgetPreference: budgetPreference ?? this.budgetPreference,
      maxCookingMinutes: maxCookingMinutes ?? this.maxCookingMinutes,
      mealRemindersEnabled: mealRemindersEnabled ?? this.mealRemindersEnabled,
      mealReminderTimes: mealReminderTimes ?? this.mealReminderTimes,
    );
  }

  static Set<String> _stringSet(dynamic raw) {
    if (raw is List) {
      return raw
          .map((e) => e.toString().trim().toLowerCase())
          .where((e) => e.isNotEmpty)
          .toSet();
    }
    return const {};
  }

  factory NutritionPreferences.fromMap(Map<String, dynamic> map) {
    final cuisines = _stringSet(map['cuisine_preferences'])
        .map(CuisineType.fromDb)
        .toSet();

    final rawTimes = map['meal_reminder_times'];
    final times = <String, int>{
      'breakfast': 480,
      'lunch': 780,
      'evening_snack': 1020,
      'dinner': 1200,
    };
    if (rawTimes is Map) {
      for (final entry in rawTimes.entries) {
        final v = entry.value;
        if (v is int) times[entry.key.toString()] = v;
      }
    }

    return NutritionPreferences(
      dietType: DietType.fromDb(map['dietary_preference'] as String?),
      cuisinePreferences: cuisines,
      allergies: _stringSet(map['allergies']),
      intolerances: _stringSet(map['intolerances']),
      avoidFoods: _stringSet(map['avoid_foods']),
      budgetPreference: BudgetTier.fromDb(map['budget_preference'] as String?),
      maxCookingMinutes: map['max_cooking_minutes'] as int? ?? 60,
      mealRemindersEnabled: map['meal_reminders_enabled'] as bool? ?? false,
      mealReminderTimes: times,
    );
  }
}

/// Reviewed (or clearly labelled sample) meal record from `public.meal_options`.
@immutable
class MealOptionRecord {
  const MealOptionRecord({
    required this.id,
    required this.dietPlanId,
    this.dayNumber,
    required this.mealSlot,
    this.dietType = DietType.vegetarian,
    this.cuisineType = CuisineType.indianRegional,
    this.regionLabel = '',
    required this.title,
    this.titleHi = '',
    this.description = '',
    this.descriptionHi = '',
    this.ingredients = const [],
    this.ingredientsHi = const [],
    this.preparationSteps = const [],
    this.preparationStepsHi = const [],
    this.allergens = const [],
    this.substitutions = '',
    this.substitutionsHi = '',
    this.budgetTier = BudgetTier.moderate,
    this.prepTimeMinutes = 20,
    this.sleepBenefitNote = '',
    this.dietitianReviewed = false,
    this.reviewedBy,
    this.isSample = false,
  });

  final String id;
  final String dietPlanId;
  final int? dayNumber;
  final String mealSlot;
  final DietType dietType;
  final CuisineType cuisineType;
  final String regionLabel;
  final String title;
  final String titleHi;
  final String description;
  final String descriptionHi;
  final List<String> ingredients;
  final List<String> ingredientsHi;
  final List<String> preparationSteps;
  final List<String> preparationStepsHi;
  final List<String> allergens;
  final String substitutions;
  final String substitutionsHi;
  final BudgetTier budgetTier;
  final int prepTimeMinutes;
  final String sleepBenefitNote;
  final bool dietitianReviewed;
  final String? reviewedBy;
  final bool isSample;

  String localizedTitle({required bool isHindi}) =>
      isHindi && titleHi.trim().isNotEmpty ? titleHi : title;

  String localizedDescription({required bool isHindi}) =>
      isHindi && descriptionHi.trim().isNotEmpty ? descriptionHi : description;

  List<String> localizedIngredients({required bool isHindi}) =>
      isHindi && ingredientsHi.isNotEmpty ? ingredientsHi : ingredients;

  List<String> localizedSteps({required bool isHindi}) =>
      isHindi && preparationStepsHi.isNotEmpty
      ? preparationStepsHi
      : preparationSteps;

  String localizedSubstitutions({required bool isHindi}) =>
      isHindi && substitutionsHi.trim().isNotEmpty
      ? substitutionsHi
      : substitutions;

  /// Returns allergen/intolerance/avoid-food conflicts matching user prefs.
  List<String> conflictsWith(NutritionPreferences prefs) {
    final conflicts = <String>{};
    final lowerAllergens = allergens.map((e) => e.toLowerCase()).toSet();
    final lowerIngredients = ingredients.map((e) => e.toLowerCase()).toList();
    final lowerTitle = title.toLowerCase();

    for (final item in prefs.allergies) {
      if (lowerAllergens.contains(item) ||
          lowerIngredients.any((ing) => ing.contains(item)) ||
          lowerTitle.contains(item)) {
        conflicts.add(item);
      }
    }
    for (final item in prefs.intolerances) {
      if (lowerAllergens.contains(item) ||
          lowerIngredients.any((ing) => ing.contains(item)) ||
          lowerTitle.contains(item)) {
        conflicts.add(item);
      }
    }
    for (final item in prefs.avoidFoods) {
      if (lowerIngredients.any((ing) => ing.contains(item)) ||
          lowerTitle.contains(item)) {
        conflicts.add(item);
      }
    }
    return conflicts.toList()..sort();
  }

  /// Checks whether this meal satisfies diet, cuisine, budget, and time filters.
  bool matchesPreferences(NutritionPreferences prefs) {
    if (prefs.dietType != DietType.all && dietType != prefs.dietType) {
      return false;
    }
    if (prefs.cuisinePreferences.isNotEmpty &&
        !prefs.cuisinePreferences.contains(cuisineType)) {
      return false;
    }
    if (budgetTier.rank > prefs.budgetPreference.rank) {
      return false;
    }
    if (prepTimeMinutes > prefs.maxCookingMinutes) {
      return false;
    }
    return true;
  }

  static List<String> _stringList(dynamic raw) {
    if (raw is List) {
      return raw.map((e) => e.toString()).where((e) => e.isNotEmpty).toList();
    }
    return const [];
  }

  factory MealOptionRecord.fromMap(Map<String, dynamic> map) {
    return MealOptionRecord(
      id: map['id'] as String? ?? '',
      dietPlanId: map['diet_plan_id'] as String? ?? '',
      dayNumber: map['day_number'] as int?,
      mealSlot: map['meal_slot'] as String? ?? 'breakfast',
      dietType: DietType.fromDb(map['diet_type'] as String?),
      cuisineType: CuisineType.fromDb(map['cuisine_type'] as String?),
      regionLabel: map['region_label'] as String? ?? '',
      title: map['title'] as String? ?? '',
      titleHi: map['title_hi'] as String? ?? '',
      description: map['description'] as String? ?? '',
      descriptionHi: map['description_hi'] as String? ?? '',
      ingredients: _stringList(map['ingredients']),
      ingredientsHi: _stringList(map['ingredients_hi']),
      preparationSteps: _stringList(map['preparation_steps']),
      preparationStepsHi: _stringList(map['preparation_steps_hi']),
      allergens: _stringList(map['allergens']),
      substitutions: map['substitutions'] as String? ?? '',
      substitutionsHi: map['substitutions_hi'] as String? ?? '',
      budgetTier: BudgetTier.fromDb(map['budget_tier'] as String?),
      prepTimeMinutes: map['prep_time_minutes'] as int? ?? 20,
      sleepBenefitNote: map['sleep_benefit_note'] as String? ?? '',
      dietitianReviewed: map['dietitian_reviewed'] as bool? ?? false,
      reviewedBy: map['reviewed_by'] as String?,
      isSample: map['is_sample'] as bool? ?? false,
    );
  }
}

/// Complete snapshot powering the Phase 10 Nutrition & 90-Day Meal Planner.
@immutable
class NutritionSnapshot {
  const NutritionSnapshot({
    this.isConfigured = true,
    this.isAuthenticated = false,
    this.meals = const [],
    this.preferences = const NutritionPreferences(),
    this.completedMealKeys = const {},
  });

  final bool isConfigured;
  final bool isAuthenticated;
  final List<MealOptionRecord> meals;
  final NutritionPreferences preferences;

  /// Keys formatted as `"$dayNumber::$mealOptionId"`.
  final Set<String> completedMealKeys;

  static String completionKey(int dayNumber, String mealOptionId) =>
      '$dayNumber::$mealOptionId';

  bool isMealCompleted(int dayNumber, String mealOptionId) =>
      completedMealKeys.contains(completionKey(dayNumber, mealOptionId));

  int completedCountForDay(int dayNumber) {
    final prefix = '$dayNumber::';
    return completedMealKeys.where((k) => k.startsWith(prefix)).length;
  }

  /// Returns meals for a given day (falls back to Day 1/unassigned sample templates
  /// when a future day hasn't yet had dietitian-reviewed rows published).
  List<MealOptionRecord> mealsForDayAndSlot({
    required int dayNumber,
    required MealSlot slot,
    bool applyFilters = true,
  }) {
    final exactDay = meals
        .where((m) => m.mealSlot == slot.dbValue && m.dayNumber == dayNumber)
        .toList();
    final source = exactDay.isNotEmpty
        ? exactDay
        : meals.where((m) => m.mealSlot == slot.dbValue).toList();

    if (!applyFilters) return source;
    return source
        .where((m) => m.matchesPreferences(preferences))
        .toList(growable: false);
  }
}
