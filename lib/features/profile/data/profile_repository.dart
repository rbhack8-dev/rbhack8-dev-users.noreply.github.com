import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/config/supabase_config.dart';
import '../../../core/supabase/supabase_tables.dart';
import '../../auth/data/auth_repository.dart';
import '../../auth/presentation/auth_controller.dart';
import '../../onboarding/data/onboarding_preferences.dart';

/// User profile projection backed by `public.profiles`.
class UserProfileRecord {
  const UserProfileRecord({
    required this.id,
    this.displayName = '',
    this.ageGroup,
    this.locale = 'en',
    this.timezone = 'UTC',
    this.onboardingCompleted = false,
  });

  final String id;
  final String displayName;
  final String? ageGroup;
  final String locale;
  final String timezone;
  final bool onboardingCompleted;

  factory UserProfileRecord.fromMap(Map<String, dynamic> map) {
    return UserProfileRecord(
      id: map['id'] as String,
      displayName: (map['display_name'] as String?) ?? '',
      ageGroup: map['age_group'] as String?,
      locale: (map['locale'] as String?) ?? 'en',
      timezone: (map['timezone'] as String?) ?? 'UTC',
      onboardingCompleted: (map['onboarding_completed'] as bool?) ?? false,
    );
  }
}

/// Contract for private user profile & preference persistence in Supabase.
abstract class ProfileRepository {
  Future<UserProfileRecord?> fetchMyProfile();

  Future<void> upsertMyProfile({
    required String displayName,
    String? ageGroup,
    String? locale,
    bool? onboardingCompleted,
  });

  Future<void> upsertMyPreferences(OnboardingPreferences prefs);
}

/// Production [ProfileRepository] enforced strictly by Supabase RLS.
class SupabaseProfileRepository implements ProfileRepository {
  SupabaseProfileRepository({this.client});

  final SupabaseClient? client;

  SupabaseClient _requireClient() {
    final active = client;
    if (active == null || !SupabaseConfig.isConfigured) {
      throw const SupabaseNotConfiguredException();
    }
    return active;
  }

  String _requireUserId(SupabaseClient active) {
    final userId = active.auth.currentUser?.id;
    if (userId == null) {
      throw const AuthException('Authentication required.');
    }
    return userId;
  }

  @override
  Future<UserProfileRecord?> fetchMyProfile() async {
    final active = _requireClient();
    final userId = _requireUserId(active);
    final row = await active
        .from(SupabaseTables.profiles)
        .select(
          'id, display_name, age_group, locale, timezone, onboarding_completed',
        )
        .eq('id', userId)
        .maybeSingle();
    if (row == null) return null;
    return UserProfileRecord.fromMap(row);
  }

  @override
  Future<void> upsertMyProfile({
    required String displayName,
    String? ageGroup,
    String? locale,
    bool? onboardingCompleted,
  }) async {
    final active = _requireClient();
    final userId = _requireUserId(active);
    await active.from(SupabaseTables.profiles).upsert({
      'id': userId,
      'display_name': displayName.trim(),
      'age_group': ageGroup,
      'locale': ?locale,
      'onboarding_completed': ?onboardingCompleted,
    });
  }

  @override
  Future<void> upsertMyPreferences(OnboardingPreferences prefs) async {
    final active = _requireClient();
    final userId = _requireUserId(active);
    await active.from(SupabaseTables.userPreferences).upsert({
      'user_id': userId,
      'sleep_goals': prefs.sleepGoals,
      'bedtime_minutes': prefs.bedtimeMinutes,
      'wake_time_minutes': prefs.wakeTimeMinutes,
      'dietary_preference': prefs.dietaryPreference,
      'relaxation_preferences': prefs.relaxationPreferences,
    }, onConflict: 'user_id');
  }
}

final profileRepositoryProvider = Provider<ProfileRepository>((ref) {
  final client = ref.watch(supabaseClientProvider);
  return SupabaseProfileRepository(client: client);
});
