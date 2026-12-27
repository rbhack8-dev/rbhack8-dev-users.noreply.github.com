import 'package:flutter/material.dart';

import '../../../../core/l10n/app_strings.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../data/course_models.dart';

class SampleContentBadge extends StatelessWidget {
  const SampleContentBadge({required this.label, super.key});

  final String label;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.xs + 2,
        vertical: 2,
      ),
      decoration: BoxDecoration(
        color: scheme.secondaryContainer,
        borderRadius: AppRadius.button,
      ),
      child: Text(
        label,
        style: textTheme.labelSmall?.copyWith(
          color: scheme.onSecondaryContainer,
          fontWeight: FontWeight.w600,
          letterSpacing: 0.7,
        ),
      ),
    );
  }
}

class EvidenceGradeBadge extends StatelessWidget {
  const EvidenceGradeBadge({
    required this.grade,
    required this.strings,
    super.key,
  });

  final EvidenceGrade grade;
  final AppStrings strings;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Semantics(
      label:
          '${strings.evidenceGradeLabel(grade.code)}: ${grade.label(strings.isHindi)}',
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.sm,
          vertical: 3,
        ),
        decoration: BoxDecoration(
          color: scheme.primaryContainer,
          borderRadius: AppRadius.button,
          border: Border.all(color: scheme.primary.withValues(alpha: 0.4)),
        ),
        child: Text(
          '${grade.code} • ${grade.label(strings.isHindi)}',
          style: textTheme.labelSmall?.copyWith(
            color: scheme.onPrimaryContainer,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}

class LessonStateChip extends StatelessWidget {
  const LessonStateChip({
    required this.state,
    required this.strings,
    super.key,
  });

  final LessonAccessState state;
  final AppStrings strings;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    final (icon, label, color) = switch (state) {
      LessonAccessState.completed => (
        Icons.check_circle_rounded,
        strings.lessonCompletedLabel,
        scheme.secondary,
      ),
      LessonAccessState.unlocked => (
        Icons.play_circle_outline_rounded,
        strings.lessonUnlockedLabel,
        scheme.primary,
      ),
      LessonAccessState.locked => (
        Icons.lock_outline_rounded,
        strings.lessonLockedLabel,
        scheme.outline,
      ),
    };

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        ExcludeSemantics(child: Icon(icon, size: 16, color: color)),
        const SizedBox(width: 4),
        Text(label, style: textTheme.labelSmall?.copyWith(color: color)),
      ],
    );
  }
}
