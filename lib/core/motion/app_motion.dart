import 'package:flutter/material.dart';

/// Motion helpers that respect system reduced-motion preferences.
abstract final class AppMotion {
  static const Duration fast = Duration(milliseconds: 160);
  static const Duration standard = Duration(milliseconds: 280);
  static const Duration calm = Duration(milliseconds: 420);

  static const Curve easeCalm = Curves.easeOutCubic;

  /// Returns `true` when the user has enabled reduced motion in system settings.
  static bool isReducedMotion(BuildContext context) {
    return MediaQuery.disableAnimationsOf(context) ||
        MediaQuery.accessibleNavigationOf(context);
  }

  /// Resolves an animation duration, returning [Duration.zero] when reduced
  /// motion is active.
  static Duration duration(
    BuildContext context, [
    Duration normal = standard,
  ]) {
    return isReducedMotion(context) ? Duration.zero : normal;
  }

  /// Resolves an animation curve, returning [Curves.linear] when reduced
  /// motion is active.
  static Curve curve(
    BuildContext context, [
    Curve normal = easeCalm,
  ]) {
    return isReducedMotion(context) ? Curves.linear : normal;
  }
}
