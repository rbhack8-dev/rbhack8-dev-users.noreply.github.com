import 'package:flutter/material.dart';

import '../../core/theme/app_spacing.dart';

enum SomnivaCardVariant { surface, elevated, outlined }

/// Reusable surface card aligned with the SOMNIVA palette and spacing scale.
class SomnivaCard extends StatelessWidget {
  const SomnivaCard({
    required this.child,
    this.variant = SomnivaCardVariant.surface,
    this.padding = const EdgeInsets.all(AppSpacing.md),
    this.onTap,
    this.semanticLabel,
    super.key,
  });

  final Widget child;
  final SomnivaCardVariant variant;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    final (Color background, BorderSide side) = switch (variant) {
      SomnivaCardVariant.surface => (
          scheme.surfaceContainer,
          BorderSide(color: scheme.outlineVariant),
        ),
      SomnivaCardVariant.elevated => (
          scheme.surfaceContainerHigh,
          BorderSide(color: scheme.outline),
        ),
      SomnivaCardVariant.outlined => (
          Colors.transparent,
          BorderSide(color: scheme.outline),
        ),
    };

    final cardShape = RoundedRectangleBorder(
      borderRadius: AppRadius.card,
      side: side,
    );

    final content = Padding(
      padding: padding,
      child: child,
    );

    final Widget card = Material(
      color: background,
      shape: cardShape,
      clipBehavior: Clip.antiAlias,
      child: onTap != null
          ? InkWell(
              onTap: onTap,
              child: content,
            )
          : content,
    );

    if (semanticLabel != null || onTap != null) {
      return Semantics(
        container: true,
        button: onTap != null,
        label: semanticLabel,
        child: card,
      );
    }

    return card;
  }
}
