import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nidraquell/app/nidraquell_app.dart';
import 'package:nidraquell/app/router/app_router.dart';
import 'package:nidraquell/app/router/app_routes.dart';
import 'package:nidraquell/core/storage/preferences_provider.dart';
import 'package:nidraquell/features/auth/data/auth_repository.dart';
import 'package:nidraquell/features/auth/presentation/auth_controller.dart';
import 'package:nidraquell/features/onboarding/data/onboarding_preferences.dart';
import 'package:nidraquell/features/profile/data/profile_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeAuthRepo implements AuthRepository {
  _FakeAuthRepo(this._user);
  final AuthUserSummary? _user;

  @override
  bool get isConfigured => true;
  @override
  bool get isGoogleSignInEnabled => false;
  @override
  AuthUserSummary? get currentUser => _user;
  @override
  Stream<AuthUserSummary?> get authStateChanges => const Stream.empty();
  @override
  Future<SignUpOutcome> signUpWithEmail({
    required String email,
    required String password,
    String? dateOfBirthIso,
    String? fullName,
    String? mobileNumber,
    Map<String, dynamic>? onboardingAnswers,
  }) async => SignUpOutcome(requiresEmailVerification: true, user: _user);
  @override
  Future<AuthUserSummary> signInWithEmail({
    required String email,
    required String password,
  }) async => _user!;
  @override
  Future<void> sendPasswordResetEmail({required String email}) async {}
  @override
  Future<void> signInWithGoogle() async {}
  @override
  Future<void> signOut() async {}
  @override
  Future<void> updateUserDisplayName(String displayName) async {}
}

class _FakeProfileRepo implements ProfileRepository {
  _FakeProfileRepo({this.shouldFail = false});
  final bool shouldFail;
  final List<Map<String, dynamic>> updates = [];

  @override
  Future<UserProfileRecord?> fetchMyProfile() async => const UserProfileRecord(
    id: 'u1',
    uniqueId: 'NDQ-123456',
    email: 'test@nidraquell.app',
  );

  @override
  Future<void> updateMyProfileFields(Map<String, dynamic> fields) async {
    if (shouldFail) throw Exception('Simulated network failure');
    updates.add(fields);
  }

  @override
  Future<void> upsertMyProfile({
    required String displayName,
    String? ageGroup,
    String? locale,
    bool? onboardingCompleted,
  }) async {}

  @override
  Future<UserProfileRecord> saveMyFullProfile({
    required String fullName,
    required DateTime dateOfBirth,
    required String address,
    required String mobileNumber,
    String? avatarUrl,
  }) async => UserProfileRecord(
    id: 'u1',
    fullName: fullName,
    dateOfBirth: dateOfBirth,
    address: address,
    mobileNumber: mobileNumber,
    avatarUrl: avatarUrl,
  );

  @override
  Future<String> uploadAvatar({
    required Uint8List bytes,
    required String fileExtension,
  }) async => 'https://example.com/avatars/u1/avatar.jpg';

  @override
  Future<void> deleteMyAccount() async {}

  @override
  Future<void> upsertMyPreferences(OnboardingPreferences prefs) async {}
}

void main() {
  test('UserProfileRecord parses and copies legal & subscription fields', () {
    final record = UserProfileRecord.fromMap({
      'id': 'u1',
      'unique_id': 'NDQ-AB12CD',
      'email': 'user@nidraquell.app',
      'is_age_verified': true,
      'terms_accepted': true,
      'privacy_accepted': true,
      'onboarding_completed': true,
      'subscription_tier': 'standard',
      'subscription_status': 'active',
      'dietary_preference': 'vegetarian',
    });

    expect(record.uniqueId, 'NDQ-AB12CD');
    expect(record.email, 'user@nidraquell.app');
    expect(record.isAgeVerified, isTrue);
    expect(record.termsAccepted, isTrue);
    expect(record.privacyAccepted, isTrue);
    expect(record.onboardingCompleted, isTrue);
    expect(record.subscriptionTier, 'standard');
    expect(record.subscriptionStatus, 'active');

    final updated = record.copyWith(dietaryPreference: 'vegan');
    expect(updated.dietaryPreference, 'vegan');
    expect(updated.subscriptionTier, 'standard');
  });

  testWidgets('Strict Auth Guard redirects unauthenticated / to Login', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          authRepositoryProvider.overrideWithValue(_FakeAuthRepo(null)),
          appInitialLocationProvider.overrideWithValue(AppRoutes.home),
        ],
        child: const NidraquellApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Welcome Back'), findsWidgets);
  });

  testWidgets('Terms acceptance stays disabled until checkbox checked', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final profileRepo = _FakeProfileRepo();
    const user = AuthUserSummary(id: 'u1', email: 'u1@nidraquell.app');

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          authRepositoryProvider.overrideWithValue(_FakeAuthRepo(user)),
          profileRepositoryProvider.overrideWithValue(profileRepo),
          appInitialLocationProvider.overrideWithValue(
            AppRoutes.termsAcceptance,
          ),
        ],
        child: const NidraquellApp(),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Submit & Continue'));
    await tester.pump();
    expect(profileRepo.updates, isEmpty);

    await tester.tap(find.byType(CheckboxListTile));
    await tester.pump();
    await tester.tap(find.text('Submit & Continue'));
    await tester.pumpAndSettle();

    expect(profileRepo.updates.length, 1);
    expect(profileRepo.updates.first['terms_accepted'], isTrue);
    expect(find.text('Privacy Policy'), findsWidgets);
  });

  testWidgets('Avatar step Skip saves onboarding and blocks on failure', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final failingRepo = _FakeProfileRepo(shouldFail: true);
    const user = AuthUserSummary(id: 'u1', email: 'u1@nidraquell.app');

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          authRepositoryProvider.overrideWithValue(_FakeAuthRepo(user)),
          profileRepositoryProvider.overrideWithValue(failingRepo),
          appInitialLocationProvider.overrideWithValue(AppRoutes.avatarUpload),
        ],
        child: const NidraquellApp(),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Skip'));
    await tester.pumpAndSettle();

    expect(find.textContaining('Simulated network failure'), findsOneWidget);
    expect(find.text('Add a Profile Picture (Optional)'), findsOneWidget);
  });
}
