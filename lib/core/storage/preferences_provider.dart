import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Shared preferences provider overridden in `main()` after initialization
/// and optionally in tests.
final sharedPreferencesProvider = Provider<SharedPreferences?>((ref) => null);
