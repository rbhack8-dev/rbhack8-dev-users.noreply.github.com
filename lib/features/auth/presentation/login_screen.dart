import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/router/app_routes.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/l10n/app_locale_provider.dart';
import '../../../core/l10n/app_strings.dart';
import '../../../core/responsive/responsive_layout.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/validation/auth_validators.dart';
import '../../../shared/widgets/nidraquell_button.dart';
import '../../../shared/widgets/nidraquell_card.dart';
import '../../../shared/widgets/nidraquell_text_field.dart';
import '../../profile/presentation/profile_controller.dart';
import 'auth_controller.dart';

/// 11. Login screen backed by real Supabase Auth (no fake auth).
class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  bool _obscurePassword = true;
  String? _emailError;
  String? _passwordError;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final strings = AppStrings.of(ref.read(appLocaleProvider));
    final emailErr = AuthValidators.validateEmail(
      _emailController.text,
      strings,
    );
    final passErr = AuthValidators.validateLoginPassword(
      _passwordController.text,
      strings,
    );

    setState(() {
      _emailError = emailErr;
      _passwordError = passErr;
    });
    if (emailErr != null || passErr != null) {
      return;
    }

    final ok = await ref
        .read(authControllerProvider.notifier)
        .signIn(
          email: _emailController.text,
          password: _passwordController.text,
        );

    if (!mounted || !ok) return;

    final user = ref.read(authControllerProvider).user;
    if (user != null && !user.emailConfirmed) {
      context.go(AppRoutes.verifyEmail);
      return;
    }

    await ref.read(profileControllerProvider.notifier).load();
    if (!mounted) return;
    final profile = ref.read(profileControllerProvider).profile;
    // Admins and completed returning users always go straight to Home.
    if (profile != null &&
        profile.role != 'admin' &&
        !profile.subscriptionStepCompleted) {
      if (!profile.termsAccepted) {
        context.go(AppRoutes.termsAcceptance);
      } else if (!profile.privacyAccepted) {
        context.go(AppRoutes.privacyAcceptance);
      } else if (!profile.onboardingCompleted) {
        context.go(AppRoutes.languageSelection);
      } else {
        context.go(AppRoutes.subscriptions);
      }
    } else {
      context.go(AppRoutes.home);
    }
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(ref.watch(appLocaleProvider));
    final authState = ref.watch(authControllerProvider);
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(title: Text(strings.loginTitle)),
      body: SafeArea(
        child: SingleChildScrollView(
          child: ResponsiveContentContainer(
            maxWidth: AppConstants.maxFormWidth,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Padding(
                    padding: const EdgeInsets.only(bottom: AppSpacing.md),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(14),
                      child: Image.asset(
                        'assets/images/nidraquell_logo.png',
                        width: 200,
                        fit: BoxFit.contain,
                        semanticLabel: 'Nidraquell',
                      ),
                    ),
                  ),
                ),
                Semantics(
                  header: true,
                  child: Text(
                    strings.loginTitle,
                    style: textTheme.headlineMedium,
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(strings.loginSubtitle, style: textTheme.bodyMedium),
                const SizedBox(height: AppSpacing.lg),
                if (!authState.isConfigured) ...[
                  NidraquellCard(
                    variant: NidraquellCardVariant.outlined,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            ExcludeSemantics(
                              child: Icon(
                                Icons.info_outline_rounded,
                                color: scheme.secondary,
                                size: 20,
                              ),
                            ),
                            const SizedBox(width: AppSpacing.xs),
                            Expanded(
                              child: Text(
                                strings.supabaseNotConfiguredTitle,
                                style: textTheme.titleSmall?.copyWith(
                                  color: scheme.secondary,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        Text(
                          strings.supabaseNotConfiguredBody,
                          style: textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                ],
                NidraquellTextField(
                  label: strings.emailLabel,
                  hintText: strings.emailHint,
                  controller: _emailController,
                  errorText: _emailError,
                  keyboardType: TextInputType.emailAddress,
                  textInputAction: TextInputAction.next,
                  prefixIcon: Icons.email_outlined,
                  onChanged: (_) {
                    if (_emailError != null) {
                      setState(() => _emailError = null);
                    }
                  },
                ),
                const SizedBox(height: AppSpacing.md),
                NidraquellTextField(
                  label: strings.passwordLabel,
                  controller: _passwordController,
                  errorText: _passwordError,
                  obscureText: _obscurePassword,
                  textInputAction: TextInputAction.done,
                  prefixIcon: Icons.lock_outline_rounded,
                  suffixIcon: IconButton(
                    tooltip: _obscurePassword
                        ? 'Show password'
                        : 'Hide password',
                    icon: Icon(
                      _obscurePassword
                          ? Icons.visibility_outlined
                          : Icons.visibility_off_outlined,
                    ),
                    onPressed: () =>
                        setState(() => _obscurePassword = !_obscurePassword),
                  ),
                  onChanged: (_) {
                    if (_passwordError != null) {
                      setState(() => _passwordError = null);
                    }
                  },
                ),
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton(
                    onPressed: () => context.push(AppRoutes.forgotPassword),
                    child: Text(strings.forgotPasswordLink),
                  ),
                ),
                if (authState.errorMessage != null) ...[
                  const SizedBox(height: AppSpacing.xs),
                  Semantics(
                    liveRegion: true,
                    child: Text(
                      authState.errorMessage!,
                      style: textTheme.bodyMedium?.copyWith(
                        color: scheme.error,
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: AppSpacing.md),
                NidraquellButton(
                  label: strings.loginBtn,
                  variant: NidraquellButtonVariant.gold,
                  fullWidth: true,
                  isLoading: authState.isLoading,
                  onPressed: _submit,
                ),
                if (authState.isGoogleSignInEnabled) ...[
                  const SizedBox(height: AppSpacing.md),
                  Center(
                    child: Text(strings.orDivider, style: textTheme.labelSmall),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  NidraquellButton(
                    label: strings.googleSignInBtn,
                    variant: NidraquellButtonVariant.secondary,
                    fullWidth: true,
                    onPressed: () => ref
                        .read(authControllerProvider.notifier)
                        .signInWithGoogle(),
                  ),
                ],
                const SizedBox(height: AppSpacing.md),
                NidraquellButton(
                  label: strings.switchToSignUp,
                  variant: NidraquellButtonVariant.ghost,
                  fullWidth: true,
                  onPressed: () => context.pushReplacement(AppRoutes.signUp),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
