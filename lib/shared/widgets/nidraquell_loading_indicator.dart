import 'package:flutter/material.dart';

import '../../core/motion/app_motion.dart';
import '../../core/theme/app_spacing.dart';

/// Calm loading indicator that respects reduced-motion preferences and
/// announces loading state to screen readers.
class NidraquellLoadingIndicator extends StatelessWidget {
  const NidraquellLoadingIndicator({
    this.label = 'Loading',
    this.compact = false,
    super.key,
  });

  final String label;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final reduceMotion = AppMotion.isReducedMotion(context);

    final Widget indicator = reduceMotion
        ? Icon(
            Icons.hourglass_empty_rounded,
            size: compact ? 20 : 28,
            color: scheme.primary,
          )
        : SizedBox(
            width: compact ? 20 : 32,
            height: compact ? 20 : 32,
            child: CircularProgressIndicator(
              strokeWidth: compact ? 2.2 : 2.8,
              valueColor: AlwaysStoppedAnimation<Color>(scheme.primary),
            ),
          );

    if (compact) {
      return Semantics(
        liveRegion: true,
        label: label,
        child: indicator,
      );
    }

    return Semantics(
      liveRegion: true,
      label: label,
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              indicator,
              const SizedBox(height: AppSpacing.sm),
              Text(
                label,
                style: textTheme.bodyMedium,
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
