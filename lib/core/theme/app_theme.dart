import 'package:flutter/material.dart';

import 'app_colors.dart';
import 'app_spacing.dart';
import 'app_typography.dart';

/// Centralized light and dark [ThemeData] definitions for NIDRAQUELL.
///
/// Premium dark mode is the default theme used by the application shell.
abstract final class AppTheme {
  static ThemeData dark() {
    final textTheme = AppTypography.buildTextTheme(brightness: Brightness.dark);
    final colorScheme = ColorScheme.fromSeed(
      seedColor: AppColors.lavender,
      brightness: Brightness.dark,
      primary: AppColors.lavender,
      onPrimary: AppColors.deepNavy,
      primaryContainer: AppColors.darkSurfaceHighlight,
      onPrimaryContainer: AppColors.softLavender,
      secondary: AppColors.champagneGold,
      onSecondary: AppColors.deepNavy,
      secondaryContainer: Color(0xFF332D22),
      onSecondaryContainer: AppColors.champagneGold,
      tertiary: AppColors.softLavender,
      onTertiary: AppColors.deepNavy,
      error: AppColors.errorDark,
      onError: AppColors.deepNavy,
      errorContainer: AppColors.errorContainerDark,
      onErrorContainer: AppColors.errorDark,
      surface: AppColors.deepNavy,
      onSurface: AppColors.darkTextPrimary,
      onSurfaceVariant: AppColors.darkTextSecondary,
      surfaceContainerLowest: Color(0xFF0B0D1E),
      surfaceContainerLow: AppColors.deepNavy,
      surfaceContainer: AppColors.midnightBlue,
      surfaceContainerHigh: AppColors.darkSurfaceElevated,
      surfaceContainerHighest: AppColors.darkSurfaceHighlight,
      outline: AppColors.darkOutline,
      outlineVariant: AppColors.darkOutlineSubtle,
    );

    return _buildTheme(
      colorScheme: colorScheme,
      textTheme: textTheme,
      scaffoldBackgroundColor: AppColors.deepNavy,
      cardColor: AppColors.midnightBlue,
      inputFillColor: AppColors.midnightBlue,
      dividerColor: AppColors.darkOutlineSubtle,
      navBarBackground: AppColors.midnightBlue,
      navIndicatorColor: AppColors.darkSurfaceHighlight,
      selectedIconColor: AppColors.champagneGold,
      unselectedIconColor: AppColors.darkTextMuted,
    );
  }

  static ThemeData light() {
    final textTheme =
        AppTypography.buildTextTheme(brightness: Brightness.light);
    final colorScheme = ColorScheme.fromSeed(
      seedColor: AppColors.lightLavenderAccent,
      brightness: Brightness.light,
      primary: AppColors.lightLavenderAccent,
      onPrimary: Colors.white,
      primaryContainer: Color(0xFFECE6FF),
      onPrimaryContainer: AppColors.deepNavy,
      secondary: AppColors.lightGoldAccent,
      onSecondary: Colors.white,
      secondaryContainer: Color(0xFFF6EED9),
      onSecondaryContainer: AppColors.deepNavy,
      tertiary: AppColors.lavender,
      onTertiary: AppColors.deepNavy,
      error: AppColors.errorLight,
      onError: Colors.white,
      errorContainer: AppColors.errorContainerLight,
      onErrorContainer: AppColors.errorLight,
      surface: AppColors.offWhite,
      onSurface: AppColors.lightTextPrimary,
      onSurfaceVariant: AppColors.lightTextSecondary,
      surfaceContainerLowest: Colors.white,
      surfaceContainerLow: AppColors.offWhite,
      surfaceContainer: AppColors.lightSurface,
      surfaceContainerHigh: AppColors.lightSurfaceMuted,
      surfaceContainerHighest: Color(0xFFE4E0F2),
      outline: AppColors.lightOutline,
      outlineVariant: Color(0xFFE6E2F2),
    );

    return _buildTheme(
      colorScheme: colorScheme,
      textTheme: textTheme,
      scaffoldBackgroundColor: AppColors.offWhite,
      cardColor: AppColors.lightSurface,
      inputFillColor: AppColors.lightSurface,
      dividerColor: AppColors.lightOutline,
      navBarBackground: AppColors.lightSurface,
      navIndicatorColor: const Color(0xFFECE6FF),
      selectedIconColor: AppColors.lightLavenderAccent,
      unselectedIconColor: AppColors.lightTextMuted,
    );
  }

