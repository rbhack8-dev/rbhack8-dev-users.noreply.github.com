import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/router/app_routes.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../shared/widgets/nidraquell_error_view.dart';
import '../../../shared/widgets/nidraquell_loading_indicator.dart';
import '../../profile/presentation/profile_controller.dart';
import '../data/journey_repository.dart';
import 'widgets/golden_card.dart';

/// 90-Day Journey tab showing Days 1 to 90 in a luxury grid with:
/// - Completed (gold checkmark)
/// - Current / Unlocked (golden border highlight)
/// - Locked (lock icon — either sequential lock or Days 8–90 free-trial lock)
class JourneyScreen extends ConsumerWidget {
  const JourneyScreen({super.key});

  void _showTrialLockDialog(BuildContext context, int dayNumber) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.lock_rounded, color: NidraGold.primary),
            SizedBox(width: 8),
            Expanded(child: Text('Upgrade Required')),
          ],
        ),
        content: Text(
          'Day $dayNumber is part of the full 90-Day NidraQuell Journey. '
          'Your 7-Day Free Trial includes Days 1 through 7. Subscribe to unlock Days 8–90.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Not now'),
          ),
          FilledButton(
            onPressed: () {
              Navigator.of(ctx).pop();
              context.push(AppRoutes.subscriptions);
            },
            child: const Text('View Plans'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final snapshotAsync = ref.watch(journeySnapshotProvider);
    final profile = ref.watch(profileControllerProvider).profile;
    final isAdmin = profile?.isAdmin ?? false;
    final hasPaidPlan = profile?.hasPaidPlan ?? false;
    final isTrialUser = !isAdmin && !hasPaidPlan;
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('90-Day Journey'),
        actions: [
          IconButton(
            tooltip: 'Refresh',
            icon: const Icon(Icons.refresh_rounded),
            onPressed: () => ref.invalidate(journeySnapshotProvider),
          ),
        ],
      ),
      body: SafeArea(
        child: snapshotAsync.when(
          loading: () => const Center(child: NidraquellLoadingIndicator()),
          error: (_, _) => Center(
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: NidraquellErrorView(
                title: '90-Day Journey',
                message: 'Could not load journey days. Please retry.',
                onRetry: () => ref.invalidate(journeySnapshotProvider),
              ),
            ),
          ),
          data: (snapshot) {
            final days = snapshot.days;
            final completedCount = snapshot.completedCount;
            final progress = (completedCount / 90).clamp(0.0, 1.0);

            return RefreshIndicator(
              onRefresh: () async => ref.invalidate(journeySnapshotProvider),
              child: CustomScrollView(
                slivers: [
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(
                        AppSpacing.md,
                        AppSpacing.sm,
                        AppSpacing.md,
                        AppSpacing.md,
                      ),
                      child: GoldenBorderCard(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Expanded(
                                  child: Text(
                                    'Your Progress',
                                    overflow: TextOverflow.ellipsis,
                                    style: textTheme.titleMedium?.copyWith(
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  '$completedCount / 90 Days',
                                  style: textTheme.titleSmall?.copyWith(
                                    color: NidraGold.primary,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            ClipRRect(
                              borderRadius: BorderRadius.circular(8),
                              child: LinearProgressIndicator(
                                value: progress,
                                minHeight: 8,
                                backgroundColor: scheme.outlineVariant
                                    .withValues(alpha: 0.35),
                                valueColor: const AlwaysStoppedAnimation<Color>(
                                  NidraGold.primary,
                                ),
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              isTrialUser
                                  ? 'Days 1–7 are included in your 7-Day Free Trial. Complete each day to unlock the next.'
                                  : 'Complete each day sequentially to unlock your full 90-day transformation.',
                              style: textTheme.bodySmall?.copyWith(
                                color: scheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.md,
                      0,
                      AppSpacing.md,
                      AppSpacing.xl,
                    ),
                    sliver: SliverGrid(
                      gridDelegate:
                          const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 3,
                            crossAxisSpacing: 12,
                            mainAxisSpacing: 12,
                            childAspectRatio: 0.96,
                          ),
                      delegate: SliverChildBuilderDelegate((context, index) {
                        final dayNum = index + 1;
                        final record = index < days.length ? days[index] : null;
                        final isCompleted = snapshot.isCompleted(dayNum);
                        final seqUnlocked = snapshot.isSequentiallyUnlocked(
                          dayNum,
                        );
                        final trialLocked = isTrialUser && dayNum > 7;
                        final isLocked = trialLocked || !seqUnlocked;
                        final isCurrent =
                            !isCompleted &&
                            !isLocked &&
                            dayNum == snapshot.currentDayNumber;

                        return _JourneyDayTile(
                          dayNumber: dayNum,
                          category: record?.traditionCategory ?? 'Wellness',
                          isCompleted: isCompleted,
                          isCurrent: isCurrent,
                          isLocked: isLocked,
                          isTrialLocked: trialLocked,
                          onTap: () {
                            if (trialLocked) {
                              _showTrialLockDialog(context, dayNum);
                              return;
                            }
                            if (!seqUnlocked) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    'Complete Day ${dayNum - 1} to unlock Day $dayNum.',
                                  ),
                                ),
                              );
                              return;
                            }
                            context.push(AppRoutes.journeyDayPath(dayNum));
                          },
                        );
                      }, childCount: 90),
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

class _JourneyDayTile extends StatelessWidget {
  const _JourneyDayTile({
    required this.dayNumber,
    required this.category,
    required this.isCompleted,
    required this.isCurrent,
    required this.isLocked,
    required this.isTrialLocked,
    required this.onTap,
  });

  final int dayNumber;
  final String category;
  final bool isCompleted;
  final bool isCurrent;
  final bool isLocked;
  final bool isTrialLocked;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    if (isCurrent || isCompleted) {
      return GoldenBorderCard(
        padding: const EdgeInsets.all(10),
        borderRadius: 16,
        strokeWidth: isCurrent ? 2.0 : 1.3,
        onTap: onTap,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              isCompleted
                  ? Icons.check_circle_rounded
                  : Icons.play_circle_fill_rounded,
              color: NidraGold.primary,
              size: 24,
            ),
            const SizedBox(height: 6),
            Text(
              'Day $dayNumber',
              style: textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              isCompleted ? 'Completed' : category,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: textTheme.labelSmall?.copyWith(
                color: isCompleted
                    ? NidraGold.primary
                    : scheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      );
    }

    return Material(
      color: scheme.surfaceContainerHigh.withValues(alpha: isLocked ? 0.55 : 1),
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: scheme.outlineVariant.withValues(alpha: 0.45),
            ),
          ),
          padding: const EdgeInsets.all(10),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                isTrialLocked
                    ? Icons.workspace_premium_outlined
                    : isLocked
                    ? Icons.lock_outline_rounded
                    : Icons.radio_button_unchecked_rounded,
                color: isLocked
                    ? scheme.onSurfaceVariant.withValues(alpha: 0.7)
                    : NidraGold.primary,
                size: 22,
              ),
              const SizedBox(height: 6),
              Text(
                'Day $dayNumber',
                style: textTheme.titleSmall?.copyWith(
                  color: isLocked ? scheme.onSurfaceVariant : scheme.onSurface,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                isTrialLocked ? 'Pro' : (isLocked ? 'Locked' : category),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: textTheme.labelSmall?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
