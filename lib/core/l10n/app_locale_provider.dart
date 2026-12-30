import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../storage/preferences_provider.dart';

const _localePrefsKey = 'nidraquell_locale_code';

/// Holds the active app [Locale] (`en` or `hi`), persisted across restarts.
class AppLocaleNotifier extends Notifier<Locale> {
  @override
  Locale build() {
    final prefs = ref.watch(sharedPreferencesProvider);
    final code = prefs?.getString(_localePrefsKey);
    if (code == 'hi') {
      return const Locale('hi');
    }
    return const Locale('en');
  }

  Future<void> setLocale(Locale locale) async {
    final normalized = locale.languageCode == 'hi'
        ? const Locale('hi')
        : const Locale('en');
    state = normalized;
    final prefs = ref.read(sharedPreferencesProvider);
    await prefs?.setString(_localePrefsKey, normalized.languageCode);
  }
}

final appLocaleProvider = NotifierProvider<AppLocaleNotifier, Locale>(
  AppLocaleNotifier.new,
);
