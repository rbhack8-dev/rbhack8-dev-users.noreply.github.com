/// Environment-driven Supabase configuration.
///
/// Credentials are NEVER hardcoded. Supply them at build/run time using
/// `--dart-define` (or `--dart-define-from-file=.env.json`):
///
/// ```sh
/// flutter run \
///   --dart-define=SUPABASE_URL=https://<project-ref>.supabase.co \
///   --dart-define=SUPABASE_PUBLISHABLE_KEY=<your-publishable-key>
/// ```
///
/// Legacy `SUPABASE_ANON_KEY` is also accepted as a fallback if
/// `SUPABASE_PUBLISHABLE_KEY` is not set.
abstract final class SupabaseConfig {
  static const String url = String.fromEnvironment('SUPABASE_URL');

  static const String _publishableKey = String.fromEnvironment(
    'SUPABASE_PUBLISHABLE_KEY',
  );

  static const String _legacyAnonKey = String.fromEnvironment(
    'SUPABASE_ANON_KEY',
  );

  static const String authRedirectUrl = String.fromEnvironment(
    'SUPABASE_AUTH_REDIRECT_URL',
    defaultValue: 'com.nidraquell.app://login-callback',
  );

  /// Google Sign-In is disabled by default unless explicitly opted in and
  /// configured in Supabase Auth + native platform settings.
  static const bool enableGoogleSignIn = bool.fromEnvironment(
    'ENABLE_GOOGLE_SIGN_IN',
  );

  static String get clientKey =>
      _publishableKey.isNotEmpty ? _publishableKey : _legacyAnonKey;

  static bool get isConfigured => url.isNotEmpty && clientKey.isNotEmpty;
}
