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
import 'auth_controller.dart';

/// 12. Forgot password screen sending a real Supabase password reset email.
class ForgotPasswordScreen extends ConsumerStatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  ConsumerState<ForgotPasswordScreen> createState() =>
      _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends ConsumerState<ForgotPasswordScreen> {
  final _emailController = TextEditingController();
  String? _emailError;
  bool _sent = false;

  @override
  void dispose() {
    _emailController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final strings = AppStrings.of(ref.read(appLocaleProvider));
    final emailErr = AuthValidators.validateEmail(
      _emailController.text,
      strings,
    );
    setState(() => _emailError = emailErr);
    if (emailErr != null) return;

    final ok = await ref
        .read(authControllerProvider.notifier)
        .sendPasswordReset(email: _emailController.text);

    if (mounted && ok) {
      setState(() => _sent = true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(ref.watch(appLocaleProvider));
    final authState = ref.watch(authControllerProvider);
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(title: Text(strings.forgotPasswordTitle)),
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
                    strings.forgotPasswordTitle,
                    style: textTheme.headlineMedium,
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  strings.forgotPasswordSubtitle,
                  style: textTheme.bodyMedium,
                ),
                const SizedBox(height: AppSpacing.lg),
                if (_sent)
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
                          strings.resetSentMessage,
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
                  )
                else ...[
                  if (!authState.isConfigured) ...[
                    NidraquellCard(
                      variant: NidraquellCardVariant.outlined,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            strings.supabaseNotConfiguredTitle,
                            style: textTheme.titleSmall?.copyWith(
                              color: scheme.secondary,
                            ),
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
                    textInputAction: TextInputAction.done,
                    prefixIcon: Icons.email_outlined,
                    onChanged: (_) {
                      if (_emailError != null) {
                        setState(() => _emailError = null);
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
                  NidraquellButton(
                    label: strings.sendResetLinkBtn,
                    variant: NidraquellButtonVariant.gold,
                    fullWidth: true,
                    isLoading: authState.isLoading,
                    onPressed: _submit,
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
