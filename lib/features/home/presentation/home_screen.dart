import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/router/app_routes.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/l10n/app_locale_provider.dart';
import '../../../core/l10n/app_strings.dart';
import '../../../core/responsive/responsive_layout.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../shared/widgets/nidraquell_button.dart';
import '../../../shared/widgets/nidraquell_card.dart';
import '../../../shared/widgets/nidraquell_empty_state.dart';
import '../../../shared/widgets/nidraquell_error_view.dart';
import '../../../shared/widgets/nidraquell_loading_indicator.dart';
import '../../../shared/widgets/nidraquell_section_header.dart';
import '../../auth/presentation/auth_controller.dart';
import '../../onboarding/presentation/onboarding_controller.dart';
import '../../profile/presentation/profile_controller.dart';
import '../data/home_dashboard_data.dart';
import 'home_dashboard_controller.dart';

/// Phase 5 Home Dashboard backed by real Supabase content & user records.
class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  String _greetingPrefix(AppStrings strings) {
    final hour = DateTime.now().hour;
    if (hour < 12) return strings.greetingMorning;
    if (hour < 17) return strings.greetingAfternoon;
    return strings.greetingEvening;
  }

  String _resolvedName(
    HomeDashboardData data,
    String? authDisplayName,
    String onboardingDisplayName,
  ) {
    if (data.displayName.trim().isNotEmpty) return data.displayName.trim();
    if (authDisplayName != null && authDisplayName.trim().isNotEmpty) {
      return authDisplayName.trim();
    }
    if (onboardingDisplayName.trim().isNotEmpty) {
      return onboardingDisplayName.trim();
    }
    return '';
  }

  void _showUpgradePrompt(
    BuildContext context, {
    required String featureName,
    required AppStrings strings,
  }) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Row(
          children: [
            Icon(
              Icons.lock_outline_rounded,
              color: Theme.of(ctx).colorScheme.secondary,
            ),
            const SizedBox(width: AppSpacing.xs),
            const Expanded(child: Text('Paid Feature')),
          ],
        ),
        content: Text(
          '$featureName is included in NidraQuell Standard and Premium plans. '
          'Upgrade to unlock full access.',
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
    final locale = ref.watch(appLocaleProvider);
    final strings = AppStrings.of(locale);
    final authState = ref.watch(authControllerProvider);
    final profileState = ref.watch(profileControllerProvider);
    final onboarding = ref.watch(onboardingControllerProvider);
    final dashboardAsync = ref.watch(homeDashboardProvider);
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    if (authState.isAuthenticated &&
        profileState.profile == null &&
        !profileState.isLoading &&
        profileState.error == null) {
      Future.microtask(
        () => ref.read(profileControllerProvider.notifier).load(),
      );
    }

    final subscriptionTier = (profileState.profile?.subscriptionTier ?? 'free')
        .toLowerCase();
    final isAdmin = profileState.profile?.isAdmin ?? false;
    final isFreePlan = !isAdmin && subscriptionTier == 'free';
    final trialDaysRemaining = profileState.profile?.trialDaysRemaining ?? 7;
    final isTrialExpired = profileState.profile?.isTrialExpired ?? false;

    return Scaffold(
      appBar: AppBar(
        title: Semantics(
          header: true,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              ExcludeSemantics(
                child: Icon(
                  Icons.bedtime_rounded,
                  color: scheme.secondary,
                  size: 22,
                ),
              ),
              const SizedBox(width: AppSpacing.xs),
              Text(
                AppConstants.appName,
                style: textTheme.titleLarge?.copyWith(letterSpacing: 1.6),
              ),
            ],
          ),
        ),
        actions: [
          IconButton(
            tooltip: strings.navProfile,
            icon: const Icon(Icons.person_outline_rounded),
            onPressed: () => context.go(AppRoutes.settings),
          ),
        ],
      ),
      body: SafeArea(
        child: dashboardAsync.when(
          loading: () => Center(
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: NidraquellLoadingIndicator(
                label: strings.dashboardLoading,
              ),
            ),
          ),
          error: (_, _) => Center(
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: NidraquellErrorView(
                title: strings.dashboardErrorTitle,
                message: strings.dashboardErrorMessage,
                onRetry: () =>
                    ref.read(homeDashboardProvider.notifier).refresh(),
              ),
            ),
          ),
          data: (data) {
            final name = _resolvedName(
              data,
              authState.user?.displayName,
              onboarding.displayName,
            );
            final greeting = name.isNotEmpty
                ? '${_greetingPrefix(strings)}, $name'
                : _greetingPrefix(strings);

            return RefreshIndicator(
              onRefresh: () =>
                  ref.read(homeDashboardProvider.notifier).refresh(),
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                child: ResponsiveContentContainer(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // 1. Personalized Greeting
                      _GreetingHeader(
                        greeting: greeting,
                        subtitle: strings.tagline,
                      ),
                      if (authState.isAuthenticated && isFreePlan) ...[
                        const SizedBox(height: AppSpacing.md),
                        _FreeTrialBanner(
                          daysRemaining: trialDaysRemaining,
                          isExpired: isTrialExpired,
                          onUpgrade: () =>
                              context.push(AppRoutes.subscriptions),
                        ),
                      ],
                      const SizedBox(height: AppSpacing.lg),

                      if (!data.isConfigured) ...[
                        NidraquellEmptyState(
                          icon: Icons.cloud_off_outlined,
                          title: strings.dashboardUnconfiguredTitle,
                          message: strings.dashboardUnconfiguredMessage,
                        ),
                        const SizedBox(height: AppSpacing.lg),
                      ] else if (data.isEmpty) ...[
                        NidraquellEmptyState(
                          icon: Icons.inbox_outlined,
                          title: strings.dashboardEmptyTitle,
                          message: strings.dashboardEmptyMessage,
                          actionLabel: strings.navJourney,
                          onAction: () => context.go(AppRoutes.course),
                        ),
                        const SizedBox(height: AppSpacing.lg),
                      ] else ...[
                        // FREE TRIAL INCLUDED SECTION
                        NidraquellSectionHeader(
                          title: isFreePlan
                              ? 'Included in 7-Day Free Trial'
                              : 'Your Daily Wellness Plan',
                          subtitle: isFreePlan
                              ? 'Available during your 7-day trial window.'
                              : null,
                        ),
                        const SizedBox(height: AppSpacing.xs),

                        // 2–5. 90-day Lesson, Course Day, Progress, Continue Button
                        _CourseProgressCard(data: data, strings: strings),
                        const SizedBox(height: AppSpacing.md),

                        // 6. Daily Relaxation Technique (Free/Trial included)
                        _DailyTechniqueCard(
                          item: data.dailyTechnique,
                          strings: strings,
                        ),
                        const SizedBox(height: AppSpacing.lg),

                        // 10. Daily Routine Checklist (Free/Trial included)
                        _DailyRoutineSection(
                          routines: data.dailyRoutines,
                          isAuthenticated: data.isAuthenticated,
                          strings: strings,
                          onToggle: (routineId, value) async {
                            final ok = await ref
                                .read(homeDashboardProvider.notifier)
                                .toggleRoutine(routineId, value);
                            if (!ok && context.mounted) {
                              final message = !data.isAuthenticated
                                  ? strings.signInToSaveRoutine
                                  : strings.routineSaveError;
                              ScaffoldMessenger.of(
                                context,
                              ).showSnackBar(SnackBar(content: Text(message)));
                            }
                          },
                        ),
                        const SizedBox(height: AppSpacing.md),

                        // Sleep Diary Shortcut (Free/Trial included)
                        _ShortcutCard(
                          icon: Icons.edit_calendar_rounded,
                          title: strings.sleepDiaryShortcutTitle,
                          subtitle: strings.sleepDiaryShortcutSubtitle,
                          onTap: () => context.push(AppRoutes.sleepDiary),
                        ),
                        const SizedBox(height: AppSpacing.lg),

                        // PAID PACKAGES SECTION (Clearly separated from Free/Trial)
                        NidraquellSectionHeader(
                          title: isFreePlan
                              ? 'Paid Packages (Standard & Premium)'
                              : 'Premium Library & AI Coach',
                          subtitle: isFreePlan
                              ? 'Upgrade to unlock full guided videos, sleep sounds, nutrition & AI Coach.'
                              : null,
                          trailing: isFreePlan
                              ? TextButton(
                                  onPressed: () =>
                                      context.push(AppRoutes.subscriptions),
                                  child: const Text('Upgrade'),
                                )
                              : null,
                        ),
                        const SizedBox(height: AppSpacing.xs),

                        // 7. Guided Video (Paid Package)
                        _LockedFeatureOverlay(
                          isLocked: isFreePlan,
                          onLockedTap: () => _showUpgradePrompt(
                            context,
                            featureName: strings.todayVideoHeading,
                            strings: strings,
                          ),
                          child: _TodayVideoCard(
                            item: data.todayVideo,
                            strings: strings,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.lg),

                        // 8. Recommended Sleep Sounds (Paid Package)
                        _LockedFeatureOverlay(
                          isLocked: isFreePlan,
                          onLockedTap: () => _showUpgradePrompt(
                            context,
                            featureName: strings.recommendedSoundsHeading,
                            strings: strings,
                          ),
                          child: _RecommendedSoundsSection(
                            sounds: data.recommendedSounds,
                            strings: strings,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.lg),

                        // 9. Daily Nutrition Summary (Paid Package)
                        _LockedFeatureOverlay(
                          isLocked: isFreePlan,
                          onLockedTap: () => _showUpgradePrompt(
                            context,
                            featureName: strings.dailyNutritionHeading,
                            strings: strings,
                          ),
                          child: _NutritionSummaryCard(
                            item: data.nutritionSummary,
                            strings: strings,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.md),

                        // 12. AI Sleep Coach Shortcut (Paid Package)
                        _LockedFeatureOverlay(
                          isLocked: isFreePlan,
                          onLockedTap: () => _showUpgradePrompt(
                            context,
                            featureName: strings.aiCoachShortcutTitle,
                            strings: strings,
                          ),
                          child: _ShortcutCard(
                            icon: Icons.auto_awesome_rounded,
                            title: strings.aiCoachShortcutTitle,
                            subtitle: strings.aiCoachShortcutSubtitle,
                            onTap: () => context.go(AppRoutes.aiCoach),
                          ),
                        ),
                        const SizedBox(height: AppSpacing.lg),
                      ],

                      // 13. Weekly Progress Summary (Always accessible)
                      _WeeklyProgressCard(
                        summary: data.weeklySummary,
                        isAuthenticated: data.isAuthenticated,
                        strings: strings,
                      ),
                      const SizedBox(height: AppSpacing.xl),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _SampleBadge extends StatelessWidget {
  const _SampleBadge({required this.label});
  final String label;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.xs + 2,
        vertical: 2,
      ),
      decoration: BoxDecoration(
        color: scheme.secondaryContainer,
        borderRadius: AppRadius.button,
      ),
      child: Text(
        label,
        style: textTheme.labelSmall?.copyWith(
          color: scheme.onSecondaryContainer,
          fontWeight: FontWeight.w600,
          letterSpacing: 0.8,
        ),
      ),
    );
  }
}

class _GreetingHeader extends StatelessWidget {
  const _GreetingHeader({required this.greeting, required this.subtitle});

  final String greeting;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Semantics(
          header: true,
          child: Text(greeting, style: textTheme.headlineMedium),
        ),
        const SizedBox(height: AppSpacing.xxs),
        Text(
          subtitle,
          style: textTheme.bodyMedium?.copyWith(color: scheme.onSurfaceVariant),
        ),
      ],
    );
  }
}

