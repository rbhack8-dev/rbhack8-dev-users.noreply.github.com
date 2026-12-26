import '../l10n/app_strings.dart';

/// Pure validation helpers for authentication and profile forms.
abstract final class AuthValidators {
  static final RegExp _emailRegex = RegExp(
    r'^[A-Za-z0-9._%+\-]+@[A-Za-z0-9.\-]+\.[A-Za-z]{2,}$',
  );

  static String? validateEmail(String? value, AppStrings strings) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty || !_emailRegex.hasMatch(trimmed)) {
      return strings.invalidEmail;
    }
    return null;
  }

  static String? validateLoginPassword(String? value, AppStrings strings) {
    if (value == null || value.isEmpty) {
      return strings.emptyPassword;
    }
    return null;
  }

  static String? validateNewPassword(String? value, AppStrings strings) {
    final password = value ?? '';
    if (password.length < 8) {
      return strings.passwordTooShort;
    }
    if (!password.contains(RegExp(r'[A-Z]'))) {
      return strings.passwordNeedsUpper;
    }
    if (!password.contains(RegExp(r'[a-z]'))) {
      return strings.passwordNeedsLower;
    }
    if (!password.contains(RegExp(r'[0-9]'))) {
      return strings.passwordNeedsDigit;
    }
    return null;
  }

  static String? validateConfirmPassword(
    String? value,
    String original,
    AppStrings strings,
  ) {
    if (value != original) {
      return strings.passwordsDoNotMatch;
    }
    return null;
  }

  static String? validateDisplayName(String? value, AppStrings strings) {
    if (value == null || value.trim().length < 2) {
      return strings.nameRequired;
    }
    return null;
  }
}
