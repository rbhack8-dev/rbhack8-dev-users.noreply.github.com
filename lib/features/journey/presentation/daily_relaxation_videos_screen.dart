import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_spacing.dart';
import '../../../shared/widgets/nidraquell_error_view.dart';
import '../../../shared/widgets/nidraquell_loading_indicator.dart';
import '../data/journey_repository.dart';
import 'widgets/golden_card.dart';

/// Standalone screen for the 5 Daily Relaxation / Breathing Videos
/// (`Video 1` to `Video 5`), completely separate from the 90-Day Course.
class DailyRelaxationVideosScreen extends ConsumerStatefulWidget {
  const DailyRelaxationVideosScreen({super.key});

  @override
  ConsumerState<DailyRelaxationVideosScreen> createState() =>
      _DailyRelaxationVideosScreenState();
}

class _DailyRelaxationVideosScreenState
    extends ConsumerState<DailyRelaxationVideosScreen> {
  int _selectedOrder = 1;

  @override
  Widget build(BuildContext context) {
    final videosAsync = ref.watch(dailyRelaxationVideosProvider);
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Daily Relaxation Video')),
      body: SafeArea(
        child: videosAsync.when(
          loading: () => const Center(child: NidraquellLoadingIndicator()),
          error: (_, _) => Center(
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: NidraquellErrorView(
                title: 'Daily Relaxation Video',
                message: 'Could not load relaxation videos.',
                onRetry: () => ref.invalidate(dailyRelaxationVideosProvider),
              ),
            ),
          ),
          data: (videos) {
            final selected = videos
                .where((v) => v.videoOrder == _selectedOrder)
                .firstOrNull;

            return ListView(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.md,
                AppSpacing.sm,
                AppSpacing.md,
                AppSpacing.xl,
              ),
              children: [
                Text(
                  'Choose any of the 5 standalone breathing sessions below.',
                  style: textTheme.bodyMedium?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: AppSpacing.md),

                // Active Embedded Player
                if (selected != null) ...[
                  EmbeddedWellnessVideoPlayer(
                    videoUrl: selected.videoUrl,
                    title: selected.title,
                    subtitle: selected.description.isNotEmpty
                        ? selected.description
                        : 'Video ready to be uploaded',
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Text(
                    selected.title,
                    style: textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  if (selected.description.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(selected.description, style: textTheme.bodySmall),
                  ],
                  const SizedBox(height: AppSpacing.lg),
                ],

                // Exact 5 buttons: Video 1 to Video 5
                for (var order = 1; order <= 5; order++) ...[
                  Builder(
                    builder: (_) {
                      final item = videos
                          .where((v) => v.videoOrder == order)
                          .firstOrNull;
                      final isSelected = _selectedOrder == order;
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: GoldenBorderCard(
                          strokeWidth: isSelected ? 2.2 : 1.2,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 18,
                            vertical: 14,
                          ),
                          onTap: () => setState(() => _selectedOrder = order),
                          child: Row(
                            children: [
                              CircleAvatar(
                                radius: 18,
                                backgroundColor: isSelected
                                    ? NidraGold.primary
                                    : scheme.surfaceContainerHigh,
                                child: Text(
                                  '$order',
                                  style: TextStyle(
                                    color: isSelected
                                        ? Colors.black
                                        : NidraGold.primary,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Video $order',
                                      style: textTheme.titleSmall?.copyWith(
                                        fontWeight: FontWeight.w700,
                                        color: isSelected
                                            ? NidraGold.primary
                                            : null,
                                      ),
                                    ),
                                    Text(
                                      item?.title ?? 'Breathing Session $order',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: textTheme.bodySmall?.copyWith(
                                        color: scheme.onSurfaceVariant,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Icon(
                                isSelected
                                    ? Icons.play_circle_fill_rounded
                                    : Icons.play_circle_outline_rounded,
                                color: NidraGold.primary,
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ],
              ],
            );
          },
        ),
      ),
    );
  }
}
