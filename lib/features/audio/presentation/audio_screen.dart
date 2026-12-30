import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/l10n/app_locale_provider.dart';
import '../../../core/l10n/app_strings.dart';
import '../../../core/responsive/responsive_layout.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../shared/widgets/nidraquell_card.dart';
import '../../../shared/widgets/nidraquell_empty_state.dart';
import '../../../shared/widgets/nidraquell_error_view.dart';
import '../../../shared/widgets/nidraquell_loading_indicator.dart';
import '../../../shared/widgets/nidraquell_section_header.dart';
import '../../../shared/widgets/nidraquell_text_field.dart';
import '../../course/presentation/widgets/course_badges.dart';
import '../data/audio_models.dart';
import 'audio_player_controller.dart';

/// Phase 8 Premium Sleep Sound Library & Audio Player.
class AudioScreen extends ConsumerStatefulWidget {
  const AudioScreen({super.key});

  @override
  ConsumerState<AudioScreen> createState() => _AudioScreenState();
}

class _AudioScreenState extends ConsumerState<AudioScreen> {
  String? _selectedCategory; // null = All

  String _formatDuration(Duration d) {
    final hours = d.inHours;
    final mins = d.inMinutes.remainder(60).toString().padLeft(2, '0');
    final secs = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    return hours > 0 ? '$hours:$mins:$secs' : '$mins:$secs';
  }

