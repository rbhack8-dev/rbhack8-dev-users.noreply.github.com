import 'dart:async';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/config/supabase_config.dart';

/// Thrown when an auth operation is attempted without Supabase environment
/// configuration (`SUPABASE_URL` and `SUPABASE_PUBLISHABLE_KEY` /
/// `SUPABASE_ANON_KEY`).
class SupabaseNotConfiguredException implements Exception {
  const SupabaseNotConfiguredException();

  @override
  String toString() =>
      'Supabase is not configured. Provide SUPABASE_URL and SUPABASE_PUBLISHABLE_KEY via --dart-define.';
}

/// Minimal authenticated user projection decoupled from SDK internals.
class AuthUserSummary {
  const AuthUserSummary({
    required this.id,
    required this.email,
    this.displayName,
    this.emailConfirmed = true,
  });

  final String id;
  final String email;
  final String? displayName;
  final bool emailConfirmed;
}

/// Outcome returned from sign-up so the UI can distinguish between an
/// immediate authenticated session and a pending email verification flow.
class SignUpOutcome {
  const SignUpOutcome({required this.requiresEmailVerification, this.user});

  final bool requiresEmailVerification;
  final AuthUserSummary? user;
}

/// Contract for real authentication operations.
abstract class AuthRepository {
  bool get isConfigured;
  bool get isGoogleSignInEnabled;
  AuthUserSummary? get currentUser;
  Stream<AuthUserSummary?> get authStateChanges;

  Future<SignUpOutcome> signUpWithEmail({
    required String email,
    required String password,
    String? dateOfBirthIso,
    String? fullName,
    String? mobileNumber,
    Map<String, dynamic>? onboardingAnswers,
  });

  Future<AuthUserSummary> signInWithEmail({
    required String email,
    required String password,
  });

  Future<void> sendPasswordResetEmail({required String email});

  Future<void> signInWithGoogle();

  Future<void> signOut();

  Future<void> updateUserDisplayName(String displayName);
}

/// Production authentication repository backed by Supabase Auth.
///
/// Never simulates authentication when unconfigured — operations fail fast
/// with [SupabaseNotConfiguredException].
class SupabaseAuthRepository implements AuthRepository {
  SupabaseAuthRepository({this.client});

  final SupabaseClient? client;

  @override
  bool get isConfigured => client != null && SupabaseConfig.isConfigured;

  @override
  bool get isGoogleSignInEnabled =>
      isConfigured && SupabaseConfig.enableGoogleSignIn;

  SupabaseClient _requireClient() {
    final active = client;
    if (active == null || !SupabaseConfig.isConfigured) {
      throw const SupabaseNotConfiguredException();
    }
    return active;
  }

  AuthUserSummary? _mapUser(User? user) {
    if (user == null) return null;
    final metaName = user.userMetadata?['display_name'];
    return AuthUserSummary(
      id: user.id,
      email: user.email ?? '',
      displayName: metaName is String && metaName.isNotEmpty ? metaName : null,
      emailConfirmed: user.emailConfirmedAt != null,
    );
  }

  @override
  AuthUserSummary? get currentUser {
    final active = client;
    if (active == null) return null;
    return _mapUser(active.auth.currentUser);
  }

  @override
  Stream<AuthUserSummary?> get authStateChanges {
    final active = client;
    if (active == null) {
      return const Stream<AuthUserSummary?>.empty();
    }
    return active.auth.onAuthStateChange.map(
      (event) => _mapUser(event.session?.user),
    );
  }

  @override
  Future<SignUpOutcome> signUpWithEmail({
    required String email,
    required String password,
    String? dateOfBirthIso,
    String? fullName,
    String? mobileNumber,
    Map<String, dynamic>? onboardingAnswers,
  }) async {
    final active = _requireClient();
    final metadata = <String, dynamic>{
      if (dateOfBirthIso != null && dateOfBirthIso.isNotEmpty)
        'date_of_birth': dateOfBirthIso,
      if (fullName != null && fullName.trim().isNotEmpty) ...{
        'full_name': fullName.trim(),
        'display_name': fullName.trim(),
      },
      if (mobileNumber != null && mobileNumber.trim().isNotEmpty)
        'mobile_number': mobileNumber.trim(),
      if (onboardingAnswers != null && onboardingAnswers.isNotEmpty)
        'onboarding_answers': onboardingAnswers,
    };
    final response = await active.auth.signUp(
      email: email.trim(),
      password: password,
      data: metadata.isEmpty ? null : metadata,
      emailRedirectTo: SupabaseConfig.authRedirectUrl,
    );
    return SignUpOutcome(
      requiresEmailVerification: response.session == null,
      user: _mapUser(response.user),
    );
  }

  @override
  Future<AuthUserSummary> signInWithEmail({
    required String email,
    required String password,
  }) async {
    final active = _requireClient();
    final response = await active.auth.signInWithPassword(
      email: email.trim(),
      password: password,
    );
    final mapped = _mapUser(response.user);
    if (mapped == null) {
      throw const AuthException('Unable to retrieve signed-in account.');
    }
    return mapped;
  }

  @override
  Future<void> sendPasswordResetEmail({required String email}) async {
    final active = _requireClient();
    await active.auth.resetPasswordForEmail(
      email.trim(),
      redirectTo: SupabaseConfig.authRedirectUrl,
    );
  }

  @override
  Future<void> signInWithGoogle() async {
    final active = _requireClient();
    if (!SupabaseConfig.enableGoogleSignIn) {
      throw const AuthException(
        'Google Sign-In is disabled. Configure Google OAuth in Supabase and set ENABLE_GOOGLE_SIGN_IN=true.',
      );
    }
    await active.auth.signInWithOAuth(
      OAuthProvider.google,
      redirectTo: SupabaseConfig.authRedirectUrl,
    );
  }

  @override
  Future<void> signOut() async {
    final active = client;
    if (active == null) return;
    await active.auth.signOut();
  }

  @override
  Future<void> updateUserDisplayName(String displayName) async {
    final active = client;
    if (active == null || active.auth.currentUser == null) return;
    await active.auth.updateUser(
      UserAttributes(data: {'display_name': displayName.trim()}),
    );
  }
}
