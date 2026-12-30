import 'package:flutter/material.dart';

/// Centralized color tokens for the NIDRAQUELL design system.
///
/// Built around a serene deep-navy night palette accented with lavender
/// and champagne gold, plus balanced light-mode equivalents.
abstract final class AppColors {
  // Brand & Core Palette
  static const Color deepNavy = Color(0xFF101329);
  static const Color midnightBlue = Color(0xFF171B38);
  static const Color lavender = Color(0xFFA78BFA);
  static const Color softLavender = Color(0xFFC4B5FD);
  static const Color champagneGold = Color(0xFFD6B878);
  static const Color offWhite = Color(0xFFF8F7FC);

  // Dark Surface Hierarchy
  static const Color darkSurfaceElevated = Color(0xFF1F2447);
  static const Color darkSurfaceHighlight = Color(0xFF282E59);
  static const Color darkOutline = Color(0xFF343B6E);
  static const Color darkOutlineSubtle = Color(0xFF242A52);
  static const Color darkTextPrimary = offWhite;
  static const Color darkTextSecondary = Color(0xFFC8C6DC);
  static const Color darkTextMuted = Color(0xFF9392B2);

  // Light Surface Hierarchy
  static const Color lightSurface = Color(0xFFFFFFFF);
  static const Color lightSurfaceMuted = Color(0xFFEFEDF7);
  static const Color lightOutline = Color(0xFFD7D2EA);
  static const Color lightTextPrimary = deepNavy;
  static const Color lightTextSecondary = Color(0xFF3A3F66);
  static const Color lightTextMuted = Color(0xFF666B90);
  static const Color lightLavenderAccent = Color(0xFF6D4AE6);
  static const Color lightGoldAccent = Color(0xFF8C6D2E);

  // Semantic Colors
  static const Color successDark = Color(0xFF6EE7B7);
  static const Color successLight = Color(0xFF0E7A55);
  static const Color warningDark = champagneGold;
  static const Color warningLight = Color(0xFF92691C);
  static const Color errorDark = Color(0xFFFCA5A5);
  static const Color errorLight = Color(0xFFB42318);
  static const Color errorContainerDark = Color(0xFF471B2A);
  static const Color errorContainerLight = Color(0xFFFEE4E2);
}