  Future<void> _showCreatePlaylistDialog(AppStrings strings) async {
    final controller = TextEditingController();
    final name = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(strings.newPlaylistBtn),
        content: NidraquellTextField(
          label: strings.playlistNameLabel,
          controller: controller,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: Text(strings.cancel),
          ),
          FilledButton(
            onPressed: () {
              final trimmed = controller.text.trim();
              if (trimmed.isEmpty) return;
              Navigator.of(dialogContext).pop(trimmed);
            },
            child: Text(strings.createLabel),
          ),
        ],
      ),
    );
    if (name == null || !mounted) return;
    final ok = await ref
        .read(audioLibraryProvider.notifier)
        .createPlaylist(name);
    if (!ok && mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(strings.signInToSaveAction)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(ref.watch(appLocaleProvider));
    final libraryAsync = ref.watch(audioLibraryProvider);
    final playback = ref.watch(audioPlayerControllerProvider);
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(title: Text(strings.soundLibraryTitle)),
      body: SafeArea(
        child: libraryAsync.when(
          loading: () => Center(
            child: NidraquellLoadingIndicator(label: strings.dashboardLoading),
          ),
          error: (_, _) => Center(
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: NidraquellErrorView(
                title: strings.dashboardErrorTitle,
                message: strings.dashboardErrorMessage,
                onRetry: () =>
                    ref.read(audioLibraryProvider.notifier).refresh(),
              ),
            ),
          ),
          data: (snapshot) {
            if (!snapshot.isConfigured) {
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

            final filteredTracks = _selectedCategory == null
                ? snapshot.tracks
                : snapshot.tracks
                      .where((t) => t.category == _selectedCategory)
                      .toList(growable: false);

            return Column(
              children: [
                Expanded(
                  child: RefreshIndicator(
                    onRefresh: () =>
                        ref.read(audioLibraryProvider.notifier).refresh(),
                    child: SingleChildScrollView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      child: ResponsiveContentContainer(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            // 11 Category Filter Chips
                            SizedBox(
                              height: 44,
                              child: ListView(
                                scrollDirection: Axis.horizontal,
                                children: [
                                  Padding(
                                    padding: const EdgeInsets.only(right: 8),
                                    child: ChoiceChip(
                                      label: Text(strings.allCategoriesLabel),
                                      selected: _selectedCategory == null,
                                      onSelected: (_) => setState(
                                        () => _selectedCategory = null,
                                      ),
                                    ),
                                  ),
                                  for (final cat in AudioCategory.values)
                                    Padding(
                                      padding: const EdgeInsets.only(right: 8),
                                      child: ChoiceChip(
                                        label: Text(cat.label(strings.isHindi)),
                                        selected:
                                            _selectedCategory == cat.dbValue,
                                        onSelected: (_) => setState(
                                          () => _selectedCategory = cat.dbValue,
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                            ),
                            const SizedBox(height: AppSpacing.lg),

                            // Tracks list
                            if (filteredTracks.isEmpty)
                              NidraquellEmptyState(
                                icon: Icons.graphic_eq_outlined,
                                title: strings.soundsEmptyTitle,
                                message: strings.soundsEmptyMessage,
                              )
                            else
                              for (final track in filteredTracks) ...[
                                _AudioTrackCard(
                                  track: track,
                                  isActive:
                                      playback.activeTrack?.id == track.id,
                                  isPlaying:
                                      playback.activeTrack?.id == track.id &&
                                      playback.isPlaying,
                                  isFavourite: snapshot.favouriteTrackIds
                                      .contains(track.id),
                                  canDownloadOffline: snapshot
                                      .canDownloadOffline(track),
                                  strings: strings,
                                  onPlay: () => ref
                                      .read(
                                        audioPlayerControllerProvider.notifier,
                                      )
                                      .playTrack(track),
                                  onToggleFav: () async {
                                    final ok = await ref
                                        .read(audioLibraryProvider.notifier)
                                        .toggleFavourite(track.id);
                                    if (!ok && context.mounted) {
                                      ScaffoldMessenger.of(context)
                                          .showSnackBar(
                                            SnackBar(
                                              content: Text(
                                                strings.signInToSaveAction,
                                              ),
                                            ),
                                          );
                                    }
                                  },
                                  onOfflineTap: () {
                                    final msg =
                                        snapshot.canDownloadOffline(track)
                                        ? strings.offlineAvailableLabel
                                        : strings.offlineSubscriberOnly;
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(content: Text(msg)),
                                    );
                                  },
                                ),
                                const SizedBox(height: AppSpacing.sm),
                              ],

                            const SizedBox(height: AppSpacing.lg),

                            // Playlists Section
                            NidraquellSectionHeader(
                              title: strings.playlistsHeading,
                              trailing: TextButton.icon(
                                onPressed: () =>
                                    _showCreatePlaylistDialog(strings),
                                icon: const Icon(Icons.add_rounded, size: 18),
                                label: Text(strings.newPlaylistBtn),
                              ),
                            ),
                            const SizedBox(height: AppSpacing.xs),
                            if (snapshot.playlists.isEmpty)
                              NidraquellCard(
                                child: Text(
                                  snapshot.isAuthenticated
                                      ? strings.noContentSection
                                      : strings.signInToSaveAction,
                                  style: textTheme.bodySmall,
                                ),
                              )
                            else
                              for (final pl in snapshot.playlists) ...[
                                NidraquellCard(
                                  child: Row(
                                    children: [
                                      ExcludeSemantics(
                                        child: Icon(
                                          Icons.queue_music_rounded,
                                          color: scheme.primary,
                                        ),
                                      ),
                                      const SizedBox(width: AppSpacing.sm),
                                      Expanded(
                                        child: Text(
                                          pl.name,
                                          style: textTheme.titleSmall,
                                        ),
                                      ),
                                      Text(
                                        '${pl.trackIds.length}',
                                        style: textTheme.labelMedium,
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(height: AppSpacing.xs),
                              ],

                            if (snapshot.recentlyPlayedTrackIds.isNotEmpty) ...[
                              const SizedBox(height: AppSpacing.lg),
                              NidraquellSectionHeader(
                                title: strings.recentlyPlayedHeading,
                              ),
                              const SizedBox(height: AppSpacing.xs),
                              for (final rid in snapshot.recentlyPlayedTrackIds)
                                if (snapshot.tracks.any(
                                  (t) => t.id == rid,
                                )) ...[
                                  Builder(
                                    builder: (context) {
                                      final t = snapshot.tracks.firstWhere(
                                        (x) => x.id == rid,
                                      );
                                      return ListTile(
                                        contentPadding: EdgeInsets.zero,
                                        leading: const ExcludeSemantics(
                                          child: Icon(Icons.history_rounded),
                                        ),
                                        title: Text(
                                          t.localizedTitle(strings.isHindi),
                                        ),
                                        onTap: () => ref
                                            .read(
                                              audioPlayerControllerProvider
                                                  .notifier,
                                            )
                                            .playTrack(t),
                                      );
                                    },
                                  ),
                                ],
                            ],
                            const SizedBox(height: AppSpacing.xl),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),

                // Premium Mini/Active Player Dock
                if (playback.activeTrack != null)
                  _PlayerDock(
                    playback: playback,
                    strings: strings,
                    formatDuration: _formatDuration,
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _AudioTrackCard extends StatelessWidget {
  const _AudioTrackCard({
    required this.track,
    required this.isActive,
    required this.isPlaying,
    required this.isFavourite,
    required this.canDownloadOffline,
    required this.strings,
    required this.onPlay,
    required this.onToggleFav,
    required this.onOfflineTap,
  });

  final AudioTrackRecord track;
  final bool isActive;
  final bool isPlaying;
  final bool isFavourite;
  final bool canDownloadOffline;
  final AppStrings strings;
  final VoidCallback onPlay;
  final VoidCallback onToggleFav;
  final VoidCallback onOfflineTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final categoryLabel =
        AudioCategory.tryParse(track.category)?.label(strings.isHindi) ??
        track.category;

    return NidraquellCard(
      variant: isActive
          ? NidraquellCardVariant.elevated
          : NidraquellCardVariant.surface,
      onTap: onPlay,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: AppSpacing.xs,
            runSpacing: 4,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                categoryLabel,
                style: textTheme.labelSmall?.copyWith(color: scheme.secondary),
              ),
              if (track.isSample)
                SampleContentBadge(label: strings.sampleBadge),
              if (track.meetsFullLengthStandard)
                SampleContentBadge(label: strings.fullLengthBadge),
            ],
          ),
          const SizedBox(height: AppSpacing.xxs),
          Row(
            children: [
              Expanded(
                child: Text(
                  track.localizedTitle(strings.isHindi),
                  style: textTheme.titleMedium,
                ),
              ),
              IconButton(
                tooltip: strings.favouriteLabel,
                icon: Icon(
                  isFavourite
                      ? Icons.favorite_rounded
                      : Icons.favorite_border_rounded,
                  color: isFavourite
                      ? scheme.secondary
                      : scheme.onSurfaceVariant,
                ),
                onPressed: onToggleFav,
              ),
              IconButton(
                tooltip: canDownloadOffline
                    ? strings.offlineAvailableLabel
                    : strings.offlineSubscriberOnly,
                icon: Icon(
                  canDownloadOffline
                      ? Icons.offline_pin_rounded
                      : Icons.download_for_offline_outlined,
                ),
                onPressed: onOfflineTap,
              ),
              IconButton(
                tooltip: isPlaying ? strings.pauseLabel : strings.playLabel,
                icon: Icon(
                  isPlaying
                      ? Icons.pause_circle_filled_rounded
                      : Icons.play_circle_fill_rounded,
                  color: scheme.secondary,
                  size: 32,
                ),
                onPressed: onPlay,
              ),
            ],
          ),
          if (track.localizedDescription(strings.isHindi).isNotEmpty) ...[
            Text(
              track.localizedDescription(strings.isHindi),
              style: textTheme.bodySmall,
            ),
            const SizedBox(height: AppSpacing.xxs),
          ],
          if (!track.hasSecurePlayableUrl)
            Text(
              strings.assetPendingLabel,
              style: textTheme.labelSmall?.copyWith(color: scheme.primary),
            ),
          if (track.licenseName.isNotEmpty)
            Text(
              '${strings.licenseLabel}: ${track.licenseName}',
              style: textTheme.labelSmall?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            ),
        ],
      ),
    );
  }
}

class _PlayerDock extends ConsumerWidget {
  const _PlayerDock({
    required this.playback,
    required this.strings,
    required this.formatDuration,
  });

  final AudioPlaybackState playback;
  final AppStrings strings;
  final String Function(Duration) formatDuration;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final track = playback.activeTrack!;
    final controller = ref.read(audioPlayerControllerProvider.notifier);
    final maxMs = playback.duration.inMilliseconds.toDouble();
    final curMs = playback.position.inMilliseconds
        .clamp(0, playback.duration.inMilliseconds)
        .toDouble();

    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHigh,
        border: Border(top: BorderSide(color: scheme.outline)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      track.localizedTitle(strings.isHindi),
                      style: textTheme.titleSmall,
                      overflow: TextOverflow.ellipsis,
                    ),
                    if (playback.fadeOutActive)
                      Text(
                        strings.fadeOutActiveLabel,
                        style: textTheme.labelSmall?.copyWith(
                          color: scheme.secondary,
                        ),
                      )
                    else if (playback.errorMessage != null)
                      Text(
                        playback.errorMessage!,
                        style: textTheme.labelSmall?.copyWith(
                          color: scheme.error,
                        ),
                      ),
                  ],
                ),
              ),
              IconButton(
                tooltip: strings.repeatLabel,
                icon: Icon(
                  Icons.repeat_one_rounded,
                  color: playback.repeatEnabled
                      ? scheme.secondary
                      : scheme.onSurfaceVariant,
                ),
                onPressed: controller.toggleRepeat,
              ),
              PopupMenuButton<int>(
                tooltip: strings.sleepTimerLabel,
                icon: Icon(
                  Icons.bedtime_outlined,
                  color: playback.sleepTimerMinutes != null
                      ? scheme.secondary
                      : scheme.onSurfaceVariant,
                ),
                onSelected: (mins) =>
                    controller.setSleepTimer(mins == 0 ? null : mins),
                itemBuilder: (_) => [
                  PopupMenuItem(value: 0, child: Text(strings.timerOffLabel)),
                  const PopupMenuItem(value: 15, child: Text('15 min')),
                  const PopupMenuItem(value: 30, child: Text('30 min')),
                  const PopupMenuItem(value: 45, child: Text('45 min')),
                  const PopupMenuItem(value: 60, child: Text('60 min')),
                  const PopupMenuItem(value: 90, child: Text('90 min')),
                ],
              ),
              IconButton(
                tooltip: playback.isPlaying
                    ? strings.pauseLabel
                    : strings.playLabel,
                icon: Icon(
                  playback.isPlaying
                      ? Icons.pause_circle_filled_rounded
                      : Icons.play_circle_fill_rounded,
                  color: scheme.secondary,
                  size: 36,
                ),
                onPressed: controller.togglePlayPause,
              ),
            ],
          ),
          if (maxMs > 0)
            Slider(
              value: curMs,
              max: maxMs,
              onChanged: (v) =>
                  controller.seek(Duration(milliseconds: v.round())),
            ),
          if (playback.sleepTimerRemaining != null)
            Text(
              '${strings.sleepTimerLabel}: ${formatDuration(playback.sleepTimerRemaining!)}',
              style: textTheme.labelSmall?.copyWith(color: scheme.secondary),
              textAlign: TextAlign.right,
            ),
        ],
      ),
    );
  }
}
