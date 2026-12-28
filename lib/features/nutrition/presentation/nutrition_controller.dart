import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/nutrition_models.dart';
import '../data/nutrition_repository.dart';

final nutritionControllerProvider =
    AsyncNotifierProvider<NutritionController, NutritionSnapshot>(
      NutritionController.new,
    );

class NutritionController extends AsyncNotifier<NutritionSnapshot> {
  @override
  Future<NutritionSnapshot> build() async {
    return ref.watch(nutritionRepositoryProvider).fetchNutrition();
  }

  Future<void> refresh() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(
      () => ref.read(nutritionRepositoryProvider).fetchNutrition(),
    );
  }

  /// Updates preferences locally immediately for responsive filtering,
  /// and persists to Supabase when signed in.
  Future<bool> updatePreferences(NutritionPreferences next) async {
    final snapshot = state.value;
    if (snapshot == null) return false;

    state = AsyncData(
      NutritionSnapshot(
        isConfigured: snapshot.isConfigured,
        isAuthenticated: snapshot.isAuthenticated,
        meals: snapshot.meals,
        preferences: next,
        completedMealKeys: snapshot.completedMealKeys,
      ),
    );

    if (!snapshot.isAuthenticated) {
      return false;
    }

    await ref.read(nutritionRepositoryProvider).savePreferences(next);
    return true;
  }

  /// Toggles meal completion for a given Day 1–90 and meal option.
  Future<bool> toggleMealCompleted({
    required int dayNumber,
    required MealOptionRecord meal,
    required bool completed,
  }) async {
    final snapshot = state.value;
    if (snapshot == null || !snapshot.isAuthenticated) {
      return false;
    }

    final key = NutritionSnapshot.completionKey(dayNumber, meal.id);
    final updated = Set<String>.from(snapshot.completedMealKeys);
    if (completed) {
      updated.add(key);
    } else {
      updated.remove(key);
    }

    state = AsyncData(
      NutritionSnapshot(
        isConfigured: snapshot.isConfigured,
        isAuthenticated: snapshot.isAuthenticated,
        meals: snapshot.meals,
        preferences: snapshot.preferences,
        completedMealKeys: updated,
      ),
    );

    try {
      await ref
          .read(nutritionRepositoryProvider)
          .setMealCompleted(
            dayNumber: dayNumber,
            meal: meal,
            completed: completed,
          );
      return true;
    } catch (_) {
      state = AsyncData(snapshot);
      return false;
    }
  }
}
