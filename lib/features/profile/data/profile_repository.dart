import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/config/supabase_config.dart';
import '../../../core/supabase/supabase_tables.dart';
import '../../../core/validation/auth_validators.dart';
import '../../auth/data/auth_repository.dart';
import '../../auth/presentation/auth_controller.dart';
import '../../onboarding/data/onboarding_preferences.dart';

/// User profile projection backed by `public.profiles`.
class UserProfileRecord {
  const UserProfileRecord({
    required this.id,
    this.uniqueId = '',
    this.email = '',
    this.avatarUrl,
    this.fullName = '',
    this.displayName = '',
    this.dateOfBirth,
    this.address = '',
    this.mobileNumber = '',
    this.role = 'user',
    this.isAgeVerified = false,
    this.termsAccepted = false,
    this.privacyAccepted = false,
    this.subscriptionTier = 'free',
    this.subscriptionStatus = 'active',
    this.subscriptionStepCompleted = false,
    this.introVideoCompleted = false,
    this.trialStartedAt,
    this.ageGroup,
    this.locale = 'en',
    this.timezone = 'UTC',
    this.onboardingCompleted = false,
    this.languageCode = 'en',
    this.sleepGoals = const [],
    this.bedtimeMinutes = 1350,
    this.wakeTimeMinutes = 390,
    this.dietaryPreference,
    this.relaxationPreferences = const [],
    this.onboardingAnswers = const {},
  });

  final String id;
  final String uniqueId;
  final String email;
  final String? avatarUrl;
  final String fullName;
  final String displayName;
  final DateTime? dateOfBirth;
  final String address;
  final String mobileNumber;
  final String role;
  final bool isAgeVerified;
  final bool termsAccepted;
  final bool privacyAccepted;
  final String subscriptionTier;
  final String subscriptionStatus;
  final bool subscriptionStepCompleted;
  final bool introVideoCompleted;
  final DateTime? trialStartedAt;
  final String? ageGroup;
  final String locale;
  final String timezone;
  final bool onboardingCompleted;
  final String languageCode;
  final List<String> sleepGoals;
  final int bedtimeMinutes;
  final int wakeTimeMinutes;
  final String? dietaryPreference;
  final List<String> relaxationPreferences;
  final Map<String, dynamic> onboardingAnswers;

  /// Whether this profile carries administrator privileges.
  bool get isAdmin => role.toLowerCase() == 'admin';

  /// Whether the user has an active paid subscription (standard or premium).
  bool get hasPaidPlan =>
      subscriptionTier.toLowerCase() != 'free' &&
      (subscriptionStatus.toLowerCase() == 'active' ||
          subscriptionStatus.toLowerCase() == 'grace_period');

  /// Duration of the free trial window in days.
  static const int freeTrialDays = 7;

  /// Remaining full days (0..7) in the 7-day free trial.
  int get trialDaysRemaining {
    if (isAdmin || hasPaidPlan) return freeTrialDays;
    final start = trialStartedAt;
    if (start == null) return freeTrialDays;
    final expiresAt = start.toUtc().add(const Duration(days: freeTrialDays));
    final remaining = expiresAt.difference(DateTime.now().toUtc());
    if (remaining.isNegative || remaining == Duration.zero) return 0;
    return (remaining.inSeconds / 86400).ceil().clamp(0, freeTrialDays);
  }

  /// True when a non-admin free-trial user has passed Day 7 without upgrading.
  bool get isTrialExpired {
    if (isAdmin || hasPaidPlan) return false;
    final start = trialStartedAt;
    if (start == null) return false;
    final expiresAt = start.toUtc().add(const Duration(days: freeTrialDays));
    return DateTime.now().toUtc().isAfter(expiresAt);
  }

  /// Returns true when all mandatory profile fields are completed & verified 18+.
  bool get isComplete {
    final hasName = fullName.trim().length >= 2;
    final hasAdultDob =
        dateOfBirth != null && AuthValidators.calculateAge(dateOfBirth!) >= 18;
    final hasAddress = address.trim().length >= 4;
    final hasMobile = mobileNumber.trim().length >= 7;
    return hasName && hasAdultDob && hasAddress && hasMobile;
  }