  static ThemeData _buildTheme({
    required ColorScheme colorScheme,
    required TextTheme textTheme,
    required Color scaffoldBackgroundColor,
    required Color cardColor,
    required Color inputFillColor,
    required Color dividerColor,
    required Color navBarBackground,
    required Color navIndicatorColor,
    required Color selectedIconColor,
    required Color unselectedIconColor,
  }) {
    return ThemeData(
      useMaterial3: true,
      brightness: colorScheme.brightness,
      colorScheme: colorScheme,
      textTheme: textTheme,
      scaffoldBackgroundColor: scaffoldBackgroundColor,
      dividerColor: dividerColor,
      appBarTheme: AppBarTheme(
        backgroundColor: scaffoldBackgroundColor,
        foregroundColor: colorScheme.onSurface,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: textTheme.titleLarge,
        iconTheme: IconThemeData(color: colorScheme.onSurface),
      ),
      cardTheme: CardThemeData(
        color: cardColor,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: AppRadius.card,
          side: BorderSide(color: dividerColor),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: inputFillColor,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.sm + 2,
        ),
        hintStyle: textTheme.bodyMedium?.copyWith(
          color: colorScheme.onSurfaceVariant.withValues(alpha: 0.72),
        ),
        labelStyle: textTheme.bodyMedium?.copyWith(
          color: colorScheme.onSurfaceVariant,
        ),
        border: OutlineInputBorder(
          borderRadius: AppRadius.input,
          borderSide: BorderSide(color: colorScheme.outline),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: AppRadius.input,
          borderSide: BorderSide(color: dividerColor),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: AppRadius.input,
          borderSide: BorderSide(color: colorScheme.primary, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: AppRadius.input,
          borderSide: BorderSide(color: colorScheme.error),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: AppRadius.input,
          borderSide: BorderSide(color: colorScheme.error, width: 1.5),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: navBarBackground,
        indicatorColor: navIndicatorColor,
        height: 72,
        elevation: 0,
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final isSelected = states.contains(WidgetState.selected);
          return textTheme.labelSmall?.copyWith(
            color: isSelected ? selectedIconColor : unselectedIconColor,
            fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
          );
        }),
        iconTheme: WidgetStateProperty.resolveWith((states) {
          final isSelected = states.contains(WidgetState.selected);
          return IconThemeData(
            color: isSelected ? selectedIconColor : unselectedIconColor,
            size: 24,
          );
        }),
      ),
      navigationRailTheme: NavigationRailThemeData(
        backgroundColor: navBarBackground,
        indicatorColor: navIndicatorColor,
        selectedIconTheme: IconThemeData(color: selectedIconColor, size: 24),
        unselectedIconTheme:
            IconThemeData(color: unselectedIconColor, size: 24),
        selectedLabelTextStyle: textTheme.labelMedium?.copyWith(
          color: selectedIconColor,
          fontWeight: FontWeight.w600,
        ),
        unselectedLabelTextStyle: textTheme.labelMedium?.copyWith(
          color: unselectedIconColor,
        ),
      ),
      dividerTheme: DividerThemeData(
        color: dividerColor,
        thickness: 1,
        space: 1,
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: colorScheme.surfaceContainerHigh,
        contentTextStyle: textTheme.bodyMedium?.copyWith(
          color: colorScheme.onSurface,
        ),
        shape: RoundedRectangleBorder(borderRadius: AppRadius.input),
        behavior: SnackBarBehavior.floating,
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: colorScheme.primary,
        linearTrackColor: colorScheme.outlineVariant,
      ),
    );
  }
}
