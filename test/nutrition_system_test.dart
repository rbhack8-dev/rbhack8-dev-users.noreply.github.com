import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:somniva_app/features/nutrition/data/nutrition_models.dart';
import 'package:somniva_app/features/nutrition/data/nutrition_repository.dart';
import 'package:somniva_app/features/nutrition/presentation/nutrition_screen.dart';

class _FakeNutritionRepository implements NutritionRepository {
  _FakeNutritionRepository(this.snapshot);

  NutritionSnapshot snapshot;
  NutritionPreferences? savedPrefs;
  final List<({int day, String mealId, bool completed})> completions = [];

  @override
  Future<NutritionSnapshot> fetchNutrition() async => snapshot;

  @override
  Future<void> savePreferences(NutritionPreferences prefs) async {
    savedPrefs = prefs;
  }

  @override
  Future<void> setMealCompleted({
    required int dayNumber,
    required MealOptionRecord meal,
    required bool completed,
  }) async {
    completions.add((day: dayNumber, mealId: meal.id, completed: completed));
  }
}

NutritionSnapshot _sampleSnapshot({
  NutritionPreferences prefs = const NutritionPreferences(),
}) {
  return NutritionSnapshot(
    isConfigured: true,
    isAuthenticated: true,
    preferences: prefs,
    meals: const [
      MealOptionRecord(
        id: 'm-1',
        dietPlanId: 'p-1',
        dayNumber: 1,
        mealSlot: 'breakfast',
        dietType: DietType.vegetarian,
        cuisineType: CuisineType.indianRegional,
        regionLabel: 'West India',
        title: '[SAMPLE] Vegetable Poha with Peanuts',
        titleHi: '[SAMPLE] मूंगफली वाला सब्ज़ी पोहा',
        description: 'Warm flattened rice breakfast.',
        ingredients: ['Poha', 'Peanuts', 'Peas'],
        preparationSteps: ['Rinse poha.', 'Cook with vegetables.'],
        allergens: ['peanuts'],
        substitutions: 'Swap peanuts for pumpkin seeds.',
        budgetTier: BudgetTier.budget,
        prepTimeMinutes: 15,
        isSample: true,
      ),
      MealOptionRecord(
        id: 'm-2',
        dietPlanId: 'p-1',
        dayNumber: 1,
        mealSlot: 'breakfast',
        dietType: DietType.vegan,
        cuisineType: CuisineType.international,
        title: '[SAMPLE] Warm Rolled Oats',
        description: 'Simple plant-based bowl.',
        ingredients: ['Oats', 'Banana'],
        budgetTier: BudgetTier.budget,
        prepTimeMinutes: 10,
        isSample: true,
      ),
      MealOptionRecord(
        id: 'm-3',
        dietPlanId: 'p-1',
        dayNumber: 1,
        mealSlot: 'lunch',
        dietType: DietType.nonVegetarian,
        cuisineType: CuisineType.indianRegional,
        title: '[SAMPLE] Mild Chicken Stew',
        description: 'Gently spiced stew.',
        budgetTier: BudgetTier.moderate,
        prepTimeMinutes: 40,
        isSample: true,
      ),
      MealOptionRecord(
        id: 'm-4',
        dietPlanId: 'p-1',
        dayNumber: 1,
        mealSlot: 'evening_snack',
        dietType: DietType.vegan,
        cuisineType: CuisineType.indianRegional,
        title: '[SAMPLE] Roasted Makhana',
        description: 'Light caffeine-free snack.',
        budgetTier: BudgetTier.budget,
        prepTimeMinutes: 10,
        isSample: true,
      ),
      MealOptionRecord(
        id: 'm-5',
        dietPlanId: 'p-1',
        dayNumber: 1,
        mealSlot: 'dinner',
        dietType: DietType.vegetarian,
        cuisineType: CuisineType.indianRegional,
        title: '[SAMPLE] Moong Dal Khichdi',
        description: 'Easy-to-digest warm dinner.',
        budgetTier: BudgetTier.budget,
        prepTimeMinutes: 25,
        allergens: ['dairy'],
        isSample: true,
      ),
    ],
  );
}

void main() {
  test('filters meals by diet, cuisine, budget, and cooking time', () {
    final snapshot = _sampleSnapshot(
      prefs: const NutritionPreferences(
        dietType: DietType.vegan,
        cuisinePreferences: {CuisineType.international},
        budgetPreference: BudgetTier.budget,
        maxCookingMinutes: 15,
      ),
    );

    final breakfast = snapshot.mealsForDayAndSlot(
      dayNumber: 1,
      slot: MealSlot.breakfast,
    );
    expect(breakfast.map((m) => m.id), ['m-2']);

    final lunch = snapshot.mealsForDayAndSlot(
      dayNumber: 1,
      slot: MealSlot.lunch,
    );
    expect(lunch, isEmpty);
  });

  test('detects allergy, intolerance, and avoid-food conflicts', () {
    final meal = _sampleSnapshot().meals.first;
    final conflicts = meal.conflictsWith(
      const NutritionPreferences(allergies: {'peanuts'}, avoidFoods: {'poha'}),
    );
    expect(conflicts, containsAll(['peanuts', 'poha']));
  });

  testWidgets(
    'NutritionScreen displays disclaimer, 4 meal slots, and warning',
    (tester) async {
      tester.view.physicalSize = const Size(412, 1200);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final repo = _FakeNutritionRepository(
        _sampleSnapshot(
          prefs: const NutritionPreferences(allergies: {'peanuts'}),
        ),
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [nutritionRepositoryProvider.overrideWithValue(repo)],
          child: const MaterialApp(home: NutritionScreen()),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.textContaining('qualified dietitian review'), findsOneWidget);
      expect(find.text('Breakfast'), findsOneWidget);
      expect(find.text('Lunch'), findsOneWidget);
      expect(find.text('Evening Snack'), findsOneWidget);
      expect(find.text('Dinner'), findsOneWidget);
      expect(find.text('⚠ peanuts'), findsOneWidget);

      // Check off first meal completion
      await tester.tap(find.byType(Checkbox).first);
      await tester.pumpAndSettle();
      expect(repo.completions, hasLength(1));
      expect(repo.completions.first.mealId, 'm-1');
      expect(repo.completions.first.completed, isTrue);
    },
  );

  testWidgets('Meal detail sheet shows ingredients, steps, and substitutions', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(412, 1200);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final repo = _FakeNutritionRepository(_sampleSnapshot());

    await tester.pumpWidget(
      ProviderScope(
        overrides: [nutritionRepositoryProvider.overrideWithValue(repo)],
        child: const MaterialApp(home: NutritionScreen()),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('[SAMPLE] Vegetable Poha with Peanuts'));
    await tester.pumpAndSettle();

    expect(find.text('Ingredients'), findsOneWidget);
    expect(find.text('Preparation Instructions'), findsOneWidget);
    expect(find.text('Allergen Warnings'), findsOneWidget);
    expect(find.text('Meal Substitutions'), findsOneWidget);
    expect(find.text('Swap peanuts for pumpkin seeds.'), findsOneWidget);
  });
}
