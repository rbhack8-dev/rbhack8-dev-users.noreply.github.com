import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/router/app_routes.dart';
import '../../../core/l10n/app_locale_provider.dart';
import '../../../core/l10n/app_strings.dart';
import '../../../core/responsive/responsive_layout.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../shared/widgets/somniva_button.dart';
import '../../../shared/widgets/somniva_card.dart';
import '../../../shared/widgets/somniva_empty_state.dart';
import '../../../shared/widgets/somniva_error_view.dart';
import '../../../shared/widgets/somniva_loading_indicator.dart';
import '../data/course_models.dart';
import 'course_controller.dart';
import 'widgets/course_badges.dart';

/// Daily lesson details page separating cultural history from modern
/// adaptation, showing evidence grade A–D, references, safety notes,
/// completion action, and Previous/Next lesson navigation.
class LessonDetailScreen extends ConsumerWidget {
  const LessonDetailScreen({required this.lessonId, super.key});

  final String lessonId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = AppStrings.of(ref.watch(appLocaleProvider));
    final courseAsync = ref.watch(courseControllerProvider);
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(title: Text(strings.dailyLessonsHeading)),
      body: SafeArea(
        child: courseAsync.when(
          loading: () => Center(
            child: SomnivaLoadingIndicator(label: strings.dashboardLoading),
          ),
          error: (_, _) => Center(
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: SomnivaErrorView(
                title: strings.courseLoadErrorTitle,
                message: strings.dashboardErrorMessage,
                onRetry: () =>
                    ref.read(courseControllerProvider.notifier).refresh(),
              ),
            ),
          ),
          data: (overview) {
            final ordered = overview.orderedLessons;
            final idx = ordered.indexWhere((l) => l.id == lessonId);
            if (idx < 0) {
              return Center(
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  child: SomnivaEmptyState(
                    icon: Icons.search_off_rounded,
                    title: strings.lessonNotFoundTitle,
                    message: strings.courseEmptyMessage,
                    actionLabel: strings.backToCourseBtn,
                    onAction: () => context.go(AppRoutes.course),
                  ),
                ),
              );
            }

            final lesson = ordered[idx];
            final accessState = overview.accessStateFor(lesson.id);
            final day = overview.dayForLesson(lesson);
            final references = overview.evidenceForLesson(lesson);
            final prevLesson = idx > 0 ? ordered[idx - 1] : null;
            final nextLesson = idx + 1 < ordered.length
                ? ordered[idx + 1]
                : null;

            if (accessState == LessonAccessState.locked) {
              return Center(
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  child: SomnivaEmptyState(
                    icon: Icons.lock_outline_rounded,
                    title: strings.lessonLockedLabel,
                    message: strings.lessonLockedMessage,
                    actionLabel: strings.backToCourseBtn,
                    onAction: () => context.go(AppRoutes.course),
                  ),
                ),
              );
            }

