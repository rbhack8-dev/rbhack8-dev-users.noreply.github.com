import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/router/app_routes.dart';
import '../../../core/l10n/app_locale_provider.dart';
import '../../../core/l10n/app_strings.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../shared/widgets/nidraquell_card.dart';
import '../../../shared/widgets/nidraquell_empty_state.dart';
import '../../../shared/widgets/nidraquell_error_view.dart';
import '../../../shared/widgets/nidraquell_loading_indicator.dart';
import '../data/video_models.dart';
import 'video_controller.dart';

/// Phase 9 Guided Relaxation & Hypnosis-Style Video Library.
///
/// Offers 90-day video mapping, English & Hindi metadata, a clear
/// Non-Hypnosis Relaxation filter option, entitlement indicators,
/// resume progress bars, and a prominent wellness disclaimer.
class VideoScreen extends ConsumerStatefulWidget {
  const VideoScreen({super.key});

  @override
  ConsumerState<VideoScreen> createState() => _VideoScreenState();
}

class _VideoScreenState extends ConsumerState<VideoScreen> {
  VideoSessionStyle? _selectedStyle;

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(ref.watch(appLocaleProvider));
    final isHindi = strings.isHindi;
    final libraryAsync = ref.watch(videoLibraryControllerProvider);
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(title: Text(strings.guidedVideosTitle)),
      body: SafeArea(
        child: libraryAsync.when(
          loading: () => Center(
            child: NidraquellLoadingIndicator(label: strings.dashboardLoading),
          ),
          error: (_, _) => Center(
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: NidraquellErrorView(
                title: strings.guidedVideosTitle,
                message: strings.videoLoadErrorMessage,
                onRetry: () =>
                    ref.read(videoLibraryControllerProvider.notifier).refresh(),
              ),
            ),
          ),
          data: (snapshot) {
            final filtered = snapshot.filtered(style: _selectedStyle);

            return RefreshIndicator(
              onRefresh: () =>
                  ref.read(videoLibraryControllerProvider.notifier).refresh(),
              child: ListView(
                padding: const EdgeInsets.all(AppSpacing.md),
                children: [
                  // Wellness Disclaimer Banner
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
                          Icons.health_and_safety_outlined,
                          color: scheme.primary,
                          size: 20,
                        ),
                        const SizedBox(width: AppSpacing.xs),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                strings.videoWellnessDisclaimer,
                                style: textTheme.bodySmall?.copyWith(
                                  color: scheme.onSurface,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                strings.videoTargetDurationLabel,
                                style: textTheme.labelSmall?.copyWith(
                                  color: scheme.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),

                  // Session style filter chips (Non-Hypnosis option always visible)
                  Wrap(
                    spacing: AppSpacing.xs,
                    runSpacing: AppSpacing.xs,
                    children: [
                      ChoiceChip(
                        label: Text(strings.allStylesLabel),
                        selected: _selectedStyle == null,
                        onSelected: (_) =>
                            setState(() => _selectedStyle = null),
                      ),
                      ChoiceChip(
                        label: Text(strings.nonHypnosisFilterLabel),
                        selected:
                            _selectedStyle ==
                            VideoSessionStyle.nonHypnosisRelaxation,
                        onSelected: (_) => setState(
                          () => _selectedStyle =
                              VideoSessionStyle.nonHypnosisRelaxation,
                        ),
                      ),
                      ChoiceChip(
                        label: Text(strings.hypnosisStyleFilterLabel),
                        selected:
                            _selectedStyle == VideoSessionStyle.hypnosisStyle,
                        onSelected: (_) => setState(
                          () =>
                              _selectedStyle = VideoSessionStyle.hypnosisStyle,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.md),

                  if (filtered.isEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: AppSpacing.xl),
                      child: NidraquellEmptyState(
                        icon: Icons.play_circle_outline_rounded,
                        title: strings.videosEmptyTitle,
                        message: strings.videosEmptyMessage,
                      ),
                    )
                  else
                    ...filtered.map(
                      (video) => Padding(
                        padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                        child: _VideoCard(
                          video: video,
                          progress: snapshot.progressFor(video.id),
                          isLocked: !snapshot.canAccessVideo(video),
                          isHindi: isHindi,
                          strings: strings,
                          onTap: () =>
                              context.push(AppRoutes.videoPlayerPath(video.id)),
                        ),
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

class _VideoCard extends StatelessWidget {
  const _VideoCard({
    required this.video,
    required this.progress,
    required this.isLocked,
    required this.isHindi,
    required this.strings,
    required this.onTap,
  });

  final GuidedVideoRecord video;
  final VideoProgressRecord? progress;
  final bool isLocked;
  final bool isHindi;
  final AppStrings strings;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final isCompleted = progress?.completed ?? false;
    final fraction = progress?.fraction ?? 0.0;

    return NidraquellCard(
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Thumbnail / calm branded placeholder
              ClipRRect(
                borderRadius: AppRadius.button,
                child: SizedBox(
                  width: 96,
                  height: 64,
                  child:
                      video.thumbnailUrl != null &&
                          video.thumbnailUrl!.startsWith('https://')
                      ? Image.network(
                          video.thumbnailUrl!,
                          fit: BoxFit.cover,
                          errorBuilder: (_, _, _) =>
                              _ThumbnailPlaceholder(isLocked: isLocked),
                        )
                      : _ThumbnailPlaceholder(isLocked: isLocked),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      video.localizedTitle(isHindi: isHindi),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.titleMedium,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      video.localizedDescription(isHindi: isHindi),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.bodySmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          Wrap(
            spacing: AppSpacing.xs,
            runSpacing: 4,
            children: [
              if (video.dayNumber != null)
                _MetaBadge(
                  label: '${strings.videoDayLabel} ${video.dayNumber}',
                ),
              _MetaBadge(label: video.sessionStyle.label(isHindi: isHindi)),
              _MetaBadge(label: video.formattedDuration),
              if (video.isPremium)
                _MetaBadge(
                  label: isLocked ? 'Premium (Locked)' : 'Premium',
                  highlight: isLocked,
                ),
              if (isCompleted)
                _MetaBadge(label: strings.videoCompletedBadge, highlight: true),
              if (video.isSample) const _MetaBadge(label: 'SAMPLE'),
            ],
          ),
          if (fraction > 0 && !isCompleted) ...[
            const SizedBox(height: AppSpacing.xs),
            LinearProgressIndicator(value: fraction),
          ],
          if (!video.hasMediaForLocale(isHindi: isHindi)) ...[
            const SizedBox(height: AppSpacing.xs),
            Text(
              strings.videoPendingUploadLabel,
              style: textTheme.labelSmall?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _ThumbnailPlaceholder extends StatelessWidget {
  const _ThumbnailPlaceholder({required this.isLocked});
  final bool isLocked;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      color: scheme.surfaceContainerHighest,
      child: Center(
        child: Icon(
          isLocked ? Icons.lock_rounded : Icons.play_circle_fill_rounded,
          color: scheme.primary,
          size: 32,
        ),
      ),
    );
  }
}

class _MetaBadge extends StatelessWidget {
  const _MetaBadge({required this.label, this.highlight = false});
  final String label;
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: highlight
            ? scheme.secondaryContainer
            : scheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        label,
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
          color: highlight
              ? scheme.onSecondaryContainer
              : scheme.onSurfaceVariant,
        ),
      ),
    );
  }
}