  UserProfileRecord copyWith({
    String? uniqueId,
    String? email,
    String? avatarUrl,
    String? fullName,
    String? displayName,
    DateTime? dateOfBirth,
    String? address,
    String? mobileNumber,
    String? role,
    bool? isAgeVerified,
    bool? termsAccepted,
    bool? privacyAccepted,
    String? subscriptionTier,
    String? subscriptionStatus,
    bool? subscriptionStepCompleted,
    bool? introVideoCompleted,
    DateTime? trialStartedAt,
    bool? onboardingCompleted,
    String? languageCode,
    List<String>? sleepGoals,
    int? bedtimeMinutes,
    int? wakeTimeMinutes,
    String? dietaryPreference,
    List<String>? relaxationPreferences,
    String? ageGroup,
  }) {
    return UserProfileRecord(
      id: id,
      uniqueId: uniqueId ?? this.uniqueId,
      email: email ?? this.email,
      avatarUrl: avatarUrl ?? this.avatarUrl,
      fullName: fullName ?? this.fullName,
      displayName: displayName ?? this.displayName,
      dateOfBirth: dateOfBirth ?? this.dateOfBirth,
      address: address ?? this.address,
      mobileNumber: mobileNumber ?? this.mobileNumber,
      role: role ?? this.role,
      isAgeVerified: isAgeVerified ?? this.isAgeVerified,
      termsAccepted: termsAccepted ?? this.termsAccepted,
      privacyAccepted: privacyAccepted ?? this.privacyAccepted,
      subscriptionTier: subscriptionTier ?? this.subscriptionTier,
      subscriptionStatus: subscriptionStatus ?? this.subscriptionStatus,
      subscriptionStepCompleted:
          subscriptionStepCompleted ?? this.subscriptionStepCompleted,
      introVideoCompleted: introVideoCompleted ?? this.introVideoCompleted,
      trialStartedAt: trialStartedAt ?? this.trialStartedAt,
      ageGroup: ageGroup ?? this.ageGroup,
      locale: locale,
      timezone: timezone,
      onboardingCompleted: onboardingCompleted ?? this.onboardingCompleted,
      languageCode: languageCode ?? this.languageCode,
      sleepGoals: sleepGoals ?? this.sleepGoals,
      bedtimeMinutes: bedtimeMinutes ?? this.bedtimeMinutes,
      wakeTimeMinutes: wakeTimeMinutes ?? this.wakeTimeMinutes,
      dietaryPreference: dietaryPreference ?? this.dietaryPreference,
      relaxationPreferences:
          relaxationPreferences ?? this.relaxationPreferences,
      onboardingAnswers: onboardingAnswers,
    );
  }

  factory UserProfileRecord.fromMap(Map<String, dynamic> map) {
    final rawDob = map['date_of_birth'] as String?;
    final rawTrialStart = map['trial_started_at'] as String?;
    final fullName = (map['full_name'] as String?) ?? '';
    final displayName = (map['display_name'] as String?) ?? '';
    final rawGoals = map['sleep_goals'];
    final rawRelax = map['relaxation_preferences'];
    final rawAnswers = map['onboarding_answers'];
    return UserProfileRecord(
      id: map['id'] as String,
      uniqueId: (map['unique_id'] as String?) ?? '',
      email: (map['email'] as String?) ?? '',
      avatarUrl: map['avatar_url'] as String?,
      fullName: fullName.isNotEmpty ? fullName : displayName,
      displayName: displayName.isNotEmpty ? displayName : fullName,
      dateOfBirth: rawDob != null && rawDob.isNotEmpty
          ? DateTime.tryParse(rawDob)
          : null,
      address: (map['address'] as String?) ?? '',
      mobileNumber: (map['mobile_number'] as String?) ?? '',
      role: (map['role'] as String?) ?? 'user',
      isAgeVerified: (map['is_age_verified'] as bool?) ?? false,
      termsAccepted: (map['terms_accepted'] as bool?) ?? false,
      privacyAccepted: (map['privacy_accepted'] as bool?) ?? false,
      subscriptionTier: (map['subscription_tier'] as String?) ?? 'free',
      subscriptionStatus: (map['subscription_status'] as String?) ?? 'active',
      subscriptionStepCompleted:
          (map['subscription_step_completed'] as bool?) ?? false,
      introVideoCompleted: (map['intro_video_completed'] as bool?) ?? false,
      trialStartedAt: rawTrialStart != null && rawTrialStart.isNotEmpty
          ? DateTime.tryParse(rawTrialStart)
          : null,
      ageGroup: map['age_group'] as String?,
      locale: (map['locale'] as String?) ?? 'en',
      timezone: (map['timezone'] as String?) ?? 'UTC',
      onboardingCompleted: (map['onboarding_completed'] as bool?) ?? false,
      languageCode: (map['language_code'] as String?) ?? 'en',
      sleepGoals: rawGoals is List
          ? rawGoals.map((e) => e.toString()).toList()
          : const [],
      bedtimeMinutes: (map['bedtime_minutes'] as num?)?.toInt() ?? 1350,
      wakeTimeMinutes: (map['wake_time_minutes'] as num?)?.toInt() ?? 390,
      dietaryPreference: map['dietary_preference'] as String?,
      relaxationPreferences: rawRelax is List
          ? rawRelax.map((e) => e.toString()).toList()
          : const [],
      onboardingAnswers: rawAnswers is Map
          ? Map<String, dynamic>.from(rawAnswers)
          : const {},
    );
  }
}