class _CourseProgressCard extends StatelessWidget {
  const _CourseProgressCard({required this.data, required this.strings});

  final HomeDashboardData data;
  final AppStrings strings;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final lesson = data.todayLesson;

    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        borderRadius: AppRadius.cardLarge,
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [scheme.surfaceContainerHigh, scheme.surfaceContainer],
        ),
        border: Border.all(color: scheme.outline),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: AppSpacing.xs,
            runSpacing: AppSpacing.xs,
            children: [
              Text(
                strings.courseDayLabel(
                  data.currentCourseDay,
                  data.totalCourseDays,
                ),
                style: textTheme.labelMedium?.copyWith(
                  color: scheme.secondary,
                  letterSpacing: 0.9,
                ),
              ),
              if (lesson != null && lesson.isSample)
                _SampleBadge(label: strings.sampleBadge),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            strings.todayLessonHeading,
            style: textTheme.labelSmall?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: AppSpacing.xxs),
          Text(
            lesson != null
                ? lesson.localizedTitle(strings.isHindi)
                : strings.noContentSection,
            style: textTheme.headlineSmall,
          ),
          if (lesson != null &&
              lesson.localizedSummary(strings.isHindi).isNotEmpty) ...[
            const SizedBox(height: AppSpacing.xs),
            Text(
              lesson.localizedSummary(strings.isHindi),
              style: textTheme.bodyMedium,
            ),
          ],
          const SizedBox(height: AppSpacing.md),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(strings.overallProgressLabel, style: textTheme.bodySmall),
              Text(
                '${data.overallProgressPercent}%',
                style: textTheme.labelMedium?.copyWith(color: scheme.secondary),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          ClipRRect(
            borderRadius: AppRadius.button,
            child: LinearProgressIndicator(
              value: data.overallProgress,
              minHeight: 6,
              backgroundColor: scheme.outlineVariant,
              valueColor: AlwaysStoppedAnimation<Color>(scheme.secondary),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          NidraquellButton(
            label: strings.continueLearningBtn,
            variant: NidraquellButtonVariant.gold,
            icon: Icons.play_arrow_rounded,
            fullWidth: true,
            onPressed: () => context.push(AppRoutes.lessons),
          ),
        ],
      ),
    );
  }
}

