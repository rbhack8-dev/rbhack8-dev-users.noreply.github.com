import 'package:flutter/material.dart';

import '../../core/theme/app_spacing.dart';

enum NidraquellCardVariant { surface, elevated, outlined }

/// Reusable surface card aligned with the NIDRAQUELL palette and spacing scale.
class NidraquellCard extends StatelessWidget {
  const NidraquellCard({
    required this.child,
    this.variant = NidraquellCardVariant.surface,
    this.padding = const EdgeInsets.all(AppSpacing.md),
    this.onTap,
    this.semanticLabel,
    super.key,
  });

  final Widget child;
  final NidraquellCardVariant variant;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    final (Color background, BorderSide side) = switch (variant) {
      NidraquellCardVariant.surface => (
          scheme.surfaceContainer,
          BorderSide(color: scheme.outlineVariant),
        ),
      NidraquellCardVariant.elevated => (
          scheme.surfaceContainerHigh,
          BorderSide(color: scheme.outline),
        ),
      NidraquellCardVariant.outlined => (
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
