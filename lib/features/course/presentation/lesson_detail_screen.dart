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
import '../../lessons/data/lesson_technique_repository.dart';
import '../../lessons/data/technique_models.dart';
import '../../lessons/presentation/lesson_technique_controller.dart';
import '../../lessons/presentation/widgets/daily_lesson_player.dart';
import '../../lessons/presentation/widgets/inaccurate_content_dialog.dart';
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
            final ordered = overview.orderedLessons;
            final idx = ordered.indexWhere((l) => l.id == lessonId);
            if (idx < 0) {
              return Center(
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  child: NidraquellEmptyState(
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
            final savedArgs = (
              itemType: 'lesson',
              itemId: lesson.id,
              therapyDayId: lesson.therapyDayId,
            );
            final savedState =
                ref.watch(savedItemKeyProvider(savedArgs)).value ??
                const SavedItemState();

            Future<void> toggleSave(UserSavedKind kind, bool nextValue) async {
              if (!overview.isAuthenticated) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text(strings.signInToSaveAction)),
                );
                return;
              }
              try {
                await ref
                    .read(lessonTechniqueRepositoryProvider)
                    .setSavedItem(
                      itemType: 'lesson',
                      itemId: lesson.id,
                      kind: kind,
                      saved: nextValue,
                    );
                ref.invalidate(savedItemKeyProvider(savedArgs));
              } catch (_) {
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text(strings.courseSaveError)),
                  );
                }
              }
            }

            Future<void> reportContent() async {
              if (!overview.isAuthenticated) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text(strings.signInToSaveAction)),
                );
                return;
              }
              final msg = await showInaccurateContentDialog(
                context,
                strings: strings,
              );
              if (msg == null || !context.mounted) return;
              try {
                await ref
                    .read(lessonTechniqueRepositoryProvider)
                    .reportInaccurateContent(
                      entityType: 'lesson',
                      entityId: lesson.id,
                      message: msg,
                    );
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text(strings.reportSubmittedMessage)),
                  );
                }
              } catch (_) {
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text(strings.courseSaveError)),
                  );
                }
              }
            }

            if (accessState == LessonAccessState.locked) {
              return Center(
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  child: NidraquellEmptyState(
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
                    const SizedBox(height: AppSpacing.md),

                    // Favourite & Bookmark actions
                    Row(
                      children: [
                        Expanded(
                          child: NidraquellButton(
                            label: strings.favouriteLabel,
                            variant: savedState.isFavourite
                                ? NidraquellButtonVariant.gold
                                : NidraquellButtonVariant.secondary,
                            icon: savedState.isFavourite
                                ? Icons.favorite_rounded
                                : Icons.favorite_border_rounded,
                            onPressed: () => toggleSave(
                              UserSavedKind.favourite,
                              !savedState.isFavourite,
                            ),
                          ),
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        Expanded(
                          child: NidraquellButton(
                            label: strings.bookmarkLabel,
                            variant: savedState.isBookmarked
                                ? NidraquellButtonVariant.primary
                                : NidraquellButtonVariant.secondary,
                            icon: savedState.isBookmarked
                                ? Icons.bookmark_rounded
                                : Icons.bookmark_border_rounded,
                            onPressed: () => toggleSave(
                              UserSavedKind.bookmark,
                              !savedState.isBookmarked,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.md),

                    // Daily Lesson Player with Resume Position
                    DailyLessonPlayer(
                      durationMinutes: lesson.durationMinutes ?? 5,
                      initialPositionSeconds: savedState.resumePositionSeconds,
                      strings: strings,
                      onSavePosition: (seconds) async {
                        if (!overview.isAuthenticated) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text(strings.signInToSaveAction)),
                          );
                          return;
                        }
                        try {
                          await ref
                              .read(lessonTechniqueRepositoryProvider)
                              .saveResumePosition(
                                therapyDayId: lesson.therapyDayId,
                                lessonId: lesson.id,
                                positionSeconds: seconds,
                              );
                          ref.invalidate(savedItemKeyProvider(savedArgs));
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(strings.progressSavedMessage),
                              ),
                            );
                          }
                        } catch (_) {
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text(strings.courseSaveError)),
                            );
                          }
                        }
                      },
                    ),
                    if (lesson.techniqueId != null) ...[
                      const SizedBox(height: AppSpacing.sm),
                      NidraquellButton(
                        label: strings.viewFullTechniqueBtn,
                        variant: NidraquellButtonVariant.secondary,
                        icon: Icons.self_improvement_rounded,
                        fullWidth: true,
                        onPressed: () => context.push(
                          AppRoutes.techniqueDetailPath(lesson.techniqueId!),
                        ),
                      ),
                    ],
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
                      NidraquellCard(
                        variant: NidraquellCardVariant.outlined,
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
                      NidraquellButton(
                        label: strings.markCompleteBtn,
                        variant: NidraquellButtonVariant.gold,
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
                      NidraquellButton(
                        label: strings.lessonCompletedLabel,
                        variant: NidraquellButtonVariant.secondary,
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
                          child: NidraquellButton(
                            label: strings.previousLessonBtn,
                            variant: NidraquellButtonVariant.ghost,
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
                          child: NidraquellButton(
                            label: strings.nextLessonBtn,
                            variant: NidraquellButtonVariant.secondary,
                            icon: Icons.chevron_right_rounded,
                            onPressed: nextLesson == null
                                ? null
                                : () async {
                                    // Always persist completion for the current lesson before advancing
                                    // so tapping "Next" never drops in-flight progress.
                                    if (overview.isAuthenticated &&
                                        accessState !=
                                            LessonAccessState.completed) {
                                      await ref
                                          .read(
                                            courseControllerProvider.notifier,
                                          )
                                          .markLessonComplete(lesson);
                                    }
                                    if (!context.mounted) return;
                                    final latestOverview =
                                        ref
                                            .read(courseControllerProvider)
                                            .value ??
                                        overview;
                                    final nextState = latestOverview
                                        .accessStateFor(nextLesson.id);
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
                    const SizedBox(height: AppSpacing.sm),
                    NidraquellButton(
                      label: strings.reportInaccurateBtn,
                      variant: NidraquellButtonVariant.ghost,
                      icon: Icons.flag_outlined,
                      fullWidth: true,
                      onPressed: reportContent,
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
