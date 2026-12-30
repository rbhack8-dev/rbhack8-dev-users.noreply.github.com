import 'package:flutter/material.dart';

import 'app_colors.dart';

/// Centralized typography scale for NIDRAQUELL.
///
/// Uses platform-clean font fallbacks with generous line heights and calm
/// letter spacing tuned for readability in low-light sleep wellness contexts.
abstract final class AppTypography {
  static TextTheme buildTextTheme({required Brightness brightness}) {
    final bool isDark = brightness == Brightness.dark;
    final Color primary =
        isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary;
    final Color secondary =
        isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary;
    final Color muted =
        isDark ? AppColors.darkTextMuted : AppColors.lightTextMuted;

    return TextTheme(
      displayLarge: TextStyle(
        fontSize: 40,
        height: 1.15,
        letterSpacing: -0.5,
        fontWeight: FontWeight.w600,
        color: primary,
      ),
      displayMedium: TextStyle(
        fontSize: 32,
        height: 1.2,
        letterSpacing: -0.4,
        fontWeight: FontWeight.w600,
        color: primary,
      ),
      headlineLarge: TextStyle(
        fontSize: 28,
        height: 1.25,
        letterSpacing: -0.3,
        fontWeight: FontWeight.w600,
        color: primary,
      ),
      headlineMedium: TextStyle(
        fontSize: 24,
        height: 1.28,
        letterSpacing: -0.2,
        fontWeight: FontWeight.w600,
        color: primary,
      ),
      headlineSmall: TextStyle(
        fontSize: 20,
        height: 1.32,
        fontWeight: FontWeight.w600,
        color: primary,
      ),
      titleLarge: TextStyle(
        fontSize: 18,
        height: 1.35,
        letterSpacing: 0.1,
        fontWeight: FontWeight.w600,
        color: primary,
      ),
      titleMedium: TextStyle(
        fontSize: 16,
        height: 1.4,
        letterSpacing: 0.1,
        fontWeight: FontWeight.w600,
        color: primary,
      ),
      titleSmall: TextStyle(
        fontSize: 14,
        height: 1.4,
        letterSpacing: 0.15,
        fontWeight: FontWeight.w600,
        color: secondary,
      ),
      bodyLarge: TextStyle(
        fontSize: 16,
        height: 1.55,
        color: secondary,
      ),
      bodyMedium: TextStyle(
        fontSize: 14,
        height: 1.5,
        color: secondary,
      ),
      bodySmall: TextStyle(
        fontSize: 12,
        height: 1.45,
        color: muted,
      ),
      labelLarge: TextStyle(
        fontSize: 15,
        height: 1.25,
        letterSpacing: 0.2,
        fontWeight: FontWeight.w600,
        color: primary,
      ),
      labelMedium: TextStyle(
        fontSize: 12,
        height: 1.25,
        letterSpacing: 0.4,
        fontWeight: FontWeight.w600,
        color: secondary,
      ),
      labelSmall: TextStyle(
        fontSize: 11,
        height: 1.25,
        letterSpacing: 0.5,
        fontWeight: FontWeight.w500,
        color: muted,
      ),
    );
  }
}
