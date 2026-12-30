import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/router/app_routes.dart';
import '../../../core/l10n/app_locale_provider.dart';
import '../../../core/l10n/app_strings.dart';
import '../../../core/responsive/responsive_layout.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../shared/widgets/nidraquell_card.dart';
import '../../../shared/widgets/nidraquell_empty_state.dart';
import '../../../shared/widgets/nidraquell_error_view.dart';
import '../../../shared/widgets/nidraquell_loading_indicator.dart';
import '../../../shared/widgets/nidraquell_section_header.dart';
import '../data/course_models.dart';
import 'course_controller.dart';
import 'widgets/course_badges.dart';

/// Detail page for one of the six 90-day course tradition sections.
/// Explicitly separates cultural history from modern adaptation, displays
/// evidence grade A–D, safety information, and daily lesson states.
class TraditionDetailScreen extends ConsumerWidget {
  const TraditionDetailScreen({required this.traditionId, super.key});

  final String traditionId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = AppStrings.of(ref.watch(appLocaleProvider));
    final courseAsync = ref.watch(courseControllerProvider);
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(title: Text(strings.courseTitle)),
      body: SafeArea(
        child: courseAsync.when(
          loading: () => Center(
            child: NidraquellLoadingIndicator(label: strings.dashboardLoading),
          ),
          error: (_, _) => Center(
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: NidraquellErrorView(
                title: strings.courseLoadErrorTitle,
                message: strings.dashboardErrorMessage,
                onRetry: () =>
                    ref.read(courseControllerProvider.notifier).refresh(),
              ),
            ),
          ),
          data: (overview) {
            final tradition = overview.traditionById(traditionId);
            if (tradition == null) {
              return Center(
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  child: NidraquellEmptyState(
                    icon: Icons.search_off_rounded,
                    title: strings.traditionNotFoundTitle,
                    message: strings.courseEmptyMessage,
                    actionLabel: strings.backToCourseBtn,
                    onAction: () => context.go(AppRoutes.course),
                  ),
                ),
              );
            }

            final lessons = overview.lessonsForTradition(tradition.id);

            return SingleChildScrollView(
              child: ResponsiveContentContainer(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Wrap(
                      spacing: AppSpacing.xs,
                      runSpacing: AppSpacing.xs,
                      children: [
                        if (tradition.dayRangeStart != null &&
                            tradition.dayRangeEnd != null)
                          Text(
                            strings.dayRangeLabel(
                              tradition.dayRangeStart!,
                              tradition.dayRangeEnd!,
                            ),
                            style: textTheme.labelMedium?.copyWith(
                              color: scheme.secondary,
                            ),
                          ),
                        if (tradition.isSample)
                          SampleContentBadge(label: strings.sampleBadge),
                        if (tradition.evidenceGrade != null)
                          EvidenceGradeBadge(
                            grade: tradition.evidenceGrade!,
                            strings: strings,
                          ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Semantics(
                      header: true,
                      child: Text(
                        tradition.localizedName(strings.isHindi),
                        style: textTheme.headlineMedium,
                      ),
                    ),
                    if (tradition
                        .localizedDescription(strings.isHindi)
                        .isNotEmpty) ...[
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        tradition.localizedDescription(strings.isHindi),
                        style: textTheme.bodyLarge,
                      ),
                    ],
                    const SizedBox(height: AppSpacing.lg),

                    // Separated Cultural History vs Modern Adaptation
                    _InfoCard(
                      icon: Icons.history_edu_rounded,
                      title: strings.culturalHistoryTitle,
                      body: tradition.localizedCulturalHistory(strings.isHindi),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    _InfoCard(
                      icon: Icons.spa_outlined,
                      title: strings.modernAdaptationTitle,
                      body: tradition.localizedModernAdaptation(
                        strings.isHindi,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    _InfoCard(
                      icon: Icons.health_and_safety_outlined,
                      title: strings.safetyInfoTitle,
                      body: tradition.localizedSafetyNotes(strings.isHindi),
                      outlined: true,
                    ),
                    const SizedBox(height: AppSpacing.lg),

                    NidraquellSectionHeader(
                      title: strings.dailyLessonsHeading,
                      subtitle: strings.lessonsCompletedLabel(
                        overview.completedLessonsForTradition(tradition.id),
                        lessons.length,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.sm),

                    if (lessons.isEmpty)
                      NidraquellCard(
                        child: Text(
                          strings.noContentSection,
                          style: textTheme.bodyMedium,
                        ),
                      )
                    else
                      for (final lesson in lessons) ...[
                        _LessonTile(
                          lesson: lesson,
                          day: overview.dayForLesson(lesson),
                          accessState: overview.accessStateFor(lesson.id),
                          strings: strings,
                          onTap: () {
                            final state = overview.accessStateFor(lesson.id);
                            if (state == LessonAccessState.locked) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(strings.lessonLockedMessage),
                                ),
                              );
                              return;
                            }
                            context.push(AppRoutes.lessonDetailPath(lesson.id));
                          },
                        ),
                        const SizedBox(height: AppSpacing.sm),
                      ],
                    const SizedBox(height: AppSpacing.xl),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _InfoCard extends StatelessWidget {
  const _InfoCard({
    required this.icon,
    required this.title,
    required this.body,
    this.outlined = false,
  });

  final IconData icon;
  final String title;
  final String body;
  final bool outlined;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    if (body.isEmpty) return const SizedBox.shrink();

    return NidraquellCard(
      variant: outlined
          ? NidraquellCardVariant.outlined
          : NidraquellCardVariant.surface,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              ExcludeSemantics(
                child: Icon(icon, size: 18, color: scheme.secondary),
              ),
              const SizedBox(width: AppSpacing.xs),
              Expanded(child: Text(title, style: textTheme.titleSmall)),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(body, style: textTheme.bodyMedium),
        ],
      ),
    );
  }
}

class _LessonTile extends StatelessWidget {
  const _LessonTile({
    required this.lesson,
    required this.day,
    required this.accessState,
    required this.strings,
    required this.onTap,
  });

  final CourseLesson lesson;
  final CourseDay? day;
  final LessonAccessState accessState;
  final AppStrings strings;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;

    return NidraquellCard(
      onTap: onTap,
      variant: accessState == LessonAccessState.locked
          ? NidraquellCardVariant.outlined
          : NidraquellCardVariant.surface,
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: AppSpacing.xs,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    if (day != null)
                      Text(
                        strings.dayNumberLabel(day!.dayNumber),
                        style: textTheme.labelSmall?.copyWith(
                          color: scheme.secondary,
                        ),
                      ),
                    LessonStateChip(state: accessState, strings: strings),
                  ],
                ),
                const SizedBox(height: AppSpacing.xxs),
                Text(
                  lesson.localizedTitle(strings.isHindi),
                  style: textTheme.titleSmall,
                ),
                if (lesson.durationMinutes != null)
                  Text(
                    strings.minutesShort(lesson.durationMinutes!),
                    style: textTheme.bodySmall,
                  ),
              ],
            ),
          ),
          ExcludeSemantics(
            child: Icon(
              accessState == LessonAccessState.locked
                  ? Icons.lock_outline_rounded
                  : Icons.chevron_right_rounded,
            ),
          ),
        ],
      ),
    );
  }
}