class _DailyTechniqueCard extends StatelessWidget {
  const _DailyTechniqueCard({required this.item, required this.strings});

  final HomeTechniqueItem? item;
  final AppStrings strings;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return NidraquellCard(
      onTap: () => context.push(AppRoutes.traditions),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              ExcludeSemantics(
                child: Icon(
                  Icons.self_improvement_rounded,
                  color: scheme.primary,
                ),
              ),
              const SizedBox(width: AppSpacing.xs),
              Expanded(
                child: Text(
                  strings.dailyTechniqueHeading,
                  style: textTheme.titleMedium,
                ),
              ),
              if (item != null && item!.isSample)
                _SampleBadge(label: strings.sampleBadge),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            item != null
                ? item!.localizedTitle(strings.isHindi)
                : strings.noContentSection,
            style: textTheme.titleSmall,
          ),
          if (item != null &&
              item!.localizedSummary(strings.isHindi).isNotEmpty) ...[
            const SizedBox(height: AppSpacing.xxs),
            Text(
              item!.localizedSummary(strings.isHindi),
              style: textTheme.bodySmall,
            ),
          ],
          const SizedBox(height: AppSpacing.sm),
          Text(
            item?.durationMinutes != null
                ? '${strings.minutesShort(item!.durationMinutes!)} • ${strings.exploreTechniqueBtn}'
                : strings.exploreTechniqueBtn,
            style: textTheme.labelMedium?.copyWith(color: scheme.secondary),
          ),
        ],
      ),
    );
  }
}