/// Contract for private user profile, avatar & preference persistence in Supabase.
abstract class ProfileRepository {
  Future<UserProfileRecord?> fetchMyProfile();

  Future<void> upsertMyProfile({
    required String displayName,
    String? ageGroup,
    String? locale,
    bool? onboardingCompleted,
  });

  Future<UserProfileRecord> saveMyFullProfile({
    required String fullName,
    required DateTime dateOfBirth,
    required String address,
    required String mobileNumber,
    String? avatarUrl,
  });

  Future<String> uploadAvatar({
    required Uint8List bytes,
    required String fileExtension,
  });

  Future<void> deleteMyAccount();

  Future<void> updateMyProfileFields(Map<String, dynamic> fields);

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

  static const String _profileSelectColumns =
      'id, unique_id, email, avatar_url, full_name, display_name, date_of_birth, '
      'address, mobile_number, role, is_age_verified, terms_accepted, '
      'privacy_accepted, subscription_tier, subscription_status, '
      'subscription_step_completed, intro_video_completed, trial_started_at, age_group, '
      'locale, timezone, onboarding_completed, language_code, sleep_goals, '
      'bedtime_minutes, wake_time_minutes, dietary_preference, '
      'relaxation_preferences, onboarding_answers';

  @override
  Future<UserProfileRecord?> fetchMyProfile() async {
    final active = _requireClient();
    final userId = _requireUserId(active);
    final row = await active
        .from(SupabaseTables.profiles)
        .select(_profileSelectColumns)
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
      'full_name': displayName.trim(),
      'age_group': ageGroup,
      'locale': ?locale,
      'onboarding_completed': ?onboardingCompleted,
    });
  }

  @override
  Future<UserProfileRecord> saveMyFullProfile({
    required String fullName,
    required DateTime dateOfBirth,
    required String address,
    required String mobileNumber,
    String? avatarUrl,
  }) async {
    final dobError = AuthValidators.validateAdultDob(dateOfBirth);
    if (dobError != null) {
      throw AuthException(dobError);
    }
    final active = _requireClient();
    final userId = _requireUserId(active);
    final trimmedName = fullName.trim();
    final payload = <String, dynamic>{
      'id': userId,
      'full_name': trimmedName,
      'display_name': trimmedName,
      'date_of_birth': AuthValidators.formatIsoDate(dateOfBirth),
      'address': address.trim(),
      'mobile_number': mobileNumber.trim(),
      if (avatarUrl != null && avatarUrl.isNotEmpty) 'avatar_url': avatarUrl,
    };

    final row = await active
        .from(SupabaseTables.profiles)
        .upsert(payload)
        .select(_profileSelectColumns)
        .single();
    return UserProfileRecord.fromMap(row);
  }

  @override
  Future<void> deleteMyAccount() async {
    final active = _requireClient();
    _requireUserId(active);
    await active.rpc('delete_own_account');
  }

  @override
  Future<void> updateMyProfileFields(Map<String, dynamic> fields) async {
    final active = _requireClient();
    final userId = _requireUserId(active);
    await active.from(SupabaseTables.profiles).update(fields).eq('id', userId);
  }

  @override
  Future<String> uploadAvatar({
    required Uint8List bytes,
    required String fileExtension,
  }) async {
    final active = _requireClient();
    final userId = _requireUserId(active);
    final safeExt = fileExtension.toLowerCase().replaceAll('.', '').trim();
    final ext = safeExt.isEmpty ? 'jpg' : safeExt;
    final path = '$userId/avatar.$ext';
    final contentType = switch (ext) {
      'png' => 'image/png',
      'webp' => 'image/webp',
      _ => 'image/jpeg',
    };

    await active.storage
        .from('avatars')
        .uploadBinary(
          path,
          bytes,
          fileOptions: FileOptions(upsert: true, contentType: contentType),
        );

    final publicUrl = active.storage.from('avatars').getPublicUrl(path);
    final versionedUrl =
        '$publicUrl?v=${DateTime.now().millisecondsSinceEpoch}';

    await active
        .from(SupabaseTables.profiles)
        .update({'avatar_url': versionedUrl})
        .eq('id', userId);

    return versionedUrl;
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
