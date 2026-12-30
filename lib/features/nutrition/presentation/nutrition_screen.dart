import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/l10n/app_locale_provider.dart';
import '../../../core/l10n/app_strings.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../shared/widgets/nidraquell_card.dart';
import '../../../shared/widgets/nidraquell_empty_state.dart';
import '../../../shared/widgets/nidraquell_error_view.dart';
import '../../../shared/widgets/nidraquell_loading_indicator.dart';
import '../data/nutrition_models.dart';
import 'nutrition_controller.dart';
import 'nutrition_preferences_sheet.dart';

/// Phase 10: Complete 90-Day Nutrition & Meal Planning System.
///
/// Displays reviewed (or clearly labelled sample) database meal guidance
/// across Breakfast, Lunch, Evening Snack, and Dinner with bilingual EN/HI
/// content, allergen warnings, substitutions, preferences, reminders, and
/// meal completion tracking.
class NutritionScreen extends ConsumerStatefulWidget {
  const NutritionScreen({super.key});

  @override
  ConsumerState<NutritionScreen> createState() => _NutritionScreenState();
}

class _NutritionScreenState extends ConsumerState<NutritionScreen> {
  int _selectedDay = 1;
  bool _applyFilters = true;

  Future<void> _openFullCalendar(
    BuildContext context,
    NutritionSnapshot snapshot,
    AppStrings strings,
  ) async {
    final picked = await showDialog<int>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(strings.mealCalendarHeading),
        content: SizedBox(
          width: 340,
          height: 360,
          child: GridView.builder(
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 6,
              mainAxisSpacing: 6,
              crossAxisSpacing: 6,
            ),
            itemCount: 90,
            itemBuilder: (_, idx) {
              final day = idx + 1;
              final isSelected = day == _selectedDay;
              final completedCount = snapshot.completedCountForDay(day);
              final scheme = Theme.of(ctx).colorScheme;
              return InkWell(
                onTap: () => Navigator.of(ctx).pop(day),
                borderRadius: BorderRadius.circular(8),
                child: Container(
                  decoration: BoxDecoration(
                    color: isSelected
                        ? scheme.primary
                        : completedCount > 0
                        ? scheme.secondaryContainer
                        : scheme.surfaceContainerHighest,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    '$day',
                    style: TextStyle(
                      fontWeight: isSelected
                          ? FontWeight.w700
                          : FontWeight.w500,
                      color: isSelected
                          ? scheme.onPrimary
                          : completedCount > 0
                          ? scheme.onSecondaryContainer
                          : scheme.onSurface,
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
    if (picked != null) {
      setState(() => _selectedDay = picked);
    }
  }

  Future<void> _openMealDetails({
    required BuildContext context,
    required MealOptionRecord meal,
    required List<String> conflicts,
    required bool isCompleted,
    required bool isAuthenticated,
    required AppStrings strings,
  }) {
    final isHindi = strings.isHindi;
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (ctx) {
        final scheme = Theme.of(ctx).colorScheme;
        final textTheme = Theme.of(ctx).textTheme;
        final ingredients = meal.localizedIngredients(isHindi: isHindi);
        final steps = meal.localizedSteps(isHindi: isHindi);
        final subs = meal.localizedSubstitutions(isHindi: isHindi);

        return DraggableScrollableSheet(
          expand: false,
          initialChildSize: 0.78,
          minChildSize: 0.45,
          maxChildSize: 0.94,
          builder: (_, scrollCtrl) => ListView(
            controller: scrollCtrl,
            padding: const EdgeInsets.all(AppSpacing.md),
            children: [
              Text(
                meal.localizedTitle(isHindi: isHindi),
                style: textTheme.headlineSmall,
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                meal.localizedDescription(isHindi: isHindi),
                style: textTheme.bodyMedium?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              Wrap(
                spacing: AppSpacing.xs,
                runSpacing: 4,
                children: [
                  _Tag(label: meal.dietType.label(isHindi: isHindi)),
                  _Tag(label: meal.cuisineType.label(isHindi: isHindi)),
                  if (meal.regionLabel.isNotEmpty)
                    _Tag(label: meal.regionLabel),
                  _Tag(label: meal.budgetTier.label(isHindi: isHindi)),
                  _Tag(label: '${meal.prepTimeMinutes} ${strings.minutesUnit}'),
                  _Tag(
                    label: meal.dietitianReviewed
                        ? strings.dietitianReviewedBadge
                        : strings.dietitianReviewPending,
                    highlight: meal.dietitianReviewed,
                  ),
                ],
              ),

              if (conflicts.isNotEmpty) ...[
                const SizedBox(height: AppSpacing.md),
                Container(
                  padding: const EdgeInsets.all(AppSpacing.sm),
                  decoration: BoxDecoration(
                    color: scheme.errorContainer,
                    borderRadius: AppRadius.button,
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.warning_amber_rounded,
                        color: scheme.onErrorContainer,
                      ),
                      const SizedBox(width: AppSpacing.xs),
                      Expanded(
                        child: Text(
                          '${strings.conflictWarningPrefix} ${conflicts.join(', ')}',
                          style: textTheme.bodySmall?.copyWith(
                            color: scheme.onErrorContainer,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],

              const SizedBox(height: AppSpacing.md),
              Text(strings.ingredientsHeading, style: textTheme.titleMedium),
              const SizedBox(height: AppSpacing.xs),
              ...ingredients.map(
                (item) => Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('•  '),
                      Expanded(child: Text(item)),
                    ],
                  ),
                ),
              ),

              if (steps.isNotEmpty) ...[
                const SizedBox(height: AppSpacing.md),
                Text(
                  strings.preparationStepsHeading,
                  style: textTheme.titleMedium,
                ),
                const SizedBox(height: AppSpacing.xs),
                ...steps.asMap().entries.map(
                  (entry) => Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${entry.key + 1}.  ',
                          style: textTheme.bodyMedium?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        Expanded(child: Text(entry.value)),
                      ],
                    ),
                  ),
                ),
              ],

              if (meal.allergens.isNotEmpty) ...[
                const SizedBox(height: AppSpacing.md),
                Text(
                  strings.allergenWarningsHeading,
                  style: textTheme.titleMedium,
                ),
                const SizedBox(height: AppSpacing.xs),
                Wrap(
                  spacing: AppSpacing.xs,
                  children: meal.allergens
                      .map((a) => _Tag(label: a, isWarning: true))
                      .toList(),
                ),
              ],

              if (subs.isNotEmpty) ...[
                const SizedBox(height: AppSpacing.md),
                Text(
                  strings.substitutionsHeading,
                  style: textTheme.titleMedium,
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  subs,
                  style: textTheme.bodyMedium?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ],

              const SizedBox(height: AppSpacing.lg),
              FilledButton.icon(
                icon: Icon(
                  isCompleted
                      ? Icons.check_circle_rounded
                      : Icons.radio_button_unchecked_rounded,
                ),
                label: Text(
                  isCompleted
                      ? strings.videoCompletedLabel
                      : strings.markVideoCompleteBtn,
                ),
                onPressed: () async {
                  if (!isAuthenticated) {
                    Navigator.of(ctx).pop();
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text(strings.signInToSaveNutrition)),
                    );
                    return;
                  }
                  await ref
                      .read(nutritionControllerProvider.notifier)
                      .toggleMealCompleted(
                        dayNumber: _selectedDay,
                        meal: meal,
                        completed: !isCompleted,
                      );
                  if (ctx.mounted) Navigator.of(ctx).pop();
                },
              ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(ref.watch(appLocaleProvider));
    final isHindi = strings.isHindi;
    final nutritionAsync = ref.watch(nutritionControllerProvider);
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(
        title: Text(strings.nutritionTitle),
        actions: [
          if (nutritionAsync.hasValue)
            IconButton(
              tooltip: strings.dietPreferencesBtn,
              icon: const Icon(Icons.tune_rounded),
              onPressed: () async {
                final snapshot = nutritionAsync.value!;
                final updated = await showNutritionPreferencesSheet(
                  context: context,
                  initial: snapshot.preferences,
                  strings: strings,
                );
                if (updated != null && context.mounted) {
                  final persisted = await ref
                      .read(nutritionControllerProvider.notifier)
                      .updatePreferences(updated);
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          persisted
                              ? strings.nutritionPrefsSaved
                              : strings.signInToSaveNutrition,
                        ),
                      ),
                    );
                  }
                }
              },
            ),
        ],
      ),
      body: SafeArea(
        child: nutritionAsync.when(
          loading: () => Center(
            child: NidraquellLoadingIndicator(label: strings.dashboardLoading),
          ),
          error: (_, _) => Center(
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: NidraquellErrorView(
                title: strings.nutritionTitle,
                message: strings.dashboardErrorMessage,
                onRetry: () =>
                    ref.read(nutritionControllerProvider.notifier).refresh(),
              ),
            ),
          ),
          data: (snapshot) {
            final prefs = snapshot.preferences;

            return RefreshIndicator(
              onRefresh: () =>
                  ref.read(nutritionControllerProvider.notifier).refresh(),
              child: ListView(
                padding: const EdgeInsets.all(AppSpacing.md),
                children: [
                  // Dietitian review & wellness disclaimer banner
                  Container(
                    padding: const EdgeInsets.all(AppSpacing.sm),
                    decoration: BoxDecoration(
                      color: scheme.surfaceContainerHigh,
                      borderRadius: AppRadius.button,
                      border: Border.all(
                        color: scheme.outlineVariant.withValues(alpha: 0.6),
                      ),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(
                          Icons.verified_user_outlined,
                          color: scheme.primary,
                          size: 20,
                        ),
                        const SizedBox(width: AppSpacing.xs),
                        Expanded(
                          child: Text(
                            strings.nutritionDisclaimer,
                            style: textTheme.bodySmall?.copyWith(
                              color: scheme.onSurface,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),

                  // 90-day calendar header + quick day strip
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          '${strings.mealCalendarHeading} — ${strings.videoDayLabel} $_selectedDay/90',
                          style: textTheme.titleSmall,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      TextButton(
                        onPressed: () =>
                            _openFullCalendar(context, snapshot, strings),
                        child: Text(strings.openFullCalendarBtn),
                      ),
                    ],
                  ),
                  SizedBox(
                    height: 44,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      itemCount: 15,
                      separatorBuilder: (_, _) => const SizedBox(width: 6),
                      itemBuilder: (_, idx) {
                        final day = ((_selectedDay - 1) ~/ 15) * 15 + idx + 1;
                        if (day > 90) return const SizedBox.shrink();
                        final selected = day == _selectedDay;
                        return ChoiceChip(
                          label: Text('$day'),
                          selected: selected,
                          onSelected: (_) => setState(() => _selectedDay = day),
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),

                  // Active preference filter pills
                  Wrap(
                    spacing: AppSpacing.xs,
                    runSpacing: 4,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      ActionChip(
                        avatar: const Icon(Icons.tune_rounded, size: 16),
                        label: Text(strings.dietPreferencesBtn),
                        onPressed: () async {
                          final updated = await showNutritionPreferencesSheet(
                            context: context,
                            initial: prefs,
                            strings: strings,
                          );
                          if (updated != null && context.mounted) {
                            await ref
                                .read(nutritionControllerProvider.notifier)
                                .updatePreferences(updated);
                          }
                        },
                      ),
                      FilterChip(
                        label: Text(prefs.dietType.label(isHindi: isHindi)),
                        selected: _applyFilters,
                        onSelected: (v) => setState(() => _applyFilters = v),
                      ),
                      if (prefs.allergies.isNotEmpty)
                        _Tag(
                          label:
                              '${strings.allergiesHeading}: ${prefs.allergies.join(', ')}',
                          isWarning: true,
                        ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.md),

                  if (snapshot.meals.isEmpty)
                    NidraquellEmptyState(
                      icon: Icons.eco_outlined,
                      title: strings.nutritionTitle,
                      message: strings.noMatchingMeals,
                    )
                  else
                    ...MealSlot.values.map((slot) {
                      final options = snapshot.mealsForDayAndSlot(
                        dayNumber: _selectedDay,
                        slot: slot,
                        applyFilters: _applyFilters,
                      );
                      return Padding(
                        padding: const EdgeInsets.only(bottom: AppSpacing.md),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              slot.label(isHindi: isHindi),
                              style: textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: AppSpacing.xs),
                            if (options.isEmpty)
                              NidraquellCard(
                                child: Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        strings.noMatchingMeals,
                                        style: textTheme.bodySmall?.copyWith(
                                          color: scheme.onSurfaceVariant,
                                        ),
                                      ),
                                    ),
                                    TextButton(
                                      onPressed: () =>
                                          setState(() => _applyFilters = false),
                                      child: Text(strings.showAllMealsBtn),
                                    ),
                                  ],
                                ),
                              )
                            else
                              ...options.map((meal) {
                                final conflicts = meal.conflictsWith(prefs);
                                final completed = snapshot.isMealCompleted(
                                  _selectedDay,
                                  meal.id,
                                );
                                return Padding(
                                  padding: const EdgeInsets.only(
                                    bottom: AppSpacing.xs,
                                  ),
                                  child: NidraquellCard(
                                    onTap: () => _openMealDetails(
                                      context: context,
                                      meal: meal,
                                      conflicts: conflicts,
                                      isCompleted: completed,
                                      isAuthenticated: snapshot.isAuthenticated,
                                      strings: strings,
                                    ),
                                    child: Row(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Checkbox(
                                          value: completed,
                                          onChanged: (val) async {
                                            if (!snapshot.isAuthenticated) {
                                              ScaffoldMessenger.of(
                                                context,
                                              ).showSnackBar(
                                                SnackBar(
                                                  content: Text(
                                                    strings
                                                        .signInToSaveNutrition,
                                                  ),
                                                ),
                                              );
                                              return;
                                            }
                                            await ref
                                                .read(
                                                  nutritionControllerProvider
                                                      .notifier,
                                                )
                                                .toggleMealCompleted(
                                                  dayNumber: _selectedDay,
                                                  meal: meal,
                                                  completed: val ?? false,
                                                );
                                          },
                                        ),
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                meal.localizedTitle(
                                                  isHindi: isHindi,
                                                ),
                                                style: textTheme.titleSmall,
                                              ),
                                              const SizedBox(height: 2),
                                              Text(
                                                meal.localizedDescription(
                                                  isHindi: isHindi,
                                                ),
                                                maxLines: 2,
                                                overflow: TextOverflow.ellipsis,
                                                style: textTheme.bodySmall
                                                    ?.copyWith(
                                                      color: scheme
                                                          .onSurfaceVariant,
                                                    ),
                                              ),
                                              const SizedBox(height: 6),
                                              Wrap(
                                                spacing: 6,
                                                runSpacing: 4,
                                                children: [
                                                  _Tag(
                                                    label: meal.dietType.label(
                                                      isHindi: isHindi,
                                                    ),
                                                  ),
                                                  _Tag(
                                                    label:
                                                        '${meal.prepTimeMinutes} ${strings.minutesUnit}',
                                                  ),
                                                  if (conflicts.isNotEmpty)
                                                    _Tag(
                                                      label:
                                                          '⚠ ${conflicts.join(', ')}',
                                                      isWarning: true,
                                                    ),
                                                  if (meal.isSample)
                                                    const _Tag(label: 'SAMPLE'),
                                                ],
                                              ),
                                            ],
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                );
                              }),
                          ],
                        ),
                      );
                    }),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

class _Tag extends StatelessWidget {
  const _Tag({
    required this.label,
    this.highlight = false,
    this.isWarning = false,
  });

  final String label;
  final bool highlight;
  final bool isWarning;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final bg = isWarning
        ? scheme.errorContainer
        : highlight
        ? scheme.secondaryContainer
        : scheme.surfaceContainerHighest;
    final fg = isWarning
        ? scheme.onErrorContainer
        : highlight
        ? scheme.onSecondaryContainer
        : scheme.onSurfaceVariant;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        label,
        style: Theme.of(context).textTheme.labelSmall?.copyWith(color: fg),
      ),
    );
  }
}
