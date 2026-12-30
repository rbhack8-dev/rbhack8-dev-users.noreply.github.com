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
  bool _confirmedAdult = false;
  DateTime? _dateOfBirth;

  String? _emailError;
  String? _passwordError;
  String? _confirmError;
  String? _dobError;
  String? _ageConfirmError;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  Future<void> _pickDateOfBirth() async {
    final now = DateTime.now();
    final initial = _dateOfBirth ?? DateTime(now.year - 25, now.month, now.day);
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(1900, 1, 1),
      lastDate: now,
      helpText: 'Select Date of Birth (18+ required)',
    );
    if (picked != null && mounted) {
      setState(() {
        _dateOfBirth = picked;
        _dobError = AuthValidators.validateAdultDob(picked);
      });
    }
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
    final dobErr = AuthValidators.validateAdultDob(_dateOfBirth);
    final ageConfirmErr = _confirmedAdult
        ? null
        : 'Please confirm that you are at least 18 years old.';

    setState(() {
      _emailError = emailErr;
      _passwordError = passErr;
      _confirmError = confirmErr;
      _dobError = dobErr;
      _ageConfirmError = ageConfirmErr;
    });
    if (emailErr != null ||
        passErr != null ||
        confirmErr != null ||
        dobErr != null ||
        ageConfirmErr != null) {
      return;
    }

    final onboarding = ref.read(onboardingControllerProvider);
    final locale = ref.read(appLocaleProvider);
    final onboardingAnswers = <String, dynamic>{
      'language_code': locale.languageCode,
      'sleep_goals': onboarding.sleepGoals,
      'bedtime_minutes': onboarding.bedtimeMinutes,
      'wake_time_minutes': onboarding.wakeTimeMinutes,
      if (onboarding.dietaryPreference != null)
        'dietary_preference': onboarding.dietaryPreference,
      'relaxation_preferences': onboarding.relaxationPreferences,
      if (onboarding.ageGroup != null) 'age_group': onboarding.ageGroup,
    };

    final outcome = await ref
        .read(authControllerProvider.notifier)
        .signUp(
          email: _emailController.text,
          password: _passwordController.text,
          dateOfBirthIso: AuthValidators.formatIsoDate(_dateOfBirth!),
          fullName: onboarding.displayName,
          onboardingAnswers: onboardingAnswers,
        );

    if (!mounted || outcome == null) return;

    if (outcome.requiresEmailVerification) {
      setState(() => _verificationSent = true);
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
      appBar: AppBar(title: Text(strings.signUpTitle)),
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
                    strings.signUpTitle,
                    style: textTheme.headlineMedium,
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(strings.signUpSubtitle, style: textTheme.bodyMedium),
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
                if (_verificationSent) ...[
                  NidraquellCard(
                    variant: NidraquellCardVariant.elevated,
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
                        NidraquellButton(
                          label: strings.loginBtn,
                          variant: NidraquellButtonVariant.secondary,
                          fullWidth: true,
                          onPressed: () => context.go(AppRoutes.login),
                        ),
                      ],
                    ),
                  ),
                ] else ...[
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
                  NidraquellTextField(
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
                  const SizedBox(height: AppSpacing.md),
                  OutlinedButton.icon(
                    onPressed: _pickDateOfBirth,
                    icon: const Icon(Icons.cake_outlined),
                    label: Text(
                      _dateOfBirth == null
                          ? 'Select Date of Birth (18+ required)'
                          : 'DOB: ${AuthValidators.formatIsoDate(_dateOfBirth!)} (Age ${AuthValidators.calculateAge(_dateOfBirth!)})',
                    ),
                  ),
                  if (_dobError != null) ...[
                    const SizedBox(height: 6),
                    Text(
                      _dobError!,
                      style: textTheme.bodySmall?.copyWith(color: scheme.error),
                    ),
                  ],
                  const SizedBox(height: AppSpacing.sm),
                  CheckboxListTile(
                    contentPadding: EdgeInsets.zero,
                    controlAffinity: ListTileControlAffinity.leading,
                    value: _confirmedAdult,
                    onChanged: (value) {
                      setState(() {
                        _confirmedAdult = value ?? false;
                        if (_confirmedAdult) _ageConfirmError = null;
                      });
                    },
                    title: Text(
                      'I confirm that I am at least 18 years old.',
                      style: textTheme.bodyMedium,
                    ),
                  ),
                  if (_ageConfirmError != null)
                    Text(
                      _ageConfirmError!,
                      style: textTheme.bodySmall?.copyWith(color: scheme.error),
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
                  NidraquellButton(
                    label: strings.createAccountBtn,
                    variant: NidraquellButtonVariant.gold,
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
                    NidraquellButton(
                      label: strings.googleSignInBtn,
                      variant: NidraquellButtonVariant.secondary,
                      fullWidth: true,
                      onPressed: () => ref
                          .read(authControllerProvider.notifier)
                          .signInWithGoogle(),
                    ),
                  ],
                ],
                const SizedBox(height: AppSpacing.md),
                NidraquellButton(
                  label: strings.switchToLogin,
                  variant: NidraquellButtonVariant.ghost,
                  fullWidth: true,
                  onPressed: () => context.pushReplacement(AppRoutes.login),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
