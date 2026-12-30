# NIDRAQUELL — Supabase Authentication Setup

NIDRAQUELL uses **real Supabase Authentication** with **no hardcoded credentials** and **no fake/mock login** in application code.

## 1. Create a Supabase Project

1. Go to [Supabase Dashboard](https://supabase.com/dashboard) and create a project.
2. Copy your **Project URL** (`https://<project-ref>.supabase.co`).
3. Copy your **Publishable key** (recommended) or legacy `anon` public key.
   - **Never** embed `service_role` or secret keys in the Flutter client.

## 2. Configure Auth Redirect URLs

In **Authentication → URL Configuration**, add the mobile deep-link redirect URL:

```text
com.nidraquell.app://login-callback
```

Make sure **Email** provider is enabled under **Authentication → Providers**.

## 3. Run the App With Environment Configuration

Pass credentials at build/run time using `--dart-define`:

```sh
cd nidraquell
flutter run \
  --dart-define=SUPABASE_URL=https://<project-ref>.supabase.co \
  --dart-define=SUPABASE_PUBLISHABLE_KEY=<your-publishable-key>
```

Or store them locally in an **uncommitted** `.env.json` file (ensure `.env.json` is listed in `.gitignore`):

```json
{
  "SUPABASE_URL": "https://<project-ref>.supabase.co",
  "SUPABASE_PUBLISHABLE_KEY": "<your-publishable-key>",
  "SUPABASE_AUTH_REDIRECT_URL": "com.nidraquell.app://login-callback",
  "ENABLE_GOOGLE_SIGN_IN": false
}
```

Then run:

```sh
flutter run --dart-define-from-file=.env.json
```

Legacy `SUPABASE_ANON_KEY` is also accepted as a fallback if `SUPABASE_PUBLISHABLE_KEY` is omitted.

## 4. Optional: Google Sign-In

Google Sign-In is **disabled by default** (`ENABLE_GOOGLE_SIGN_IN=false`) and only shown in the UI when both Supabase and Google OAuth are explicitly configured:

1. Enable **Google** in Supabase Dashboard → **Authentication → Providers**.
2. Add your OAuth Client ID and Client Secret in Supabase.
3. Configure the redirect URL (`com.nidraquell.app://login-callback`) in Android (`AndroidManifest.xml`) and iOS (`Info.plist`).
4. Run with `--dart-define=ENABLE_GOOGLE_SIGN_IN=true`.

## 5. Deep-Link Configuration (Android & iOS)

- **Android** (`android/app/src/main/AndroidManifest.xml`): add an intent filter inside `<activity>` for scheme `com.nidraquell.app` and host `login-callback`.
- **iOS** (`ios/Runner/Info.plist`): register URL scheme `com.nidraquell.app` under `CFBundleURLTypes`.
