import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_spacing.dart';
import '../../../shared/widgets/nidraquell_empty_state.dart';
import '../../../shared/widgets/nidraquell_error_view.dart';
import '../../../shared/widgets/nidraquell_loading_indicator.dart';
import '../../profile/presentation/profile_controller.dart';
import '../data/journey_models.dart';
import '../data/journey_repository.dart';
import 'widgets/golden_card.dart';

/// Day-wise Nutrition & Supplement Summary across Days 1–90 based strictly on
/// the days the user has completed in `user_journey_progress`.
class NutritionSummaryScreen extends ConsumerWidget {
  const NutritionSummaryScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final snapshotAsync = ref.watch(journeySnapshotProvider);
    final dietPref = ref.watch(
      profileControllerProvider.select((s) => s.profile?.dietaryPreference),
    );
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Nutrition Summary')),
      body: SafeArea(
        child: snapshotAsync.when(
          loading: () => const Center(child: NidraquellLoadingIndicator()),
          error: (_, _) => Center(
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: NidraquellErrorView(
                title: 'Nutrition Summary',
                message: 'Could not load your nutrition summary.',
                onRetry: () => ref.invalidate(journeySnapshotProvider),
              ),
            ),
          ),
          data: (snapshot) {
            final completedDayNumbers = snapshot.completedDays.keys.toList()
              ..sort((a, b) => b.compareTo(a));

            if (completedDayNumbers.isEmpty) {
              return const Center(
                child: Padding(
                  padding: EdgeInsets.all(AppSpacing.lg),
                  child: NidraquellEmptyState(
                    icon: Icons.restaurant_menu_rounded,
                    title: 'No Completed Days Yet',
                    message: 'Complete Day 1 in your 90-Day Journey to unlock your day-wise Breakfast, Lunch, Dinner & Supplement summary here.',
                  ),
                ),
              );
            }

            return FutureBuilder<List<DailyNutritionPlanItem>>(
              future: ref
                  .read(journeyRepositoryProvider)
                  .fetchNutritionForDays(
                    dayNumbers: completedDayNumbers,
                    dietPreference: dietPref,
                  ),
              builder: (context, mealSnap) {
                if (mealSnap.connectionState == ConnectionState.waiting) {
                  return const Center(child: NidraquellLoadingIndicator());
                }
                final allMeals = mealSnap.data ?? const [];
                final grouped = <int, List<DailyNutritionPlanItem>>{};
                for (final m in allMeals) {
                  grouped.putIfAbsent(m.dayNumber, () => []).add(m);
                }

                return ListView.separated(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.md,
                    AppSpacing.sm,
                    AppSpacing.md,
                    AppSpacing.xl,
                  ),
                  itemCount: completedDayNumbers.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 14),
                  itemBuilder: (_, idx) {
                    final dayNum = completedDayNumbers[idx];
                    final dayMeals = grouped[dayNum] ?? const [];

                    return GoldenBorderCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const Icon(
                                Icons.check_circle_rounded,
                                color: NidraGold.primary,
                                size: 20,
                              ),
                              const SizedBox(width: 8),
                              Text(
                                'Day $dayNum Summary',
                                style: textTheme.titleMedium?.copyWith(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                          const Divider(height: 20),
                          for (final meal in dayMeals) ...[
                            Padding(
                              padding: const EdgeInsets.only(bottom: 10),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    meal.mealLabel,
                                    style: textTheme.labelSmall?.copyWith(
                                      color: NidraGold.primary,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    meal.title,
                                    style: textTheme.titleSmall?.copyWith(
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  if (meal.items.isNotEmpty)
                                    Text(
                                      meal.items.join(' • '),
                                      style: textTheme.bodySmall?.copyWith(
                                        color: scheme.onSurfaceVariant,
                                      ),
                                    ),
                                ],
                              ),
                            ),
                          ],
                        ],
                      ),
                    );
                  },
                );
              },
            );
          },
        ),
      ),
    );
  }
}