class _TodayVideoCard extends StatelessWidget {
  const _TodayVideoCard({required this.item, required this.strings});

  final HomeVideoItem? item;
  final AppStrings strings;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return NidraquellCard(
      onTap: () => context.push(AppRoutes.video),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              ExcludeSemantics(
                child: Icon(
                  Icons.play_circle_outline_rounded,
                  color: scheme.secondary,
                ),
              ),
              const SizedBox(width: AppSpacing.xs),
              Expanded(
                child: Text(
                  strings.todayVideoHeading,
                  style: textTheme.titleMedium,
                ),
              ),
              if (item != null && item!.isSample)
                _SampleBadge(label: strings.sampleBadge),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            item != null
                ? item!.localizedTitle(strings.isHindi)
                : strings.noContentSection,
            style: textTheme.titleSmall,
          ),
          if (item != null && item!.description.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.xxs),
            Text(item!.description, style: textTheme.bodySmall),
          ],
          const SizedBox(height: AppSpacing.sm),
          Text(
            item?.durationSeconds != null
                ? '${strings.minutesShort((item!.durationSeconds! / 60).round())} • ${strings.watchVideoBtn}'
                : strings.watchVideoBtn,
            style: textTheme.labelMedium?.copyWith(color: scheme.secondary),
          ),
        ],
      ),
    );
  }
}

class _RecommendedSoundsSection extends StatelessWidget {
  const _RecommendedSoundsSection({
    required this.sounds,
    required this.strings,
  });

