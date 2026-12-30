import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:nidraquell/app/router/app_router.dart';
import 'package:nidraquell/app/router/app_routes.dart';
import 'package:nidraquell/app/nidraquell_app.dart';
import 'package:nidraquell/core/l10n/app_strings.dart';
import 'package:nidraquell/core/storage/preferences_provider.dart';
import 'package:nidraquell/core/validation/auth_validators.dart';
import 'package:nidraquell/features/auth/data/auth_repository.dart';
import 'package:nidraquell/features/auth/presentation/auth_controller.dart';
import 'package:nidraquell/features/onboarding/presentation/onboarding_controller.dart';
import 'package:nidraquell/shared/widgets/nidraquell_button.dart';

/// Test-only in-memory [AuthRepository] used exclusively in unit/widget tests.
/// Production code never uses a fake repository.
class _TestAuthRepository implements AuthRepository {
  _TestAuthRepository({
    this.configured = true,
    this.initialUser,
    this.requireVerificationOnSignUp = true,
  }) : _user = initialUser;

  final bool configured;
  final AuthUserSummary? initialUser;
  final bool requireVerificationOnSignUp;

  AuthUserSummary? _user;
  final _controller = StreamController<AuthUserSummary?>.broadcast();
  String? lastResetEmail;
  int signOutCalls = 0;

  @override
  bool get isConfigured => configured;

  @override
  bool get isGoogleSignInEnabled => false;

  @override
  AuthUserSummary? get currentUser => _user;

  @override
  Stream<AuthUserSummary?> get authStateChanges => _controller.stream;

  @override
  Future<SignUpOutcome> signUpWithEmail({
    required String email,
    required String password,
    String? dateOfBirthIso,
    String? fullName,
    String? mobileNumber,
    Map<String, dynamic>? onboardingAnswers,
  }) async {
    if (!configured) throw const SupabaseNotConfiguredException();
    final created = AuthUserSummary(id: 'usr_test_1', email: email.trim());
    if (!requireVerificationOnSignUp) {
      _user = created;
      _controller.add(_user);
    }
    return SignUpOutcome(
      requiresEmailVerification: requireVerificationOnSignUp,
      user: created,
    );
  }

  @override
  Future<AuthUserSummary> signInWithEmail({
    required String email,
    required String password,
  }) async {
    if (!configured) throw const SupabaseNotConfiguredException();
    final signedIn = AuthUserSummary(
      id: 'usr_test_1',
      email: email.trim(),
      displayName: 'Test User',
    );
    _user = signedIn;
    _controller.add(_user);
    return signedIn;
  }

  @override
  Future<void> sendPasswordResetEmail({required String email}) async {
    if (!configured) throw const SupabaseNotConfiguredException();
    lastResetEmail = email.trim();
  }

  @override
  Future<void> signInWithGoogle() async {
    throw UnimplementedError();
  }

  @override
  Future<void> signOut() async {
    signOutCalls++;
    _user = null;
    _controller.add(null);
  }

  @override
  Future<void> updateUserDisplayName(String displayName) async {
    if (_user != null) {
      _user = AuthUserSummary(
        id: _user!.id,
        email: _user!.email,
        displayName: displayName,
      );
      _controller.add(_user);
    }
  }
}

