import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/router/app_routes.dart';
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
import '../data/course_models.dart';
import 'course_controller.dart';
import 'widgets/course_badges.dart';

/// 90-Day Sleep Wellness Course Overview screen displaying all six programme
/// sections, course progress, and Resume Course action.
class CourseScreen extends ConsumerWidget {
  const CourseScreen({super.key});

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
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: NidraquellLoadingIndicator(label: strings.dashboardLoading),
            ),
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
          data: (data) {
            if (!data.isConfigured) {
              return Center(
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  child: NidraquellEmptyState(
                    icon: Icons.cloud_off_outlined,
                    title: strings.dashboardUnconfiguredTitle,
                    message: strings.dashboardUnconfiguredMessage,
                  ),
                ),
              );
            }

            if (data.traditions.isEmpty) {
              return Center(
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  child: NidraquellEmptyState(
                    icon: Icons.menu_book_outlined,
                    title: strings.courseEmptyTitle,
                    message: strings.courseEmptyMessage,
                  ),
                ),
              );
            }

            final resume = data.resumeLesson;

            return RefreshIndicator(
              onRefresh: () =>
                  ref.read(courseControllerProvider.notifier).refresh(),
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                child: ResponsiveContentContainer(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Course Progress Summary Card
                      Container(
                        padding: const EdgeInsets.all(AppSpacing.lg),
                        decoration: BoxDecoration(
                          borderRadius: AppRadius.cardLarge,
                          gradient: LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [
                              scheme.surfaceContainerHigh,
                              scheme.surfaceContainer,
                            ],
                          ),
                          border: Border.all(color: scheme.outline),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Text(
                              strings.courseSubtitle,
                              style: textTheme.bodyMedium,
                            ),
                            const SizedBox(height: AppSpacing.md),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  strings.lessonsCompletedLabel(
                                    data.completedCount,
                                    data.totalCount,
                                  ),
                                  style: textTheme.bodySmall,
                                ),
                                Text(
                                  '${data.progressPercent}%',
                                  style: textTheme.labelMedium?.copyWith(
                                    color: scheme.secondary,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: AppSpacing.xs),
                            ClipRRect(
                              borderRadius: AppRadius.button,
                              child: LinearProgressIndicator(
                                value: data.progressFraction,
                                minHeight: 6,
                                backgroundColor: scheme.outlineVariant,
                                valueColor: AlwaysStoppedAnimation<Color>(
                                  scheme.secondary,
                                ),
                              ),
                            ),
                            const SizedBox(height: AppSpacing.md),
                            if (data.isCourseCompleted)
                              NidraquellButton(
                                label: strings.viewCompletionBtn,
                                variant: NidraquellButtonVariant.gold,
                                icon: Icons.workspace_premium_rounded,
                                fullWidth: true,
                                onPressed: () =>
                                    context.push(AppRoutes.courseCompleted),
                              )
                            else if (resume != null)
                              NidraquellButton(
                                label: strings.resumeCourseBtn,
                                variant: NidraquellButtonVariant.gold,
                                icon: Icons.play_arrow_rounded,
                                fullWidth: true,
                                onPressed: () => context.push(
                                  AppRoutes.lessonDetailPath(resume.id),
                                ),
                              ),
                            if (!data.isAuthenticated) ...[
                              const SizedBox(height: AppSpacing.xs),
                              Text(
                                strings.signInToTrackCourse,
                                style: textTheme.bodySmall,
                                textAlign: TextAlign.center,
                              ),
                            ],
                          ],
                        ),
                      ),
                      const SizedBox(height: AppSpacing.lg),

                      NidraquellSectionHeader(
                        title: strings.courseTitle,
                        subtitle: '${data.traditions.length} • 90 Days',
                      ),
                      const SizedBox(height: AppSpacing.sm),

                      for (final tradition in data.traditions) ...[
                        _TraditionSectionCard(
                          tradition: tradition,
                          overview: data,
                          strings: strings,
                          onTap: () => context.push(
                            AppRoutes.traditionDetailPath(tradition.id),
                          ),
                        ),
                        const SizedBox(height: AppSpacing.sm),
                      ],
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

class _TraditionSectionCard extends StatelessWidget {
  const _TraditionSectionCard({
    required this.tradition,
    required this.overview,
    required this.strings,
    required this.onTap,
  });

  final CourseTradition tradition;
  final CourseOverviewData overview;
  final AppStrings strings;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final sectionLessons = overview.lessonsForTradition(tradition.id);
    final doneCount = overview.completedLessonsForTradition(tradition.id);

    return NidraquellCard(
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: AppSpacing.xs,
            runSpacing: AppSpacing.xs,
            crossAxisAlignment: WrapCrossAlignment.center,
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
          Row(
            children: [
              Expanded(
                child: Text(
                  tradition.localizedName(strings.isHindi),
                  style: textTheme.titleMedium,
                ),
              ),
              const ExcludeSemantics(child: Icon(Icons.chevron_right_rounded)),
            ],
          ),
          if (tradition.localizedDescription(strings.isHindi).isNotEmpty) ...[
            const SizedBox(height: AppSpacing.xxs),
            Text(
              tradition.localizedDescription(strings.isHindi),
              style: textTheme.bodySmall,
            ),
          ],
          const SizedBox(height: AppSpacing.sm),
          Text(
            strings.lessonsCompletedLabel(doneCount, sectionLessons.length),
            style: textTheme.labelSmall?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}