  final List<HomeAudioItem> sounds;
  final AppStrings strings;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        NidraquellSectionHeader(
          title: strings.recommendedSoundsHeading,
          trailing: TextButton(
            onPressed: () => context.go(AppRoutes.audio),
            child: Text(strings.viewAllLabel),
          ),
        ),
        const SizedBox(height: AppSpacing.xs),
        if (sounds.isEmpty)
          NidraquellCard(
            child: Text(strings.noContentSection, style: textTheme.bodyMedium),
          )
        else
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: [
              for (final sound in sounds)
                NidraquellCard(
                  onTap: () => context.go(AppRoutes.audio),
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.md,
                    vertical: AppSpacing.sm,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      ExcludeSemantics(
                        child: Icon(
                          Icons.graphic_eq_rounded,
                          color: scheme.primary,
                          size: 20,
                        ),
                      ),
                      const SizedBox(width: AppSpacing.xs),
                      Flexible(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              sound.localizedTitle(strings.isHindi),
                              style: textTheme.titleSmall,
                            ),
                            if (sound.durationSeconds != null)
                              Text(
                                strings.minutesShort(
                                  (sound.durationSeconds! / 60).round(),
                                ),
                                style: textTheme.bodySmall,
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
      ],
    );
  }
}

class _NutritionSummaryCard extends StatelessWidget {
  const _NutritionSummaryCard({required this.item, required this.strings});

  final HomeNutritionSummary? item;
  final AppStrings strings;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final meal = item?.localizedMeal(strings.isHindi);

    return NidraquellCard(
      onTap: () => context.push(AppRoutes.nutrition),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              ExcludeSemantics(
                child: Icon(Icons.eco_outlined, color: scheme.secondary),
              ),
              const SizedBox(width: AppSpacing.xs),
              Expanded(
                child: Text(
                  strings.dailyNutritionHeading,
                  style: textTheme.titleMedium,
                ),
              ),
              if (item != null && item!.isSample)
                _SampleBadge(label: strings.sampleBadge),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            item != null
                ? item!.localizedName(strings.isHindi)
                : strings.noContentSection,
            style: textTheme.titleSmall,
          ),
          if (meal != null && meal.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.xxs),
            Text(meal, style: textTheme.bodyMedium),
          ],
          if (item != null &&
              item!.localizedDescription(strings.isHindi).isNotEmpty) ...[
            const SizedBox(height: AppSpacing.xxs),
            Text(
              item!.localizedDescription(strings.isHindi),
              style: textTheme.bodySmall,
            ),
          ],
          const SizedBox(height: AppSpacing.sm),
          Text(
            strings.viewNutritionBtn,
            style: textTheme.labelMedium?.copyWith(color: scheme.secondary),
          ),
        ],
      ),
    );
  }
}

class _DailyRoutineSection extends StatelessWidget {
  const _DailyRoutineSection({
    required this.routines,
    required this.isAuthenticated,
    required this.strings,
    required this.onToggle,
  });

  final List<HomeRoutineItem> routines;
  final bool isAuthenticated;
  final AppStrings strings;
  final Future<void> Function(String routineId, bool value) onToggle;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        NidraquellSectionHeader(
          title: strings.dailyRoutineHeading,
          subtitle: isAuthenticated ? null : strings.signInToSaveRoutine,
        ),
        const SizedBox(height: AppSpacing.xs),
        if (routines.isEmpty)
          NidraquellCard(
            child: Text(strings.noContentSection, style: textTheme.bodyMedium),
          )
        else
          NidraquellCard(
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                for (var i = 0; i < routines.length; i++) ...[
                  if (i > 0) const Divider(),
                  CheckboxListTile(
                    value: routines[i].completedToday,
                    activeColor: scheme.secondary,
                    title: Text(
                      routines[i].localizedTitle(strings.isHindi),
                      style: textTheme.bodyLarge,
                    ),
                    subtitle: routines[i].durationMinutes != null
                        ? Text(
                            strings.minutesShort(routines[i].durationMinutes!),
                            style: textTheme.bodySmall,
                          )
                        : null,
                    onChanged: (value) =>
                        onToggle(routines[i].id, value ?? false),
                  ),
                ],
              ],
            ),
          ),
      ],
    );
  }
}

