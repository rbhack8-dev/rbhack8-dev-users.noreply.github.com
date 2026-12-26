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
import '../../../shared/widgets/somniva_button.dart';
import '../../../shared/widgets/somniva_card.dart';
import '../../../shared/widgets/somniva_text_field.dart';
import '../../onboarding/presentation/onboarding_controller.dart';
import 'auth_controller.dart';

/// 10. Sign up screen backed by real Supabase Auth (no fake auth).
class SignUpScreen extends ConsumerStatefulWidget {
  const SignUpScreen({super.key});

  @override
  ConsumerState<SignUpScreen> createState() => _SignUpScreenState();
}

class _SignUpScreenState extends ConsumerState<SignUpScreen> {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmController = TextEditingController();

  bool _obscurePassword = true;
  bool _obscureConfirm = true;
  bool _verificationSent = false;

  String? _emailError;
  String? _passwordError;
  String? _confirmError;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final strings = AppStrings.of(ref.read(appLocaleProvider));
    final emailErr = AuthValidators.validateEmail(
      _emailController.text,
      strings,
    );
    final passErr = AuthValidators.validateNewPassword(
      _passwordController.text,
      strings,
    );
    final confirmErr = AuthValidators.validateConfirmPassword(
      _confirmController.text,
      _passwordController.text,
      strings,
    );

    setState(() {
      _emailError = emailErr;
      _passwordError = passErr;
      _confirmError = confirmErr;
    });
    if (emailErr != null || passErr != null || confirmErr != null) {
      return;
    }

    final outcome = await ref
        .read(authControllerProvider.notifier)
        .signUp(
          email: _emailController.text,
          password: _passwordController.text,
        );

    if (!mounted || outcome == null) return;

    if (outcome.requiresEmailVerification) {
      setState(() => _verificationSent = true);
    } else {
      context.push(AppRoutes.profileSetup);
    }
  }

  Future<void> _previewWithoutSignIn() async {
    await ref.read(onboardingControllerProvider.notifier).completeOnboarding();
    if (mounted) {
      context.push(AppRoutes.profileSetup);
    }
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(ref.watch(appLocaleProvider));
    final authState = ref.watch(authControllerProvider);
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(title: Text(strings.signUpTitle)),
      body: SafeArea(
        child: SingleChildScrollView(
          child: ResponsiveContentContainer(
            maxWidth: AppConstants.maxFormWidth,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Semantics(
                  header: true,
                  child: Text(
                    strings.signUpTitle,
                    style: textTheme.headlineMedium,
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(strings.signUpSubtitle, style: textTheme.bodyMedium),
                const SizedBox(height: AppSpacing.lg),
                if (!authState.isConfigured) ...[
                  SomnivaCard(
                    variant: SomnivaCardVariant.outlined,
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
                if (_verificationSent) ...[
                  SomnivaCard(
                    variant: SomnivaCardVariant.elevated,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          strings.checkEmailTitle,
                          style: textTheme.titleMedium?.copyWith(
                            color: scheme.secondary,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        Text(
                          strings.verificationSentMessage,
                          style: textTheme.bodyMedium,
                        ),
                        const SizedBox(height: AppSpacing.md),
                        SomnivaButton(
                          label: strings.loginBtn,
                          variant: SomnivaButtonVariant.secondary,
                          fullWidth: true,
                          onPressed: () => context.go(AppRoutes.login),
                        ),
                      ],
                    ),
                  ),
                ] else ...[
                  SomnivaTextField(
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
                  SomnivaTextField(
                    label: strings.passwordLabel,
                    hintText: strings.passwordHint,
                    controller: _passwordController,
                    errorText: _passwordError,
                    obscureText: _obscurePassword,
                    textInputAction: TextInputAction.next,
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
                  const SizedBox(height: AppSpacing.md),
                  SomnivaTextField(
                    label: strings.confirmPasswordLabel,
                    controller: _confirmController,
                    errorText: _confirmError,
                    obscureText: _obscureConfirm,
                    textInputAction: TextInputAction.done,
                    prefixIcon: Icons.lock_reset_rounded,
                    suffixIcon: IconButton(
                      tooltip: _obscureConfirm
                          ? 'Show password'
                          : 'Hide password',
                      icon: Icon(
                        _obscureConfirm
                            ? Icons.visibility_outlined
                            : Icons.visibility_off_outlined,
                      ),
                      onPressed: () =>
                          setState(() => _obscureConfirm = !_obscureConfirm),
                    ),
                    onChanged: (_) {
                      if (_confirmError != null) {
                        setState(() => _confirmError = null);
                      }
                    },
                  ),
                  if (authState.errorMessage != null) ...[
                    const SizedBox(height: AppSpacing.md),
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
                  const SizedBox(height: AppSpacing.lg),
                  SomnivaButton(
                    label: strings.createAccountBtn,
                    variant: SomnivaButtonVariant.gold,
                    fullWidth: true,
                    isLoading: authState.isLoading,
                    onPressed: _submit,
                  ),
                  if (authState.isGoogleSignInEnabled) ...[
                    const SizedBox(height: AppSpacing.md),
                    Center(
                      child: Text(
                        strings.orDivider,
                        style: textTheme.labelSmall,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    SomnivaButton(
                      label: strings.googleSignInBtn,
                      variant: SomnivaButtonVariant.secondary,
                      fullWidth: true,
                      onPressed: () => ref
                          .read(authControllerProvider.notifier)
                          .signInWithGoogle(),
                    ),
                  ],
                ],
                const SizedBox(height: AppSpacing.md),
                SomnivaButton(
                  label: strings.switchToLogin,
                  variant: SomnivaButtonVariant.ghost,
                  fullWidth: true,
                  onPressed: () => context.pushReplacement(AppRoutes.login),
                ),
                TextButton(
                  onPressed: _previewWithoutSignIn,
                  child: Text(strings.continueGuestHint),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
