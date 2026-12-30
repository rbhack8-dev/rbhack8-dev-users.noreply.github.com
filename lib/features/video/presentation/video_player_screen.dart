import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:video_player/video_player.dart';

import '../../../app/router/app_routes.dart';
import '../../../core/l10n/app_locale_provider.dart';
import '../../../core/l10n/app_strings.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../shared/widgets/nidraquell_button.dart';
import '../../../shared/widgets/nidraquell_card.dart';
import '../../../shared/widgets/nidraquell_empty_state.dart';
import '../../../shared/widgets/nidraquell_error_view.dart';
import '../../../shared/widgets/nidraquell_loading_indicator.dart';
import '../data/video_models.dart';
import 'video_controller.dart';

String _formatDuration(Duration d) {
  final total = d.inSeconds < 0 ? 0 : d.inSeconds;
  final mins = total ~/ 60;
  final secs = total % 60;
  return '$mins:${secs.toString().padLeft(2, '0')}';
}

/// Full guided relaxation & hypnosis-style video player screen with:
/// * Play/pause, scrub, resume playback, and full-screen mode
/// * English / Hindi toggle, WebVTT caption overlay, and transcript panel
/// * Automatic pause & progress persistence on app lifecycle interruptions
/// * Entitlement lock for premium videos
/// * Course completion synchronization
/// * Prominent wellness-not-medical-treatment disclaimer
class VideoPlayerDetailScreen extends ConsumerStatefulWidget {
  const VideoPlayerDetailScreen({required this.videoId, super.key});

  final String videoId;

  @override
  ConsumerState<VideoPlayerDetailScreen> createState() =>
      _VideoPlayerDetailScreenState();
}

