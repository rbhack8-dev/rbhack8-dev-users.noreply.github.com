import 'dart:async';

import 'package:flutter/material.dart';

import '../../../../core/l10n/app_strings.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../shared/widgets/nidraquell_button.dart';
import '../../../../shared/widgets/nidraquell_card.dart';

/// Calm practice timer / player for daily lessons with resume-position saving.
class DailyLessonPlayer extends StatefulWidget {
  const DailyLessonPlayer({
    required this.durationMinutes,
    required this.initialPositionSeconds,
    required this.strings,
    required this.onSavePosition,
    super.key,
  });

  final int durationMinutes;
  final int initialPositionSeconds;
  final AppStrings strings;
  final Future<void> Function(int positionSeconds) onSavePosition;

  @override
  State<DailyLessonPlayer> createState() => _DailyLessonPlayerState();
}

class _DailyLessonPlayerState extends State<DailyLessonPlayer> {
  Timer? _timer;
  bool _isPlaying = false;
  late int _elapsedSeconds;

  int get _totalSeconds =>
      (widget.durationMinutes > 0 ? widget.durationMinutes : 5) * 60;

  @override
  void initState() {
    super.initState();
    _elapsedSeconds = widget.initialPositionSeconds.clamp(0, _totalSeconds);
  }

  @override
  void didUpdateWidget(covariant DailyLessonPlayer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!_isPlaying &&
        oldWidget.initialPositionSeconds != widget.initialPositionSeconds &&
        widget.initialPositionSeconds > _elapsedSeconds) {
      _elapsedSeconds = widget.initialPositionSeconds.clamp(0, _totalSeconds);
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _togglePlay() {
    if (_isPlaying) {
      _timer?.cancel();
      setState(() => _isPlaying = false);
      return;
    }
    setState(() => _isPlaying = true);
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      if (_elapsedSeconds >= _totalSeconds) {
        _timer?.cancel();
        setState(() => _isPlaying = false);
        return;
      }
      setState(() => _elapsedSeconds++);
    });
  }

  String _format(int seconds) {
    final m = (seconds ~/ 60).toString().padLeft(2, '0');
    final s = (seconds % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final progress = _totalSeconds == 0
        ? 0.0
        : (_elapsedSeconds / _totalSeconds).clamp(0.0, 1.0);

    return NidraquellCard(
      variant: NidraquellCardVariant.elevated,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              ExcludeSemantics(
                child: Icon(Icons.timer_outlined, color: scheme.secondary),
              ),
              const SizedBox(width: AppSpacing.xs),
              Expanded(
                child: Text(
                  widget.strings.lessonPlayerTitle,
                  style: textTheme.titleSmall,
                ),
              ),
              Text(
                '${_format(_elapsedSeconds)} / ${_format(_totalSeconds)}',
                style: textTheme.labelMedium?.copyWith(color: scheme.secondary),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          ClipRRect(
            borderRadius: AppRadius.button,
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 5,
              backgroundColor: scheme.outlineVariant,
              valueColor: AlwaysStoppedAnimation<Color>(scheme.secondary),
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Row(
            children: [
              Expanded(
                child: NidraquellButton(
                  label: _isPlaying
                      ? widget.strings.pauseLabel
                      : (_elapsedSeconds > 0
                            ? widget.strings.resumeLessonLabel
                            : widget.strings.playLabel),
                  variant: NidraquellButtonVariant.secondary,
                  icon: _isPlaying
                      ? Icons.pause_rounded
                      : Icons.play_arrow_rounded,
                  onPressed: _togglePlay,
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              TextButton.icon(
                onPressed: () => widget.onSavePosition(_elapsedSeconds),
                icon: const Icon(Icons.save_outlined, size: 18),
                label: Text(widget.strings.saveProgressBtn),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
