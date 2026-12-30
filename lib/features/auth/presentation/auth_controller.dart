import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/config/supabase_config.dart';
import '../../../core/storage/preferences_provider.dart';
import '../data/auth_repository.dart';

/// Provider supplying the initialized [SupabaseClient] when configured.
/// Overridden in `main.dart` only after `Supabase.initialize` succeeds.
final supabaseClientProvider = Provider<SupabaseClient?>((ref) => null);

/// Provider supplying the [AuthRepository] used by controllers and widgets.
final authRepositoryProvider = Provider<AuthRepository>((ref) {
  final client = ref.watch(supabaseClientProvider);
  return SupabaseAuthRepository(client: client);
});

class AuthSessionState {
  const AuthSessionState({
    this.user,
    this.isConfigured = false,
    this.isGoogleSignInEnabled = false,
    this.isLoading = false,
    this.errorMessage,
    this.infoMessage,
  });

  final AuthUserSummary? user;
  final bool isConfigured;
  final bool isGoogleSignInEnabled;
  final bool isLoading;
  final String? errorMessage;
  final String? infoMessage;

  bool get isAuthenticated => user != null;

  AuthSessionState copyWith({
    AuthUserSummary? user,
    bool clearUser = false,
    bool? isConfigured,
    bool? isGoogleSignInEnabled,
    bool? isLoading,
    String? errorMessage,
    bool clearError = false,
    String? infoMessage,
    bool clearInfo = false,
  }) {
    return AuthSessionState(
      user: clearUser ? null : (user ?? this.user),
      isConfigured: isConfigured ?? this.isConfigured,
      isGoogleSignInEnabled:
          isGoogleSignInEnabled ?? this.isGoogleSignInEnabled,
      isLoading: isLoading ?? this.isLoading,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      infoMessage: clearInfo ? null : (infoMessage ?? this.infoMessage),
    );
  }
}

/// Manages authentication state and delegates real auth calls to
/// [AuthRepository].
class AuthController extends Notifier<AuthSessionState> {
  StreamSubscription<AuthUserSummary?>? _subscription;

  @override
  AuthSessionState build() {
    final repo = ref.watch(authRepositoryProvider);

    _subscription?.cancel();
    _subscription = repo.authStateChanges.listen((user) {
      state = state.copyWith(user: user, clearUser: user == null);
    });

    ref.onDispose(() {
      _subscription?.cancel();
    });

    return AuthSessionState(
      user: repo.currentUser,
      isConfigured: repo.isConfigured || SupabaseConfig.isConfigured,
      isGoogleSignInEnabled: repo.isGoogleSignInEnabled,
    );
  }

  void clearMessages() {
    state = state.copyWith(clearError: true, clearInfo: true);
  }

  Future<SignUpOutcome?> signUp({
    required String email,
    required String password,
    String? dateOfBirthIso,
    String? fullName,
    String? mobileNumber,
    Map<String, dynamic>? onboardingAnswers,
  }) async {
    final repo = ref.read(authRepositoryProvider);
    state = state.copyWith(isLoading: true, clearError: true, clearInfo: true);
    try {
      final outcome = await repo.signUpWithEmail(
        email: email,
        password: password,
        dateOfBirthIso: dateOfBirthIso,
        fullName: fullName,
        mobileNumber: mobileNumber,
        onboardingAnswers: onboardingAnswers,
      );
      state = state.copyWith(
        isLoading: false,
        user: outcome.requiresEmailVerification ? null : outcome.user,
      );
      return outcome;
    } on SupabaseNotConfiguredException catch (e) {
      state = state.copyWith(isLoading: false, errorMessage: e.toString());
      return null;
    } on AuthException catch (e) {
      state = state.copyWith(isLoading: false, errorMessage: e.message);
      return null;
    } catch (_) {
      state = state.copyWith(
        isLoading: false,
        errorMessage:
            'Unable to create your account right now. Please try again.',
      );
      return null;
    }
  }

  Future<bool> signIn({required String email, required String password}) async {
    final repo = ref.read(authRepositoryProvider);
    state = state.copyWith(isLoading: true, clearError: true, clearInfo: true);
    try {
      final user = await repo.signInWithEmail(email: email, password: password);
      state = state.copyWith(isLoading: false, user: user);
      return true;
    } on SupabaseNotConfiguredException catch (e) {
      state = state.copyWith(isLoading: false, errorMessage: e.toString());
      return false;
    } on AuthException catch (e) {
      state = state.copyWith(isLoading: false, errorMessage: e.message);
      return false;
    } catch (_) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: 'Unable to sign in right now. Please check your connection and try again.',
      );
      return false;
    }
  }

  Future<bool> sendPasswordReset({required String email}) async {
    final repo = ref.read(authRepositoryProvider);
    state = state.copyWith(isLoading: true, clearError: true, clearInfo: true);
    try {
      await repo.sendPasswordResetEmail(email: email);
      state = state.copyWith(isLoading: false);
      return true;
    } on SupabaseNotConfiguredException catch (e) {
      state = state.copyWith(isLoading: false, errorMessage: e.toString());
      return false;
    } on AuthException catch (e) {
      state = state.copyWith(isLoading: false, errorMessage: e.message);
      return false;
    } catch (_) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: 'Could not send reset email right now. Please try again.',
      );
      return false;
    }
  }

  Future<bool> signInWithGoogle() async {
    final repo = ref.read(authRepositoryProvider);
    state = state.copyWith(isLoading: true, clearError: true, clearInfo: true);
    try {
      await repo.signInWithGoogle();
      state = state.copyWith(isLoading: false);
      return true;
    } on SupabaseNotConfiguredException catch (e) {
      state = state.copyWith(isLoading: false, errorMessage: e.toString());
      return false;
    } on AuthException catch (e) {
      state = state.copyWith(isLoading: false, errorMessage: e.message);
      return false;
    } catch (_) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: 'Google Sign-In could not be started.',
      );
      return false;
    }
  }

  Future<void> signOut() async {
    final repo = ref.read(authRepositoryProvider);
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      await repo.signOut();
      // Clear local cached user/onboarding state so previous user data never flashes.
      final prefs = ref.read(sharedPreferencesProvider);
      await prefs?.clear();
      state = state.copyWith(isLoading: false, clearUser: true);
    } on AuthException catch (e) {
      state = state.copyWith(isLoading: false, errorMessage: e.message);
    } catch (_) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: 'Failed to sign out. Please try again.',
      );
    }
  }

  Future<void> updateDisplayName(String displayName) async {
    final repo = ref.read(authRepositoryProvider);
    try {
      await repo.updateUserDisplayName(displayName);
      final current = state.user;
      if (current != null) {
        state = state.copyWith(
          user: AuthUserSummary(
            id: current.id,
            email: current.email,
            displayName: displayName.trim(),
          ),
        );
      }
    } catch (_) {
      // Non-fatal: display name is still saved locally in onboarding prefs.
    }
  }
}

final authControllerProvider =
    NotifierProvider<AuthController, AuthSessionState>(AuthController.new);
