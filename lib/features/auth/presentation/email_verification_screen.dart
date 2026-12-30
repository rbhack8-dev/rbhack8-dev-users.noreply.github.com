import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../app/router/app_routes.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/responsive/responsive_layout.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../shared/widgets/nidraquell_button.dart';
import '../../../shared/widgets/nidraquell_card.dart';
import 'auth_controller.dart';

/// Step 2 — Email Verification waiting screen.
/// Allows advancing to Step 3 (Terms & Conditions) ONLY after `emailConfirmedAt != null`.
class EmailVerificationScreen extends ConsumerStatefulWidget {
  const EmailVerificationScreen({super.key});

  @override
  ConsumerState<EmailVerificationScreen> createState() =>
      _EmailVerificationScreenState();
}

class _EmailVerificationScreenState
    extends ConsumerState<EmailVerificationScreen> {
  bool _checking = false;
  bool _resending = false;
  String? _statusMessage;
  bool _isError = false;

  Future<void> _checkVerified() async {
    final client = ref.read(supabaseClientProvider);
    if (client == null) {
      setState(() {
        _statusMessage = 'Supabase is not configured.';
        _isError = true;
      });
      return;
    }
    setState(() {
      _checking = true;
      _statusMessage = null;
      _isError = false;
    });
    try {
      final res = await client.auth.refreshSession();
      final confirmed = res.user?.emailConfirmedAt != null;
      if (!mounted) return;
      if (confirmed) {
        context.go(AppRoutes.termsAcceptance);
      } else {
        setState(() {
          _statusMessage = 'Your email is not verified yet. Please click the link sent to your inbox first.';
          _isError = true;
        });
      }
    } on AuthException catch (e) {
      if (mounted) {
        setState(() {
          _statusMessage = e.message;
          _isError = true;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _statusMessage = 'Could not verify right now. Please confirm the link in your email and sign in.';
          _isError = true;
        });
      }
    } finally {
      if (mounted) setState(() => _checking = false);
    }
  }

  Future<void> _resendEmail() async {
    final client = ref.read(supabaseClientProvider);
    final email = ref.read(authControllerProvider).user?.email ?? '';
    if (client == null || email.isEmpty) {
      setState(() {
        _statusMessage = 'Please return to Login and try again.';
        _isError = true;
      });
      return;
    }
    setState(() {
      _resending = true;
      _statusMessage = null;
      _isError = false;
    });
    try {
      await client.auth.resend(type: OtpType.signup, email: email);
      if (mounted) {
        setState(() {
          _statusMessage = 'Verification email sent to $email.';
          _isError = false;
        });
      }
    } on AuthException catch (e) {
      if (mounted) {
        setState(() {
          _statusMessage = e.message;
          _isError = true;
        });
      }
    } finally {
      if (mounted) setState(() => _resending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final email = ref.watch(authControllerProvider).user?.email;

    return Scaffold(
      appBar: AppBar(title: const Text('Verify Email')),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            child: ResponsiveContentContainer(
              maxWidth: AppConstants.maxFormWidth,
              child: NidraquellCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Icon(
                      Icons.mark_email_unread_outlined,
                      size: 56,
                      color: scheme.secondary,
                    ),
                    const SizedBox(height: AppSpacing.md),
                    Text(
                      'Verify Your Email Address',
                      style: textTheme.headlineSmall,
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Text(
                      email != null && email.isNotEmpty
                          ? 'We sent a verification link to $email. Click the link in your inbox, then tap below to continue.'
                          : 'Click the verification link sent to your email address, then tap below to continue.',
                      style: textTheme.bodyMedium,
                      textAlign: TextAlign.center,
                    ),
                    if (_statusMessage != null) ...[
                      const SizedBox(height: AppSpacing.md),
                      Text(
                        _statusMessage!,
                        style: textTheme.bodySmall?.copyWith(
                          color: _isError ? scheme.error : scheme.secondary,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ],
                    const SizedBox(height: AppSpacing.lg),
                    NidraquellButton(
                      label: "I've Verified — Continue",
                      variant: NidraquellButtonVariant.gold,
                      fullWidth: true,
                      isLoading: _checking,
                      onPressed: _checkVerified,
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    NidraquellButton(
                      label: 'Resend Verification Email',
                      variant: NidraquellButtonVariant.secondary,
                      fullWidth: true,
                      isLoading: _resending,
                      onPressed: _resendEmail,
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    TextButton(
                      onPressed: () => context.go(AppRoutes.login),
                      child: const Text('Back to Login'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