void main() {
  group('AuthValidators', () {
    final en = AppStrings.of(AppLocales.english);

    test('validates email format', () {
      expect(AuthValidators.validateEmail('', en), isNotNull);
      expect(AuthValidators.validateEmail('invalid-email', en), isNotNull);
      expect(AuthValidators.validateEmail('sleep@nidraquell.app', en), isNull);
    });

    test('validates strong password rules', () {
      expect(
        AuthValidators.validateNewPassword('short', en),
        en.passwordTooShort,
      );
      expect(
        AuthValidators.validateNewPassword('lowercase1', en),
        en.passwordNeedsUpper,
      );
      expect(
        AuthValidators.validateNewPassword('UPPERCASE1', en),
        en.passwordNeedsLower,
      );
      expect(
        AuthValidators.validateNewPassword('NoDigitsHere', en),
        en.passwordNeedsDigit,
      );
      expect(AuthValidators.validateNewPassword('CalmNight1', en), isNull);
    });

    test('validates confirm password match', () {
      expect(
        AuthValidators.validateConfirmPassword('CalmNight2', 'CalmNight1', en),
        en.passwordsDoNotMatch,
      );
      expect(
        AuthValidators.validateConfirmPassword('CalmNight1', 'CalmNight1', en),
        isNull,
      );
    });
  });

  group('Onboarding & Language Selection', () {
    testWidgets('English/Hindi selection updates UI and persists', (
      WidgetTester tester,
    ) async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
            appInitialLocationProvider.overrideWithValue(
              AppRoutes.languageSelection,
            ),
            enforceAuthGuardProvider.overrideWithValue(false),
          ],
          child: const NidraquellApp(),
        ),
      );
      await tester.pump();

      expect(find.text('Choose Your Language'), findsOneWidget);

      await tester.tap(find.text('हिन्दी (Hindi)'));
      await tester.pump();

      expect(find.text('अपनी भाषा चुनें'), findsOneWidget);
      expect(prefs.getString('nidraquell_locale_code'), 'hi');
    });

    testWidgets(
      'Splash routes authenticated user straight to Home (persistence)',
      (WidgetTester tester) async {
        SharedPreferences.setMockInitialValues({});
        final prefs = await SharedPreferences.getInstance();
        final repo = _TestAuthRepository(
          initialUser: const AuthUserSummary(
            id: 'usr_persisted',
            email: 'member@nidraquell.app',
          ),
        );

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              sharedPreferencesProvider.overrideWithValue(prefs),
              authRepositoryProvider.overrideWithValue(repo),
              appInitialLocationProvider.overrideWithValue(AppRoutes.splash),
            ],
            child: const NidraquellApp(),
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(seconds: 1));
        await tester.pump();

        expect(find.text('Restorative Sleep Wellness'), findsOneWidget);
      },
    );

    testWidgets('Splash routes fresh user to Welcome screen', (
      WidgetTester tester,
    ) async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final repo = _TestAuthRepository(configured: false);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
            authRepositoryProvider.overrideWithValue(repo),
            appInitialLocationProvider.overrideWithValue(AppRoutes.splash),
          ],
          child: const NidraquellApp(),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      await tester.pump();

      expect(find.text('Welcome to Deeper Rest'), findsOneWidget);
    });
  });

  group('Auth Flows', () {
    testWidgets(
      'Unconfigured Supabase shows setup notice and refuses fake auth',
      (WidgetTester tester) async {
        SharedPreferences.setMockInitialValues({});
        final prefs = await SharedPreferences.getInstance();
        final repo = _TestAuthRepository(configured: false);

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              sharedPreferencesProvider.overrideWithValue(prefs),
              authRepositoryProvider.overrideWithValue(repo),
              appInitialLocationProvider.overrideWithValue(AppRoutes.login),
            ],
            child: const NidraquellApp(),
          ),
        );
        await tester.pump();

        expect(find.text('Supabase Not Configured'), findsOneWidget);

        final fields = find.byType(TextField);
        await tester.enterText(fields.at(0), 'user@nidraquell.app');
        await tester.enterText(fields.at(1), 'CalmNight1');
        final loginBtn = find.text('Log In').last;
        await tester.ensureVisible(loginBtn);
        await tester.tap(loginBtn);
        await tester.pump();

        expect(
          find.textContaining('Supabase is not configured'),
          findsOneWidget,
        );
        expect(repo.currentUser, isNull);
      },
    );

    testWidgets('Registration flow validates and displays email verification', (
      WidgetTester tester,
    ) async {
      tester.view.physicalSize = const Size(412, 915);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final repo = _TestAuthRepository(requireVerificationOnSignUp: true);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
            authRepositoryProvider.overrideWithValue(repo),
            appInitialLocationProvider.overrideWithValue(AppRoutes.signUp),
          ],
          child: const NidraquellApp(),
        ),
      );
      await tester.pump();

      final fields = find.byType(TextField);
      await tester.enterText(fields.at(0), 'new@nidraquell.app');
      await tester.enterText(fields.at(1), 'Aarav Sharma');
      await tester.enterText(fields.at(2), '+919876543210');

      // Select an 18+ Date of Birth and confirm age checkbox.
      await tester.ensureVisible(
        find.text('Select Date of Birth (18+ required)'),
      );
      await tester.tap(find.text('Select Date of Birth (18+ required)'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.byType(CheckboxListTile));
      await tester.tap(find.byType(CheckboxListTile));
      await tester.pump();

      await tester.ensureVisible(fields.at(3));
      await tester.enterText(fields.at(3), 'CalmNight1');
      await tester.ensureVisible(fields.at(4));
      await tester.enterText(fields.at(4), 'CalmNight1');
      await tester.pump();

      final createBtn = find.widgetWithText(NidraquellButton, 'Create Account');
      await tester.ensureVisible(createBtn);
      await tester.tap(createBtn);
      await tester.pump();
      await tester.pumpAndSettle();

      expect(find.text('Verify Your Email Address'), findsOneWidget);
    });

    testWidgets('Password reset sends reset request via repository', (
      WidgetTester tester,
    ) async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final repo = _TestAuthRepository();

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
            authRepositoryProvider.overrideWithValue(repo),
            appInitialLocationProvider.overrideWithValue(
              AppRoutes.forgotPassword,
            ),
          ],
          child: const NidraquellApp(),
        ),
      );
      await tester.pump();

      await tester.enterText(find.byType(TextField), 'reset@nidraquell.app');
      await tester.tap(find.text('Send Reset Link'));
      await tester.pump();

      expect(repo.lastResetEmail, 'reset@nidraquell.app');
      expect(find.text('Check Your Email'), findsOneWidget);
    });

    testWidgets('Login and Logout update session state cleanly', (
      WidgetTester tester,
    ) async {
      SharedPreferences.setMockInitialValues({
        'nidraquell_onboarding_completed': true,
      });
      final prefs = await SharedPreferences.getInstance();
      final repo = _TestAuthRepository();

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
            authRepositoryProvider.overrideWithValue(repo),
            appInitialLocationProvider.overrideWithValue(AppRoutes.login),
          ],
          child: const NidraquellApp(),
        ),
      );
      await tester.pump();

      final fields = find.byType(TextField);
      await tester.enterText(fields.at(0), 'member@nidraquell.app');
      await tester.enterText(fields.at(1), 'CalmNight1');
      final loginBtn = find.text('Log In').last;
      await tester.ensureVisible(loginBtn);
      await tester.tap(loginBtn);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(repo.currentUser?.email, 'member@nidraquell.app');

      // Navigate to Profile tab and tap Logout.
      await tester.tap(find.text('Profile'));
      await tester.pump(const Duration(milliseconds: 300));
      final logoutBtn = find.text('Logout');
      expect(logoutBtn, findsOneWidget);
      await tester.ensureVisible(logoutBtn);
      await tester.tap(logoutBtn);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(repo.signOutCalls, 1);
      expect(repo.currentUser, isNull);
    });
  });

  group('OnboardingController persistence', () {
    test(
      'saveProfile clears ageGroup and resetOnboarding clears prefs',
      () async {
        SharedPreferences.setMockInitialValues({});
        final prefs = await SharedPreferences.getInstance();
        final container = ProviderContainer(
          overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
        );
        addTearDown(container.dispose);

        final notifier = container.read(onboardingControllerProvider.notifier);
        await notifier.toggleSleepGoal('fall_asleep_faster');
        await notifier.saveProfile(displayName: 'Asha', ageGroup: '25–34');
        await notifier.completeOnboarding();

        expect(container.read(onboardingControllerProvider).ageGroup, '25–34');
        expect(prefs.getString('nidraquell_age_group'), '25–34');

        await notifier.saveProfile(displayName: 'Asha', ageGroup: null);
        expect(container.read(onboardingControllerProvider).ageGroup, isNull);
        expect(prefs.getString('nidraquell_age_group'), isNull);

        await notifier.resetOnboarding();
        final reset = container.read(onboardingControllerProvider);
        expect(reset.completed, isFalse);
        expect(reset.sleepGoals, isEmpty);
        expect(reset.displayName, isEmpty);
        expect(prefs.getBool('nidraquell_onboarding_completed'), isFalse);
        expect(prefs.getStringList('nidraquell_sleep_goals'), isNull);
        expect(prefs.getString('nidraquell_display_name'), isNull);
      },
    );
  });
}
