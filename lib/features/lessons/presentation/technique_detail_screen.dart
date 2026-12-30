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
import '../../course/presentation/widgets/course_badges.dart';
import '../data/lesson_technique_repository.dart';
import '../data/technique_models.dart';
import 'lesson_technique_controller.dart';
import 'widgets/inaccurate_content_dialog.dart';

/// Complete Phase 7 Traditional Technique detail page displaying all
/// backend-driven fields, separated history vs modern interpretation,
/// evidence grade A–D, references, safety precautions, contraindications,
/// beginner modifications, related media, save actions, and inaccuracy report.
class TechniqueDetailScreen extends ConsumerWidget {
  const TechniqueDetailScreen({required this.techniqueId, super.key});

  final String techniqueId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = AppStrings.of(ref.watch(appLocaleProvider));
    final detailAsync = ref.watch(techniqueDetailProvider(techniqueId));
    final savedArgs = (
      itemType: 'technique',
      itemId: techniqueId,
      therapyDayId: null,
    );
    final savedAsync = ref.watch(savedItemKeyProvider(savedArgs));
    final textTheme = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(title: Text(strings.techniqueDetailTitle)),
      body: SafeArea(
        child: detailAsync.when(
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
                    ref.invalidate(techniqueDetailProvider(techniqueId)),
              ),
            ),
          ),
          data: (detail) {
            if (detail == null) {
              return Center(
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  child: NidraquellEmptyState(
                    icon: Icons.search_off_rounded,
                    title: strings.techniqueNotFoundTitle,
                    message: strings.courseEmptyMessage,
                    actionLabel: strings.backToCourseBtn,
                    onAction: () => context.go(AppRoutes.course),
                  ),
                ),
              );
            }

            final active = detail.preferred(strings.isHindi);
            final saved = savedAsync.value ?? const SavedItemState();

            Future<void> toggleSave(UserSavedKind kind, bool nextValue) async {
              if (!detail.isAuthenticated) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text(strings.signInToSaveAction)),
                );
                return;
              }
              try {
                await ref
                    .read(lessonTechniqueRepositoryProvider)
                    .setSavedItem(
                      itemType: 'technique',
                      itemId: detail.id,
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
              if (!detail.isAuthenticated) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text(strings.signInToSaveAction)),
                );
                return;
              }
              final message = await showInaccurateContentDialog(
                context,
                strings: strings,
              );
              if (message == null || !context.mounted) return;
              try {
                await ref
                    .read(lessonTechniqueRepositoryProvider)
                    .reportInaccurateContent(
                      entityType: 'technique',
                      entityId: detail.id,
                      message: message,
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

            return SingleChildScrollView(
              child: ResponsiveContentContainer(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Wrap(
                      spacing: AppSpacing.xs,
                      runSpacing: AppSpacing.xs,
                      children: [
                        if (detail.isSample)
                          SampleContentBadge(label: strings.sampleBadge),
                        if (detail.evidenceGrade != null)
                          EvidenceGradeBadge(
                            grade: detail.evidenceGrade!,
                            strings: strings,
                          ),
                        if (detail.durationMinutes != null)
                          Chip(
                            label: Text(
                              '${strings.recommendedDurationLabel}: ${strings.minutesShort(detail.durationMinutes!)}',
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Semantics(
                      header: true,
                      child: Text(
                        active?.title ?? detail.slug,
                        style: textTheme.headlineMedium,
                      ),
                    ),
                    if (detail.originalName != null &&
                        detail.originalName!.isNotEmpty) ...[
                      const SizedBox(height: AppSpacing.xxs),
                      Text(
                        '${strings.originalNameLabel}: ${detail.originalName!}',
                        style: textTheme.bodyMedium?.copyWith(
                          color: scheme.secondary,
                          fontStyle: FontStyle.italic,
                        ),
                      ),
                    ],
                    const SizedBox(height: AppSpacing.md),

                    // Favourite & Bookmark actions
                    Row(
                      children: [
                        Expanded(
                          child: NidraquellButton(
                            label: strings.favouriteLabel,
                            variant: saved.isFavourite
                                ? NidraquellButtonVariant.gold
                                : NidraquellButtonVariant.secondary,
                            icon: saved.isFavourite
                                ? Icons.favorite_rounded
                                : Icons.favorite_border_rounded,
                            onPressed: () => toggleSave(
                              UserSavedKind.favourite,
                              !saved.isFavourite,
                            ),
                          ),
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        Expanded(
                          child: NidraquellButton(
                            label: strings.bookmarkLabel,
                            variant: saved.isBookmarked
                                ? NidraquellButtonVariant.primary
                                : NidraquellButtonVariant.secondary,
                            icon: saved.isBookmarked
                                ? Icons.bookmark_rounded
                                : Icons.bookmark_border_rounded,
                            onPressed: () => toggleSave(
                              UserSavedKind.bookmark,
                              !saved.isBookmarked,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.lg),

                    // Both English & Hindi translations shown separately
                    if (detail.english != null)
                      _SectionCard(
                        icon: Icons.translate_rounded,
                        title: strings.englishTranslationLabel,
                        body:
                            '${detail.english!.title}\n${detail.english!.summary}',
                      ),
                    if (detail.hindi != null) ...[
                      const SizedBox(height: AppSpacing.sm),
                      _SectionCard(
                        icon: Icons.translate_rounded,
                        title: strings.hindiTranslationLabel,
                        body:
                            '${detail.hindi!.title}\n${detail.hindi!.summary}',
                      ),
                    ],
                    const SizedBox(height: AppSpacing.sm),

                    if (detail.culturalOrigin.isNotEmpty) ...[
                      _SectionCard(
                        icon: Icons.public_rounded,
                        title: strings.culturalOriginLabel,
                        body: detail.culturalOrigin,
                      ),
                      const SizedBox(height: AppSpacing.sm),
                    ],
                    if ((active?.historicalBackground ?? '').isNotEmpty) ...[
                      _SectionCard(
                        icon: Icons.history_edu_rounded,
                        title: strings.historicalBackgroundLabel,
                        body: active!.historicalBackground,
                      ),
                      const SizedBox(height: AppSpacing.sm),
                    ],
                    if ((active?.traditionalPurpose ?? '').isNotEmpty) ...[
                      _SectionCard(
                        icon: Icons.auto_stories_outlined,
                        title: strings.traditionalPurposeLabel,
                        body: active!.traditionalPurpose,
                      ),
                      const SizedBox(height: AppSpacing.sm),
                    ],
                    if ((active?.modernInterpretation ?? '').isNotEmpty) ...[
                      _SectionCard(
                        icon: Icons.spa_outlined,
                        title: strings.modernInterpretationLabel,
                        body: active!.modernInterpretation,
                      ),
                      const SizedBox(height: AppSpacing.sm),
                    ],
                    if ((active?.benefits ?? '').isNotEmpty) ...[
                      _SectionCard(
                        icon: Icons.wb_twilight_rounded,
                        title: strings.wellnessBenefitsLabel,
                        body: active!.benefits,
                      ),
                      const SizedBox(height: AppSpacing.sm),
                    ],
                    if (active != null && active.steps.isNotEmpty) ...[
                      NidraquellCard(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              strings.practiceStepsLabel,
                              style: textTheme.titleSmall,
                            ),
                            const SizedBox(height: AppSpacing.xs),
                            for (var i = 0; i < active.steps.length; i++)
                              Padding(
                                padding: const EdgeInsets.only(bottom: 6),
                                child: Text(
                                  '${i + 1}. ${active.steps[i]}',
                                  style: textTheme.bodyMedium,
                                ),
                              ),
                          ],
                        ),
                      ),
                      const SizedBox(height: AppSpacing.sm),
                    ] else if ((active?.instructions ?? '').isNotEmpty) ...[
                      _SectionCard(
                        icon: Icons.format_list_numbered_rounded,
                        title: strings.practiceStepsLabel,
                        body: active!.instructions,
                      ),
                      const SizedBox(height: AppSpacing.sm),
                    ],
                    if ((active?.beginnerModifications ?? '').isNotEmpty) ...[
                      _SectionCard(
                        icon: Icons.accessibility_new_rounded,
                        title: strings.beginnerModificationsLabel,
                        body: active!.beginnerModifications,
                      ),
                      const SizedBox(height: AppSpacing.sm),
                    ],
                    if ((active?.precautions ?? '').isNotEmpty) ...[
                      _SectionCard(
                        icon: Icons.health_and_safety_outlined,
                        title: strings.safetyPrecautionsLabel,
                        body: active!.precautions,
                        outlined: true,
                      ),
                      const SizedBox(height: AppSpacing.sm),
                    ],
                    if ((active?.contraindications ?? '').isNotEmpty) ...[
                      _SectionCard(
                        icon: Icons.warning_amber_rounded,
                        title: strings.contraindicationsLabel,
                        body: active!.contraindications,
                        outlined: true,
                      ),
                      const SizedBox(height: AppSpacing.sm),
                    ],

                    // Scientific References
                    if (detail.references.isNotEmpty) ...[
                      NidraquellCard(
                        variant: NidraquellCardVariant.outlined,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              strings.scientificReferencesLabel,
                              style: textTheme.titleSmall,
                            ),
                            const SizedBox(height: AppSpacing.xs),
                            for (final refItem in detail.references)
                              Padding(
                                padding: const EdgeInsets.only(bottom: 4),
                                child: Text(
                                  '• ${refItem.title}',
                                  style: textTheme.bodySmall,
                                ),
                              ),
                          ],
                        ),
                      ),
                      const SizedBox(height: AppSpacing.sm),
                    ],

                    // Related Audio
                    if (detail.relatedAudio.isNotEmpty) ...[
                      NidraquellCard(
                        onTap: () => context.go(AppRoutes.audio),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              strings.relatedAudioLabel,
                              style: textTheme.titleSmall,
                            ),
                            const SizedBox(height: AppSpacing.xs),
                            for (final a in detail.relatedAudio)
                              Text(
                                '• ${a.localizedTitle(strings.isHindi)}',
                                style: textTheme.bodyMedium,
                              ),
                          ],
                        ),
                      ),
                      const SizedBox(height: AppSpacing.sm),
                    ],

                    // Related Video
                    if (detail.relatedVideos.isNotEmpty) ...[
                      NidraquellCard(
                        onTap: () => context.push(AppRoutes.video),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              strings.relatedVideoLabel,
                              style: textTheme.titleSmall,
                            ),
                            const SizedBox(height: AppSpacing.xs),
                            for (final v in detail.relatedVideos)
                              Text(
                                '• ${v.localizedTitle(strings.isHindi)}',
                                style: textTheme.bodyMedium,
                              ),
                          ],
                        ),
                      ),
                      const SizedBox(height: AppSpacing.md),
                    ],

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

class _SectionCard extends StatelessWidget {
  const _SectionCard({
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
