import 'package:audio_session/audio_session.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:just_audio/just_audio.dart';

import '../../../app/router/app_routes.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../shared/widgets/nidraquell_error_view.dart';
import '../../../shared/widgets/nidraquell_loading_indicator.dart';
import '../../profile/presentation/profile_controller.dart';
import '../data/journey_models.dart';
import '../data/journey_repository.dart';
import 'widgets/golden_card.dart';

/// Selectable Sleeping Sounds catalog backed by `public.sleeping_sounds`.
class SleepingSoundsScreen extends ConsumerStatefulWidget {
  const SleepingSoundsScreen({super.key});

  @override
  ConsumerState<SleepingSoundsScreen> createState() =>
      _SleepingSoundsScreenState();
}

class _SleepingSoundsScreenState extends ConsumerState<SleepingSoundsScreen> {
  AudioPlayer? _player;
  String? _playingId;
  bool _isPlaying = false;

  @override
  void dispose() {
    _player?.dispose();
    super.dispose();
  }

  Future<void> _toggleTrack(SleepingSoundRecord track, bool isLocked) async {
    if (isLocked) {
      context.push(AppRoutes.subscriptions);
      return;
    }
    if (track.audioUrl.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('${track.title} audio is ready to be uploaded.'),
        ),
      );
      return;
    }

    try {
      final player = _player ??= AudioPlayer();
      if (_playingId == track.id && _isPlaying) {
        await player.pause();
        if (mounted) setState(() => _isPlaying = false);
        return;
      }
      final session = await AudioSession.instance;
      await session.configure(const AudioSessionConfiguration.music());
      if (_playingId != track.id) {
        await player.setUrl(track.audioUrl);
        await player.setLoopMode(LoopMode.one);
      }
      setState(() {
        _playingId = track.id;
        _isPlaying = true;
      });
      await player.play();
    } catch (_) {
      if (mounted) {
        setState(() => _isPlaying = false);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not play sound right now.')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final soundsAsync = ref.watch(sleepingSoundsProvider);
    final profile = ref.watch(profileControllerProvider).profile;
    final hasFullAccess =
        (profile?.isAdmin ?? false) || (profile?.hasPaidPlan ?? false);
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Sleeping Sounds')),
      body: SafeArea(
        child: soundsAsync.when(
          loading: () => const Center(child: NidraquellLoadingIndicator()),
          error: (_, _) => Center(
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: NidraquellErrorView(
                title: 'Sleeping Sounds',
                message: 'Could not load sleeping sounds.',
                onRetry: () => ref.invalidate(sleepingSoundsProvider),
              ),
            ),
          ),
          data: (sounds) => ListView.separated(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.md,
              AppSpacing.sm,
              AppSpacing.md,
              AppSpacing.xl,
            ),
            itemCount: sounds.length,
            separatorBuilder: (_, _) => const SizedBox(height: 12),
            itemBuilder: (_, idx) {
              final track = sounds[idx];
              final isLocked = !hasFullAccess && !track.isFreeTrial;
              final active = _playingId == track.id && _isPlaying;

              return GoldenBorderCard(
                strokeWidth: active ? 2.2 : 1.3,
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 14,
                ),
                onTap: () => _toggleTrack(track, isLocked),
                child: Row(
                  children: [
                    CircleAvatar(
                      radius: 22,
                      backgroundColor: scheme.surfaceContainerHigh,
                      child: Icon(
                        isLocked
                            ? Icons.lock_outline_rounded
                            : active
                            ? Icons.graphic_eq_rounded
                            : Icons.music_note_rounded,
                        color: NidraGold.primary,
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            track.title,
                            style: textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '${track.category} • ${(track.durationSeconds / 60).round()} min'
                            '${isLocked ? ' • Paid' : ''}',
                            style: textTheme.bodySmall?.copyWith(
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Icon(
                      isLocked
                          ? Icons.lock_rounded
                          : active
                          ? Icons.pause_circle_filled_rounded
                          : Icons.play_circle_fill_rounded,
                      color: NidraGold.primary,
                      size: 30,
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}
