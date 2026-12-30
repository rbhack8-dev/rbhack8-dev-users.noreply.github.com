import 'package:flutter/material.dart';

import '../../core/constants/app_constants.dart';
import '../../core/theme/app_spacing.dart';

enum NidraquellButtonVariant { primary, secondary, gold, ghost }

/// Accessible, design-system button with minimum 48dp touch targets and
/// loading state support.
class NidraquellButton extends StatelessWidget {
  const NidraquellButton({
    required this.label,
    required this.onPressed,
    this.variant = NidraquellButtonVariant.primary,
    this.icon,
    this.isLoading = false,
    this.fullWidth = false,
    this.semanticLabel,
    super.key,
  });

  final String label;
  final VoidCallback? onPressed;
  final NidraquellButtonVariant variant;
  final IconData? icon;
  final bool isLoading;
  final bool fullWidth;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    final (Color background, Color foreground, BorderSide side) =
        switch (variant) {
      NidraquellButtonVariant.primary => (
          scheme.primary,
          scheme.onPrimary,
          BorderSide.none,
        ),
      NidraquellButtonVariant.gold => (
          scheme.secondary,
          scheme.onSecondary,
          BorderSide.none,
        ),
      NidraquellButtonVariant.secondary => (
          scheme.surfaceContainerHigh,
          scheme.onSurface,
          BorderSide(color: scheme.outline),
        ),
      NidraquellButtonVariant.ghost => (
          Colors.transparent,
          scheme.primary,
          BorderSide.none,
        ),
    };

    final effectiveOnPressed = isLoading ? null : onPressed;

    final Widget childContent = Row(
      mainAxisSize: fullWidth ? MainAxisSize.max : MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (isLoading) ...[
          SizedBox(
            width: 18,
            height: 18,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              valueColor: AlwaysStoppedAnimation<Color>(foreground),
            ),
          ),
          const SizedBox(width: AppSpacing.xs),
        ] else if (icon != null) ...[
          Icon(icon, size: 20, color: foreground),
          const SizedBox(width: AppSpacing.xs),
        ],
        Flexible(
          child: Text(
            label,
            overflow: TextOverflow.ellipsis,
            style: textTheme.labelLarge?.copyWith(color: foreground),
          ),
        ),
      ],
    );

    final button = ConstrainedBox(
      constraints: const BoxConstraints(
        minHeight: AppConstants.minTouchTarget,
        minWidth: AppConstants.minTouchTarget,
      ),
      child: Material(
        color: effectiveOnPressed == null
            ? background.withValues(alpha: 0.5)
            : background,
        shape: RoundedRectangleBorder(
          borderRadius: AppRadius.button,
          side: side,
        ),
        child: InkWell(
          borderRadius: AppRadius.button,
          onTap: effectiveOnPressed,
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.lg,
              vertical: AppSpacing.sm,
            ),
            child: childContent,
          ),
        ),
      ),
    );

    return Semantics(
      button: true,
      enabled: effectiveOnPressed != null,
      label: semanticLabel ?? label,
      child: fullWidth ? SizedBox(width: double.infinity, child: button) : button,
    );
  }
}