class _VideoPlayerDetailScreenState
    extends ConsumerState<VideoPlayerDetailScreen>
    with WidgetsBindingObserver {
  GuidedVideoSessionManager? _session;
  VideoPlaybackState _playback = const VideoPlaybackState();
  bool _isFullScreen = false;
  bool _transcriptExpanded = true;
  bool _initializedForId = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.inactive ||
        state == AppLifecycleState.paused ||
        state == AppLifecycleState.detached) {
      unawaited(_session?.pauseForInterruption());
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    if (_isFullScreen) {
      unawaited(SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge));
      unawaited(
        SystemChrome.setPreferredOrientations(const [
          DeviceOrientation.portraitUp,
        ]),
      );
    }
    unawaited(_session?.dispose());
    super.dispose();
  }

  void _ensureSession(
    GuidedVideoRecord video,
    VideoProgressRecord? progress,
    bool appIsHindi,
  ) {
    if (_initializedForId && _session?.video.id == video.id) return;
    _initializedForId = true;
    final startHindi = progress?.preferredLocale == 'hi' || appIsHindi;
    final resumeSeconds = progress?.lastPositionSeconds ?? 0;

    final manager = GuidedVideoSessionManager(
      ref: ref,
      video: video,
      initialIsHindi: startHindi,
      initialResumeSeconds: resumeSeconds,
      initialCompleted: progress?.completed ?? false,
      onStateChanged: (next) {
        if (mounted) {
          setState(() => _playback = next);
        }
      },
    );
    _session = manager;
    _playback = manager.state;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      unawaited(manager.initialize(isHindi: startHindi));
    });
  }

  Future<void> _toggleFullScreen() async {
    final next = !_isFullScreen;
    setState(() => _isFullScreen = next);
    if (next) {
      await SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
      await SystemChrome.setPreferredOrientations(const [
        DeviceOrientation.landscapeLeft,
        DeviceOrientation.landscapeRight,
      ]);
    } else {
      await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
      await SystemChrome.setPreferredOrientations(const [
        DeviceOrientation.portraitUp,
      ]);
    }
  }

  @override
  Widget build(BuildContext context) {
    final appStrings = AppStrings.of(ref.watch(appLocaleProvider));
    final appIsHindi = appStrings.isHindi;
    final libraryAsync = ref.watch(videoLibraryControllerProvider);
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return PopScope(
      canPop: !_isFullScreen,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && _isFullScreen) {
          unawaited(_toggleFullScreen());
        }
      },
      child: Scaffold(
        appBar: _isFullScreen
            ? null
            : AppBar(title: Text(appStrings.videoPlayerTitle)),
        body: libraryAsync.when(
          loading: () => Center(
            child: NidraquellLoadingIndicator(label: appStrings.dashboardLoading),
          ),
          error: (_, _) => Center(
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: NidraquellErrorView(
                title: appStrings.guidedVideosTitle,
                message: appStrings.videoLoadErrorMessage,
                onRetry: () =>
                    ref.read(videoLibraryControllerProvider.notifier).refresh(),
              ),
            ),
          ),
          data: (snapshot) {
            final idx = snapshot.videos.indexWhere(
              (v) => v.id == widget.videoId,
            );
            if (idx < 0) {
              return Center(
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  child: NidraquellEmptyState(
                    icon: Icons.videocam_off_rounded,
                    title: appStrings.videosEmptyTitle,
                    message: appStrings.videosEmptyMessage,
                    actionLabel: appStrings.videoBackToLibrary,
                    onAction: () => context.go(AppRoutes.video),
                  ),
                ),
              );
            }

            final video = snapshot.videos[idx];
            final progress = snapshot.progressFor(video.id);
            final canAccess = snapshot.canAccessVideo(video);
            _ensureSession(video, progress, appIsHindi);

            final activeHindi = _playback.isHindi;
            final cues = video.parsedCaptions(isHindi: activeHindi);
            final activeCue = _playback.captionsEnabled
                ? cues
                      .where((c) => c.contains(_playback.position))
                      .cast<VideoCaptionCue?>()
                      .firstWhere((_) => true, orElse: () => null)
                : null;

            final playerSurface = _VideoStage(
              video: video,
              playback: _playback,
              controller: _session?.controller,
              canAccess: canAccess,
              isFullScreen: _isFullScreen,
              activeCue: activeCue,
              strings: appStrings,
              onTogglePlay: () => _session?.togglePlayPause(),
              onToggleCaptions: () => _session?.toggleCaptions(),
              onToggleFullScreen: _toggleFullScreen,
              onSeek: (target) => _session?.seekTo(target),
              onUnlockPremium: () => context.push(AppRoutes.subscriptions),
            );

            if (_isFullScreen) {
              return ColoredBox(
                color: Colors.black,
                child: SafeArea(child: Center(child: playerSurface)),
              );
            }

            final hasResume =
                (progress?.lastPositionSeconds ?? 0) > 0 &&
                !(progress?.completed ?? false);

            return SafeArea(
              child: ListView(
                padding: const EdgeInsets.all(AppSpacing.md),
                children: [
                  playerSurface,
                  const SizedBox(height: AppSpacing.md),

                  // Wellness Disclaimer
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
                          Icons.info_outline_rounded,
                          size: 18,
                          color: scheme.primary,
                        ),
                        const SizedBox(width: AppSpacing.xs),
                        Expanded(
                          child: Text(
                            appStrings.videoWellnessDisclaimer,
                            style: textTheme.bodySmall?.copyWith(
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),

                  // Title, Day, Style, Sample & Completed chips
                  Wrap(
                    spacing: AppSpacing.xs,
                    runSpacing: AppSpacing.xs,
                    children: [
                      if (video.dayNumber != null)
                        Chip(
                          label: Text(
                            '${appStrings.videoDayLabel} ${video.dayNumber}',
                          ),
                          visualDensity: VisualDensity.compact,
                        ),
                      Chip(
                        label: Text(
                          video.sessionStyle.label(isHindi: activeHindi),
                        ),
                        visualDensity: VisualDensity.compact,
                      ),
                      Chip(
                        label: Text(video.formattedDuration),
                        visualDensity: VisualDensity.compact,
                      ),
                      if (video.isSample)
                        Chip(
                          label: const Text('SAMPLE'),
                          backgroundColor: scheme.secondaryContainer,
                          visualDensity: VisualDensity.compact,
                        ),
                      if (_playback.isCompleted)
                        Chip(
                          avatar: const Icon(
                            Icons.check_circle_rounded,
                            size: 16,
                          ),
                          label: Text(appStrings.videoCompletedLabel),
                          visualDensity: VisualDensity.compact,
                        ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    video.localizedTitle(isHindi: activeHindi),
                    style: textTheme.headlineSmall,
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    video.localizedDescription(isHindi: activeHindi),
                    style: textTheme.bodyMedium?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),

                  // Language Switcher (EN / HI)
                  Wrap(
                    spacing: AppSpacing.xs,
                    children: [
                      ChoiceChip(
                        label: Text(appStrings.videoLanguageEnglish),
                        selected: !activeHindi,
                        onSelected: (_) => _session?.switchLocale(false),
                      ),
                      ChoiceChip(
                        label: Text(appStrings.videoLanguageHindi),
                        selected: activeHindi,
                        onSelected: (_) => _session?.switchLocale(true),
                      ),
                    ],
                  ),

                  if (hasResume) ...[
                    const SizedBox(height: AppSpacing.sm),
                    Text(
                      '${appStrings.resumeFromLabel} '
                      '${_formatDuration(Duration(seconds: progress!.lastPositionSeconds))}',
                      style: textTheme.labelMedium?.copyWith(
                        color: scheme.primary,
                      ),
                    ),
                  ],

                  const SizedBox(height: AppSpacing.md),

                  // Complete & Course Sync Button
                  NidraquellButton(
                    label: _playback.isCompleted
                        ? appStrings.videoCompletedLabel
                        : appStrings.markVideoCompleteBtn,
                    icon: _playback.isCompleted
                        ? Icons.check_circle_rounded
                        : Icons.task_alt_rounded,
                    onPressed: () async {
                      if (!snapshot.isAuthenticated) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(appStrings.signInToSaveVideoProgress),
                          ),
                        );
                        return;
                      }
                      final saved =
                          await _session?.persistProgress(
                            forceComplete: true,
                          ) ??
                          false;
                      if (saved && context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(appStrings.videoSyncedWithCourse),
                          ),
                        );
                      }
                    },
                  ),
                  const SizedBox(height: AppSpacing.md),

                  // Transcript Card
                  NidraquellCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        InkWell(
                          onTap: () => setState(
                            () => _transcriptExpanded = !_transcriptExpanded,
                          ),
                          child: Row(
                            children: [
                              Icon(
                                Icons.subtitles_outlined,
                                color: scheme.primary,
                              ),
                              const SizedBox(width: AppSpacing.xs),
                              Expanded(
                                child: Text(
                                  appStrings.transcriptHeading,
                                  style: textTheme.titleMedium,
                                ),
                              ),
                              Icon(
                                _transcriptExpanded
                                    ? Icons.expand_less_rounded
                                    : Icons.expand_more_rounded,
                              ),
                            ],
                          ),
                        ),
                        if (_transcriptExpanded) ...[
                          const SizedBox(height: AppSpacing.sm),
                          Text(
                            video.localizedTranscript(isHindi: activeHindi),
                            style: textTheme.bodyMedium?.copyWith(
                              color: scheme.onSurfaceVariant,
                              height: 1.5,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),

                  if (video.licenseName.isNotEmpty) ...[
                    const SizedBox(height: AppSpacing.md),
                    NidraquellCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            appStrings.licenseLabel,
                            style: textTheme.titleSmall,
                          ),
                          const SizedBox(height: AppSpacing.xs),
                          Text(
                            video.licenseName,
                            style: textTheme.bodySmall?.copyWith(
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                          if (video.attributionText.isNotEmpty) ...[
                            const SizedBox(height: 4),
                            Text(
                              video.attributionText,
                              style: textTheme.bodySmall?.copyWith(
                                color: scheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

class _VideoStage extends StatelessWidget {
  const _VideoStage({
    required this.video,
    required this.playback,
    required this.controller,
    required this.canAccess,
    required this.isFullScreen,
    required this.activeCue,
    required this.strings,
    required this.onTogglePlay,
    required this.onToggleCaptions,
    required this.onToggleFullScreen,
    required this.onSeek,
    required this.onUnlockPremium,
  });

  final GuidedVideoRecord video;
  final VideoPlaybackState playback;
  final VideoPlayerController? controller;
  final bool canAccess;
  final bool isFullScreen;
  final VideoCaptionCue? activeCue;
  final AppStrings strings;
  final VoidCallback onTogglePlay;
  final VoidCallback onToggleCaptions;
  final VoidCallback onToggleFullScreen;
  final ValueChanged<Duration> onSeek;
  final VoidCallback onUnlockPremium;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final durMs = playback.duration.inMilliseconds <= 0
        ? 1
        : playback.duration.inMilliseconds;
    final posMs = playback.position.inMilliseconds.clamp(0, durMs);

    return ClipRRect(
      borderRadius: isFullScreen ? BorderRadius.zero : AppRadius.card,
      child: AspectRatio(
        aspectRatio: 16 / 9,
        child: Container(
          color: Colors.black,
          child: Stack(
            fit: StackFit.expand,
            children: [
              // Video surface or calm thumbnail/placeholder
              if (!canAccess || playback.isEntitlementLocked)
                _CenteredNotice(
                  icon: Icons.lock_rounded,
                  title: strings.videoPremiumLockedTitle,
                  message: strings.videoPremiumLockedMessage,
                  actionLabel: strings.unlockPremiumBtn,
                  onAction: onUnlockPremium,
                )
              else if (playback.isReady && controller != null)
                FittedBox(
                  fit: BoxFit.cover,
                  child: SizedBox(
                    width: controller!.value.size.width,
                    height: controller!.value.size.height,
                    child: VideoPlayer(controller!),
                  ),
                )
              else if (playback.isInitializing)
                const Center(child: CircularProgressIndicator())
              else if (playback.isMediaPending)
                _CenteredNotice(
                  icon: Icons.video_library_outlined,
                  title: video.localizedTitle(isHindi: playback.isHindi),
                  message: strings.videoPendingUploadLabel,
                )
              else
                _CenteredNotice(
                  icon: Icons.play_circle_outline_rounded,
                  title: video.localizedTitle(isHindi: playback.isHindi),
                  message:
                      playback.errorMessage ?? strings.videoPendingUploadLabel,
                ),

              // Active WebVTT caption overlay
              if (activeCue != null && canAccess)
                Positioned(
                  left: 16,
                  right: 16,
                  bottom: 58,
                  child: Center(
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.72),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        activeCue!.text,
                        textAlign: TextAlign.center,
                        style: textTheme.bodySmall?.copyWith(
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                ),

              // Bottom player controls bar
              if (canAccess && !playback.isEntitlementLocked)
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 0,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    color: Colors.black.withValues(alpha: 0.65),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Row(
                          children: [
                            IconButton(
                              tooltip: playback.isPlaying
                                  ? strings.pauseLabel
                                  : strings.playLabel,
                              icon: Icon(
                                playback.isPlaying
                                    ? Icons.pause_rounded
                                    : Icons.play_arrow_rounded,
                                color: Colors.white,
                              ),
                              onPressed: playback.isReady ? onTogglePlay : null,
                            ),
                            Text(
                              _formatDuration(playback.position),
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 12,
                              ),
                            ),
                            Expanded(
                              child: SliderTheme(
                                data: SliderTheme.of(context).copyWith(
                                  thumbShape: const RoundSliderThumbShape(
                                    enabledThumbRadius: 6,
                                  ),
                                  overlayShape: const RoundSliderOverlayShape(
                                    overlayRadius: 12,
                                  ),
                                ),
                                child: Slider(
                                  value: posMs.toDouble(),
                                  max: durMs.toDouble(),
                                  activeColor: scheme.primary,
                                  onChanged: (v) =>
                                      onSeek(Duration(milliseconds: v.round())),
                                ),
                              ),
                            ),
                            Text(
                              _formatDuration(playback.duration),
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 12,
                              ),
                            ),
                            IconButton(
                              tooltip: strings.captionsLabel,
                              icon: Icon(
                                playback.captionsEnabled
                                    ? Icons.closed_caption_rounded
                                    : Icons.closed_caption_off_rounded,
                                color: playback.captionsEnabled
                                    ? scheme.primary
                                    : Colors.white70,
                              ),
                              onPressed: onToggleCaptions,
                            ),
                            IconButton(
                              tooltip: isFullScreen
                                  ? strings.exitFullScreenLabel
                                  : strings.fullScreenLabel,
                              icon: Icon(
                                isFullScreen
                                    ? Icons.fullscreen_exit_rounded
                                    : Icons.fullscreen_rounded,
                                color: Colors.white,
                              ),
                              onPressed: onToggleFullScreen,
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CenteredNotice extends StatelessWidget {
  const _CenteredNotice({
    required this.icon,
    required this.title,
    required this.message,
    this.actionLabel,
    this.onAction,
  });

  final IconData icon;
  final String title;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, color: Colors.white70, size: 36),
          const SizedBox(height: AppSpacing.xs),
          Text(
            title,
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            message,
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(color: Colors.white70, fontSize: 12),
          ),
          if (actionLabel != null && onAction != null) ...[
            const SizedBox(height: AppSpacing.sm),
            FilledButton(onPressed: onAction, child: Text(actionLabel!)),
          ],
        ],
      ),
    );
  }
}
