import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/config/supabase_config.dart';
import '../../../core/supabase/supabase_tables.dart';
import '../../auth/data/auth_repository.dart';
import '../../auth/presentation/auth_controller.dart';
import 'nutrition_models.dart';

/// Contract for NIDRAQUELL's reviewed 90-day nutrition and meal planning backend.
abstract class NutritionRepository {
  Future<NutritionSnapshot> fetchNutrition();

  Future<void> savePreferences(NutritionPreferences prefs);

  Future<void> setMealCompleted({
    required int dayNumber,
    required MealOptionRecord meal,
    required bool completed,
  });
}

/// Production [NutritionRepository] backed by Supabase with strict RLS.
/// Fetches only published database content (never Gemini-invented medical advice).
class SupabaseNutritionRepository implements NutritionRepository {
  SupabaseNutritionRepository({this.client});

  final SupabaseClient? client;

  SupabaseClient _requireClient() {
    final active = client;
    if (active == null || !SupabaseConfig.isConfigured) {
      throw const SupabaseNotConfiguredException();
    }
    return active;
  }

  String _requireUserId(SupabaseClient active) {
    final userId = active.auth.currentUser?.id;
    if (userId == null) {
      throw const AuthException(
        'Sign in to save diet preferences and meal tracking.',
      );
    }
    return userId;
  }

  @override
  Future<NutritionSnapshot> fetchNutrition() async {
    final active = client;
    if (active == null || !SupabaseConfig.isConfigured) {
      return const NutritionSnapshot(isConfigured: false);
    }

    final user = active.auth.currentUser;
    final mealRows = await active
        .from(SupabaseTables.mealOptions)
        .select(
          'id, diet_plan_id, day_number, meal_slot, diet_type, cuisine_type, '
          'region_label, title, title_hi, description, description_hi, '
          'ingredients, ingredients_hi, preparation_steps, preparation_steps_hi, '
          'allergens, substitutions, substitutions_hi, budget_tier, '
          'prep_time_minutes, sleep_benefit_note, dietitian_reviewed, '
          'reviewed_by, is_sample',
        )
        .eq('is_published', true)
        .order('day_number', ascending: true, nullsFirst: false)
        .order('sort_order', ascending: true);

    final meals = mealRows
        .map(MealOptionRecord.fromMap)
        .toList(growable: false);

    var prefs = const NutritionPreferences();
    final completedKeys = <String>{};

    if (user != null) {
      final results = await Future.wait<List<Map<String, dynamic>>>([
        active
            .from(SupabaseTables.userPreferences)
            .select(
              'dietary_preference, cuisine_preferences, allergies, '
              'intolerances, avoid_foods, budget_preference, '
              'max_cooking_minutes, meal_reminders_enabled, meal_reminder_times',
            )
            .eq('user_id', user.id)
            .limit(1),
        active
            .from(SupabaseTables.mealCompletions)
            .select('day_number, meal_option_id, completed')
            .eq('user_id', user.id)
            .eq('completed', true),
      ]);

      if (results[0].isNotEmpty) {
        prefs = NutritionPreferences.fromMap(results[0].first);
      }

      for (final row in results[1]) {
        final day = row['day_number'] as int?;
        final mealId = row['meal_option_id'] as String?;
        if (day != null && mealId != null) {
          completedKeys.add(NutritionSnapshot.completionKey(day, mealId));
        }
      }
    }

    return NutritionSnapshot(
      isConfigured: true,
      isAuthenticated: user != null,
      meals: meals,
      preferences: prefs,
      completedMealKeys: completedKeys,
    );
  }

  @override
  Future<void> savePreferences(NutritionPreferences prefs) async {
    final active = _requireClient();
    final userId = _requireUserId(active);

    await active.from(SupabaseTables.userPreferences).upsert({
      'user_id': userId,
      'dietary_preference': prefs.dietType == DietType.all
          ? null
          : prefs.dietType.dbValue,
      'cuisine_preferences': prefs.cuisinePreferences
          .map((e) => e.dbValue)
          .toList(),
      'allergies': prefs.allergies.toList(),
      'intolerances': prefs.intolerances.toList(),
      'avoid_foods': prefs.avoidFoods.toList(),
      'budget_preference': prefs.budgetPreference.dbValue,
      'max_cooking_minutes': prefs.maxCookingMinutes,
      'meal_reminders_enabled': prefs.mealRemindersEnabled,
      'meal_reminder_times': prefs.mealReminderTimes,
    }, onConflict: 'user_id');
  }

  @override
  Future<void> setMealCompleted({
    required int dayNumber,
    required MealOptionRecord meal,
    required bool completed,
  }) async {
    final active = _requireClient();
    final userId = _requireUserId(active);

    if (completed) {
      await active.from(SupabaseTables.mealCompletions).upsert({
        'user_id': userId,
        'meal_option_id': meal.id,
        'day_number': dayNumber,
        'meal_slot': meal.mealSlot,
        'completed': true,
        'completed_at': DateTime.now().toUtc().toIso8601String(),
      }, onConflict: 'user_id,meal_option_id,day_number');
    } else {
      await active
          .from(SupabaseTables.mealCompletions)
          .delete()
          .eq('user_id', userId)
          .eq('meal_option_id', meal.id)
          .eq('day_number', dayNumber);
    }
  }
}

final nutritionRepositoryProvider = Provider<NutritionRepository>((ref) {
  final client = ref.watch(supabaseClientProvider);
  return SupabaseNutritionRepository(client: client);
});
