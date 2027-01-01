import 'package:audio_session/audio_session.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:just_audio/just_audio.dart';

import '../../../app/router/app_routes.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../shared/widgets/nidraquell_button.dart';
import '../../../shared/widgets/nidraquell_loading_indicator.dart';
import '../../profile/presentation/profile_controller.dart';
import '../../sleep_diary/presentation/sleep_diary_controller.dart';
import '../data/journey_models.dart';
import '../data/journey_repository.dart';
import 'widgets/golden_card.dart';

/// Inside each Journey Day (Day 1 → Day 90) in exact vertical order:
/// 1. Tradition Techniques (video)
/// 2. Daily Relaxation (video)
/// 3. Sleeping Sound (selectable audio player)
/// 4. Hypnosis Video (video)
/// 5. Daily Supplements & Nutrition (Breakfast, Lunch, Dinner, Supplement)
/// 6. `Complete Day X` button (with Milestone Celebration on Day 30, 60, 90)
class JourneyDayDetailScreen extends ConsumerStatefulWidget {
  const JourneyDayDetailScreen({required this.dayNumber, super.key});

  final int dayNumber;

  @override
  ConsumerState<JourneyDayDetailScreen> createState() =>
      _JourneyDayDetailScreenState();
}

class _JourneyDayDetailScreenState
    extends ConsumerState<JourneyDayDetailScreen> {
  AudioPlayer? _audioPlayer;
  SleepingSoundRecord? _selectedSound;
  bool _isPlayingSound = false;
  bool _isCompleting = false;

  @override
  void dispose() {
    _audioPlayer?.dispose();
    super.dispose();
  }

  Future<void> _toggleSound(SleepingSoundRecord sound) async {
    final url = sound.audioUrl.trim();
    if (url.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('${sound.title} audio is ready to be uploaded.'),
        ),
      );
      return;
    }

    try {
      final player = _audioPlayer ??= AudioPlayer();
      if (_selectedSound?.id == sound.id && _isPlayingSound) {
        await player.pause();
        if (mounted) setState(() => _isPlayingSound = false);
        return;
      }

      final session = await AudioSession.instance;
      await session.configure(const AudioSessionConfiguration.music());
      if (_selectedSound?.id != sound.id) {
        await player.setUrl(url);
        await player.setLoopMode(LoopMode.one);
      }
      setState(() {
        _selectedSound = sound;
        _isPlayingSound = true;
      });
      await player.play();
    } catch (_) {
      if (mounted) {
        setState(() => _isPlayingSound = false);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not play audio right now.')),
        );
      }
    }
  }

  Future<void> _showMilestoneDialog(int day) async {
    final milestoneText = switch (day) {
      30 =>
        '1 Month Milestone Complete! You have built a powerful sleep habit.',
      60 => '2 Months Milestone Complete! Your restorative rhythm is strong.',
      90 => 'Full 90-Day Journey Complete! Deep restorative rest is now yours.',
      _ => 'Day $day Complete!',
    };
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => Dialog(
        backgroundColor: Colors.transparent,
        child: TweenAnimationBuilder<double>(
          tween: Tween(begin: 0.75, end: 1.0),
          duration: const Duration(milliseconds: 350),
          curve: Curves.elasticOut,
          builder: (_, scale, child) =>
              Transform.scale(scale: scale, child: child),
          child: GoldenBorderCard(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.emoji_events_rounded,
                  size: 64,
                  color: NidraGold.primary,
                ),
                const SizedBox(height: 12),
                Text(
                  'Congratulations!',
                  style: Theme.of(ctx).textTheme.headlineSmall?.copyWith(
                    color: NidraGold.primary,
                    fontWeight: FontWeight.w700,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 8),
                Text(
                  milestoneText,
                  textAlign: TextAlign.center,
                  style: Theme.of(ctx).textTheme.bodyMedium,
                ),
                const SizedBox(height: 20),
                NidraquellButton(
                  label: 'Continue',
                  variant: NidraquellButtonVariant.gold,
                  fullWidth: true,
                  onPressed: () => Navigator.of(ctx).pop(),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _completeDay() async {
    setState(() => _isCompleting = true);
    try {
      await ref
          .read(journeyRepositoryProvider)
          .completeDay(dayNumber: widget.dayNumber);
      ref.invalidate(journeySnapshotProvider);
      ref.invalidate(sleepDiaryControllerProvider);
      if (!mounted) return;

      if (widget.dayNumber == 30 ||
          widget.dayNumber == 60 ||
          widget.dayNumber == 90) {
        await _showMilestoneDialog(widget.dayNumber);
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              widget.dayNumber < 90
                  ? 'Day ${widget.dayNumber} completed! Day ${widget.dayNumber + 1} unlocked.'
                  : 'Day 90 completed!',
            ),
          ),
        );
      }
      if (mounted) context.pop();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not save completion: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isCompleting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final snapshotAsync = ref.watch(journeySnapshotProvider);
    final nutritionAsync = ref.watch(dayNutritionProvider(widget.dayNumber));
    final profile = ref.watch(profileControllerProvider).profile;
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    final isAdmin = profile?.isAdmin ?? false;
    final hasPaidPlan = profile?.hasPaidPlan ?? false;
    final trialLocked = !isAdmin && !hasPaidPlan && widget.dayNumber > 7;

    if (trialLocked) {
      return Scaffold(
        appBar: AppBar(title: Text('Day ${widget.dayNumber}')),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: GoldenBorderCard(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.lock_rounded,
                    size: 48,
                    color: NidraGold.primary,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Day ${widget.dayNumber} is locked',
                    style: textTheme.titleLarge,
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Upgrade to a Standard or Premium plan to unlock Days 8 through 90.',
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 16),
                  NidraquellButton(
                    label: 'View Subscription Plans',
                    variant: NidraquellButtonVariant.gold,
                    fullWidth: true,
                    onPressed: () => context.push(AppRoutes.subscriptions),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(title: Text('Day ${widget.dayNumber} of 90')),
      body: SafeArea(
        child: snapshotAsync.when(
          loading: () => const Center(child: NidraquellLoadingIndicator()),
          error: (_, _) => const Center(child: Text('Could not load day.')),
          data: (snapshot) {
            final day = snapshot.days
                .where((d) => d.dayNumber == widget.dayNumber)
                .firstOrNull;
            final isCompleted = snapshot.isCompleted(widget.dayNumber);
            final sounds = snapshot.sounds;
            final activeSound =
                _selectedSound ?? (sounds.isNotEmpty ? sounds.first : null);

            return ListView(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.md,
                AppSpacing.sm,
                AppSpacing.md,
                AppSpacing.xl,
              ),
              children: [
                // 1. Tradition Techniques
                _SectionTitle(
                  number: '1',
                  title: 'Tradition Techniques',
                  subtitle: day?.traditionCategory ?? 'Traditional Practice',
                ),
                const SizedBox(height: AppSpacing.xs),
                EmbeddedWellnessVideoPlayer(
                  videoUrl: day?.traditionVideoUrl ?? '',
                  title:
                      day?.traditionTitle ??
                      'Day ${widget.dayNumber} — Tradition Technique',
                ),
                const SizedBox(height: AppSpacing.md),

                // Today's Lesson (Cultural History, Modern Adaptation, Safety Information)
                _TodaysLessonCard(
                  culturalHistory: (day?.culturalHistory.isNotEmpty ?? false)
                      ? day!.culturalHistory
                      : 'Explore the traditional origins of ${day?.traditionCategory ?? 'this practice'} as used to calm the mind before rest.',
                  modernAdaptation: (day?.modernAdaptation.isNotEmpty ?? false)
                      ? day!.modernAdaptation
                      : 'Spend 5–10 quiet minutes practicing in dim light before bedtime, away from screens and notifications.',
                  safetyInformation:
                      (day?.safetyInformation.isNotEmpty ?? false)
                      ? day!.safetyInformation
                      : 'Practice gently at your own comfort level. Educational wellness content does not diagnose or treat medical sleep disorders.',
                ),
                const SizedBox(height: AppSpacing.lg),

                // 2. Daily Relaxation
                _SectionTitle(
                  number: '2',
                  title: 'Daily Relaxation',
                  subtitle: 'Evening wind-down session',
                ),
                const SizedBox(height: AppSpacing.xs),
                EmbeddedWellnessVideoPlayer(
                  videoUrl: day?.relaxationVideoUrl ?? '',
                  title:
                      day?.relaxationTitle ??
                      'Day ${widget.dayNumber} — Daily Relaxation',
                ),
                const SizedBox(height: AppSpacing.lg),

                // 3. Sleeping Sound (selectable audio player)
                const _SectionTitle(
                  number: '3',
                  title: 'Sleeping Sound',
                  subtitle: 'Choose your calming background sound',
                ),
                const SizedBox(height: AppSpacing.xs),
                GoldenBorderCard(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (sounds.isEmpty)
                        const Text('No sounds available yet.')
                      else ...[
                        DropdownButtonFormField<String>(
                          initialValue: activeSound?.id,
                          decoration: const InputDecoration(
                            labelText: 'Select Sound',
                            border: OutlineInputBorder(),
                            isDense: true,
                          ),
                          items: [
                            for (final s in sounds)
                              DropdownMenuItem(
                                value: s.id,
                                child: Text(
                                  '${s.title} (${s.category})',
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                          ],
                          onChanged: (id) {
                            final chosen = sounds
                                .where((s) => s.id == id)
                                .firstOrNull;
                            if (chosen != null) {
                              setState(() {
                                _selectedSound = chosen;
                                _isPlayingSound = false;
                              });
                              _audioPlayer?.stop();
                            }
                          },
                        ),
                        const SizedBox(height: 10),
                        if (activeSound != null)
                          NidraquellButton(
                            label:
                                _isPlayingSound &&
                                    _selectedSound?.id == activeSound.id
                                ? 'Pause ${activeSound.title}'
                                : 'Play ${activeSound.title}',
                            icon:
                                _isPlayingSound &&
                                    _selectedSound?.id == activeSound.id
                                ? Icons.pause_circle_outline_rounded
                                : Icons.play_circle_outline_rounded,
                            variant: NidraquellButtonVariant.secondary,
                            fullWidth: true,
                            onPressed: () => _toggleSound(activeSound),
                          ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),

                // 4. Hypnosis Video
                const _SectionTitle(
                  number: '4',
                  title: 'Hypnosis Video',
                  subtitle: 'Guided deep-rest visual session',
                ),
                const SizedBox(height: AppSpacing.xs),
                EmbeddedWellnessVideoPlayer(
                  videoUrl: day?.hypnosisVideoUrl ?? '',
                  title:
                      day?.hypnosisTitle ??
                      'Day ${widget.dayNumber} — Guided Sleep Hypnosis',
                ),
                const SizedBox(height: AppSpacing.lg),

                // 5. Daily Supplements & Nutrition
                _SectionTitle(
                  number: '5',
                  title: 'Daily Supplements & Nutrition',
                  subtitle:
                      'Tailored to your preference (${profile?.dietaryPreference ?? 'Vegetarian'})',
                ),
                const SizedBox(height: AppSpacing.xs),
                nutritionAsync.when(
                  loading: () => const Padding(
                    padding: EdgeInsets.all(16),
                    child: Center(child: CircularProgressIndicator()),
                  ),
                  error: (_, _) => const Text('Could not load nutrition plan.'),
                  data: (meals) => Column(
                    children: [
                      for (final meal in meals) ...[
                        Container(
                          width: double.infinity,
                          margin: const EdgeInsets.only(bottom: 10),
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: scheme.surfaceContainerHigh,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: NidraGold.primary.withValues(alpha: 0.35),
                            ),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                meal.mealLabel,
                                style: textTheme.labelSmall?.copyWith(
                                  color: NidraGold.primary,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                meal.title,
                                style: textTheme.titleSmall?.copyWith(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              if (meal.description.isNotEmpty) ...[
                                const SizedBox(height: 4),
                                Text(
                                  meal.description,
                                  style: textTheme.bodySmall,
                                ),
                              ],
                              if (meal.items.isNotEmpty) ...[
                                const SizedBox(height: 6),
                                Wrap(
                                  spacing: 6,
                                  runSpacing: 6,
                                  children: [
                                    for (final item in meal.items)
                                      Chip(
                                        label: Text(item),
                                        visualDensity: VisualDensity.compact,
                                      ),
                                  ],
                                ),
                              ],
                            ],
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),

                // 6. Complete Day X button
                NidraquellButton(
                  label: isCompleted
                      ? 'Day ${widget.dayNumber} Completed ✓'
                      : 'Complete Day ${widget.dayNumber}',
                  variant: NidraquellButtonVariant.gold,
                  icon: isCompleted
                      ? Icons.check_circle_rounded
                      : Icons.check_circle_outline_rounded,
                  fullWidth: true,
                  isLoading: _isCompleting,
                  onPressed: _isCompleting ? null : _completeDay,
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _TodaysLessonCard extends StatelessWidget {
  const _TodaysLessonCard({
    required this.culturalHistory,
    required this.modernAdaptation,
    required this.safetyInformation,
  });

  final String culturalHistory;
  final String modernAdaptation;
  final String safetyInformation;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;

    return GoldenBorderCard(
      padding: EdgeInsets.zero,
      strokeWidth: 1.3,
      child: Theme(
        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          initiallyExpanded: true,
          tilePadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
          childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          leading: const Icon(
            Icons.menu_book_rounded,
            color: NidraGold.primary,
          ),
          title: Text(
            "Today's Lesson",
            style: textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w700,
              color: NidraGold.primary,
            ),
          ),
          subtitle: Text(
            'Cultural History • Modern Adaptation • Safety Information',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: textTheme.labelSmall?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
          children: [
            _LessonSubSection(
              icon: Icons.history_edu_rounded,
              title: 'Cultural History',
              body: culturalHistory,
            ),
            const SizedBox(height: 12),
            _LessonSubSection(
              icon: Icons.spa_outlined,
              title: 'Modern Adaptation',
              body: modernAdaptation,
            ),
            const SizedBox(height: 12),
            _LessonSubSection(
              icon: Icons.health_and_safety_outlined,
              title: 'Safety Information',
              body: safetyInformation,
            ),
          ],
        ),
      ),
    );
  }
}

class _LessonSubSection extends StatelessWidget {
  const _LessonSubSection({
    required this.icon,
    required this.title,
    required this.body,
  });

  final IconData icon;
  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHigh.withValues(alpha: 0.7),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: scheme.outlineVariant.withValues(alpha: 0.4)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 16, color: NidraGold.primary),
              const SizedBox(width: 6),
              Text(
                title,
                style: textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            body,
            style: textTheme.bodySmall?.copyWith(
              color: scheme.onSurfaceVariant,
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle({
    required this.number,
    required this.title,
    required this.subtitle,
  });

  final String number;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    return Row(
      children: [
        CircleAvatar(
          radius: 14,
          backgroundColor: NidraGold.primary,
          child: Text(
            number,
            style: const TextStyle(
              color: Colors.black,
              fontWeight: FontWeight.w700,
              fontSize: 13,
            ),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              Text(
                subtitle,
                style: textTheme.bodySmall?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