class _ShortcutCard extends StatelessWidget {
  const _ShortcutCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return NidraquellCard(
      onTap: onTap,
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: scheme.primaryContainer,
              borderRadius: AppRadius.input,
            ),
            child: ExcludeSemantics(child: Icon(icon, color: scheme.primary)),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: textTheme.titleMedium),
                Text(subtitle, style: textTheme.bodySmall),
              ],
            ),
          ),
          const ExcludeSemantics(child: Icon(Icons.chevron_right_rounded)),
        ],
      ),
    );
  }
}

class _WeeklyProgressCard extends StatelessWidget {
  const _WeeklyProgressCard({
    required this.summary,
    required this.isAuthenticated,
    required this.strings,
  });

  final WeeklyProgressSummary summary;
  final bool isAuthenticated;
  final AppStrings strings;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    final qualityText = summary.averageSleepQuality != null
        ? '${summary.averageSleepQuality!.toStringAsFixed(1)}/5'
        : '—';

    return NidraquellCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              ExcludeSemantics(
                child: Icon(Icons.insights_rounded, color: scheme.secondary),
              ),
              const SizedBox(width: AppSpacing.xs),
              Expanded(
                child: Text(
                  strings.weeklyProgressHeading,
                  style: textTheme.titleMedium,
                ),
              ),
              TextButton(
                onPressed: () => context.push(AppRoutes.progress),
                child: Text(strings.viewProgressBtn),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          if (!isAuthenticated)
            Text(strings.signInForProgressHint, style: textTheme.bodySmall)
          else
            Row(
              children: [
                Expanded(
                  child: _StatTile(
                    label: strings.entriesLoggedLabel,
                    value: '${summary.diaryEntriesLast7Days}',
                  ),
                ),
                Expanded(
                  child: _StatTile(
                    label: strings.avgQualityLabel,
                    value: qualityText,
                  ),
                ),
                Expanded(
                  child: _StatTile(
                    label: strings.routinesDoneLabel,
                    value:
                        '${summary.completedRoutinesToday}/${summary.totalRoutinesToday}',
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }
}

class _FreeTrialBanner extends StatelessWidget {
  const _FreeTrialBanner({
    required this.daysRemaining,
    required this.isExpired,
    required this.onUpgrade,
  });

  final int daysRemaining;
  final bool isExpired;
  final VoidCallback onUpgrade;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final accent = isExpired ? scheme.error : scheme.secondary;

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.sm,
      ),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHigh,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: accent.withValues(alpha: 0.45)),
      ),
      child: Row(
        children: [
          Icon(
            isExpired
                ? Icons.lock_clock_rounded
                : Icons.hourglass_bottom_rounded,
            color: accent,
            size: 20,
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(
              isExpired
                  ? '7-Day Free Trial ended. Subscribe to continue.'
                  : '$daysRemaining ${daysRemaining == 1 ? 'day' : 'days'} left in your 7-Day Free Trial',
              style: textTheme.bodySmall?.copyWith(fontWeight: FontWeight.w600),
            ),
          ),
          const SizedBox(width: AppSpacing.xs),
          TextButton(onPressed: onUpgrade, child: const Text('Plans')),
        ],
      ),
    );
  }
}

class _LockedFeatureOverlay extends StatelessWidget {
  const _LockedFeatureOverlay({
    required this.isLocked,
    required this.onLockedTap,
    required this.child,
  });

  final bool isLocked;
  final VoidCallback onLockedTap;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (!isLocked) return child;
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Stack(
      children: [
        Opacity(opacity: 0.62, child: IgnorePointer(child: child)),
        Positioned.fill(
          child: Material(
            color: Colors.transparent,
            borderRadius: AppRadius.card,
            child: InkWell(
              borderRadius: AppRadius.card,
              onTap: onLockedTap,
              child: Align(
                alignment: Alignment.topRight,
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.xs),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: scheme.surfaceContainerHighest.withValues(
                        alpha: 0.94,
                      ),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: scheme.secondary.withValues(alpha: 0.7),
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.lock_rounded,
                          size: 14,
                          color: scheme.secondary,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          'Locked',
                          style: textTheme.labelSmall?.copyWith(
                            color: scheme.secondary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _StatTile extends StatelessWidget {
  const _StatTile({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          value,
          style: textTheme.headlineSmall?.copyWith(color: scheme.secondary),
        ),
        Text(label, style: textTheme.bodySmall),
      ],
    );
  }
}
