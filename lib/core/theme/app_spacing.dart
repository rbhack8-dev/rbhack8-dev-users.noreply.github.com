import 'package:flutter/material.dart';

/// Consistent spacing, radius, and elevation tokens for NIDRAQUELL.
abstract final class AppSpacing {
  static const double xxs = 4;
  static const double xs = 8;
  static const double sm = 12;
  static const double md = 16;
  static const double lg = 24;
  static const double xl = 32;
  static const double xxl = 48;

  static const EdgeInsets screenPaddingCompact = EdgeInsets.symmetric(
    horizontal: md,
    vertical: md,
  );
  static const EdgeInsets screenPaddingExpanded = EdgeInsets.symmetric(
    horizontal: lg,
    vertical: lg,
  );
}

/// Consistent corner radius tokens.
abstract final class AppRadius {
  static const double sm = 10;
  static const double md = 16;
  static const double lg = 24;
  static const double pill = 999;

  static final BorderRadius card = BorderRadius.circular(md);
  static final BorderRadius cardLarge = BorderRadius.circular(lg);
  static final BorderRadius input = BorderRadius.circular(sm);
  static final BorderRadius button = BorderRadius.circular(pill);
}
