import 'package:flutter/material.dart';

import '../constants/app_constants.dart';
import '../theme/app_spacing.dart';
import 'app_breakpoints.dart';

/// Builds adaptive layouts based on available parent width rather than device
/// hardware type or orientation.
class ResponsiveLayout extends StatelessWidget {
  const ResponsiveLayout({
    required this.compact,
    this.medium,
    this.expanded,
    super.key,
  });

  final WidgetBuilder compact;
  final WidgetBuilder? medium;
  final WidgetBuilder? expanded;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final sizeClass = screenSizeClassForWidth(constraints.maxWidth);
        return switch (sizeClass) {
          ScreenSizeClass.expanded => (expanded ?? medium ?? compact)(context),
          ScreenSizeClass.medium => (medium ?? compact)(context),
          ScreenSizeClass.compact => compact(context),
        };
      },
    );
  }
}

/// Constrains page content width and applies adaptive padding so layouts stay
/// balanced across small phones, large phones, foldables, and tablets.
class ResponsiveContentContainer extends StatelessWidget {
  const ResponsiveContentContainer({
    required this.child,
    this.maxWidth = AppConstants.maxContentWidth,
    this.padding,
    super.key,
  });

  final Widget child;
  final double maxWidth;
  final EdgeInsetsGeometry? padding;

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final resolvedPadding = padding ??
        (width >= AppBreakpoints.medium
            ? AppSpacing.screenPaddingExpanded
            : AppSpacing.screenPaddingCompact);

    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth),
        child: Padding(
          padding: resolvedPadding,
          child: child,
        ),
      ),
    );
  }
}