            return SingleChildScrollView(
              child: ResponsiveContentContainer(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Wrap(
                      spacing: AppSpacing.xs,
                      runSpacing: AppSpacing.xs,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        if (day != null)
                          Text(
                            strings.dayNumberLabel(day.dayNumber),
                            style: textTheme.labelMedium?.copyWith(
                              color: scheme.secondary,
                            ),
                          ),
                        LessonStateChip(state: accessState, strings: strings),
                        if (lesson.isSample)
                          SampleContentBadge(label: strings.sampleBadge),
                        if (lesson.evidenceGrade != null)
                          EvidenceGradeBadge(
                            grade: lesson.evidenceGrade!,
                            strings: strings,
                          ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Semantics(
                      header: true,
                      child: Text(
                        lesson.localizedTitle(strings.isHindi),
                        style: textTheme.headlineMedium,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    Text(
                      lesson.localizedContent(strings.isHindi),
                      style: textTheme.bodyLarge,
                    ),
                    const SizedBox(height: AppSpacing.lg),

                    if (lesson
                        .localizedCulturalHistory(strings.isHindi)
                        .isNotEmpty) ...[
                      _DetailCard(
                        icon: Icons.history_edu_rounded,
                        title: strings.culturalHistoryTitle,
                        body: lesson.localizedCulturalHistory(strings.isHindi),
                      ),
                      const SizedBox(height: AppSpacing.sm),
                    ],
                    if (lesson
                        .localizedModernAdaptation(strings.isHindi)
                        .isNotEmpty) ...[
                      _DetailCard(
                        icon: Icons.spa_outlined,
                        title: strings.modernAdaptationTitle,
                        body: lesson.localizedModernAdaptation(strings.isHindi),
                      ),
                      const SizedBox(height: AppSpacing.sm),
                    ],
                    if (lesson
                        .localizedSafetyNotes(strings.isHindi)
                        .isNotEmpty) ...[
                      _DetailCard(
                        icon: Icons.health_and_safety_outlined,
                        title: strings.safetyInfoTitle,
                        body: lesson.localizedSafetyNotes(strings.isHindi),
                        outlined: true,
                      ),
                      const SizedBox(height: AppSpacing.sm),
                    ],
                    if (lesson.referenceNotes.isNotEmpty ||
                        references.isNotEmpty) ...[
                      SomnivaCard(
                        variant: SomnivaCardVariant.outlined,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                ExcludeSemantics(
                                  child: Icon(
                                    Icons.menu_book_outlined,
                                    size: 18,
                                    color: scheme.primary,
                                  ),
                                ),
                                const SizedBox(width: AppSpacing.xs),
                                Text(
                                  strings.referencesTitle,
                                  style: textTheme.titleSmall,
                                ),
                              ],
                            ),
                            if (lesson.referenceNotes.isNotEmpty) ...[
                              const SizedBox(height: AppSpacing.xs),
                              Text(
                                lesson.referenceNotes,
                                style: textTheme.bodySmall,
                              ),
                            ],
                            for (final src in references) ...[
                              const SizedBox(height: AppSpacing.xs),
                              Text(
                                '• ${src.title}',
                                style: textTheme.bodySmall,
                              ),
                            ],
                          ],
                        ),
                      ),
                      const SizedBox(height: AppSpacing.lg),
                    ],

                    if (accessState != LessonAccessState.completed)
                      SomnivaButton(
                        label: strings.markCompleteBtn,
                        variant: SomnivaButtonVariant.gold,
                        icon: Icons.check_circle_outline_rounded,
                        fullWidth: true,
                        onPressed: () async {
                          final ok = await ref
                              .read(courseControllerProvider.notifier)
                              .markLessonComplete(lesson);
                          if (!context.mounted) return;
                          if (!ok) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  !overview.isAuthenticated
                                      ? strings.signInToTrackCourse
                                      : strings.courseSaveError,
                                ),
                              ),
                            );
                            return;
                          }
                          final updated = ref
                              .read(courseControllerProvider)
                              .value;
                          if (updated != null && updated.isCourseCompleted) {
                            context.pushReplacement(AppRoutes.courseCompleted);
                          }
                        },
                      )
                    else
                      SomnivaButton(
                        label: strings.lessonCompletedLabel,
                        variant: SomnivaButtonVariant.secondary,
                        icon: Icons.check_circle_rounded,
                        fullWidth: true,
                        onPressed: overview.isCourseCompleted
                            ? () => context.push(AppRoutes.courseCompleted)
                            : null,
                      ),
                    const SizedBox(height: AppSpacing.md),

                    Row(
                      children: [
                        Expanded(
                          child: SomnivaButton(
                            label: strings.previousLessonBtn,
                            variant: SomnivaButtonVariant.ghost,
                            icon: Icons.chevron_left_rounded,
                            onPressed: prevLesson == null
                                ? null
                                : () => context.pushReplacement(
                                    AppRoutes.lessonDetailPath(prevLesson.id),
                                  ),
                          ),
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        Expanded(
                          child: SomnivaButton(
                            label: strings.nextLessonBtn,
                            variant: SomnivaButtonVariant.secondary,
                            icon: Icons.chevron_right_rounded,
                            onPressed: nextLesson == null
                                ? null
                                : () {
                                    final nextState = overview.accessStateFor(
                                      nextLesson.id,
                                    );
                                    if (nextState == LessonAccessState.locked) {
                                      ScaffoldMessenger.of(context)
                                          .showSnackBar(
                                            SnackBar(
                                              content: Text(
                                                strings.lessonLockedMessage,
                                              ),
                                            ),
                                          );
                                      return;
                                    }
                                    context.pushReplacement(
                                      AppRoutes.lessonDetailPath(nextLesson.id),
                                    );
                                  },
                          ),
                        ),
                      ],
                    ),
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

class _DetailCard extends StatelessWidget {
  const _DetailCard({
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

    return SomnivaCard(
      variant: outlined
          ? SomnivaCardVariant.outlined
          : SomnivaCardVariant.surface,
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
