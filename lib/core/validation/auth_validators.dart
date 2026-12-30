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

  /// Calculates exact completed age in years from [dateOfBirth].
  static int calculateAge(DateTime dateOfBirth, {DateTime? now}) {
    final today = now ?? DateTime.now();
    var age = today.year - dateOfBirth.year;
    final hasNotHadBirthdayYet =
        today.month < dateOfBirth.month ||
        (today.month == dateOfBirth.month && today.day < dateOfBirth.day);
    if (hasNotHadBirthdayYet) {
      age--;
    }
    return age;
  }

  /// Strictly enforces the 18+ age requirement.
  static String? validateAdultDob(DateTime? dob, {DateTime? now}) {
    if (dob == null) {
      return 'Please select your Date of Birth.';
    }
    if (calculateAge(dob, now: now) < 18) {
      return 'NIDRAQUELL is strictly for users aged 18 and above.';
    }
    return null;
  }

  /// Formats a [DateTime] as ISO `YYYY-MM-DD` for Postgres `DATE`.
  static String formatIsoDate(DateTime date) {
    final y = date.year.toString().padLeft(4, '0');
    final m = date.month.toString().padLeft(2, '0');
    final d = date.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }
}
