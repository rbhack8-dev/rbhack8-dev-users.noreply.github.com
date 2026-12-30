import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/router/app_routes.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/l10n/app_locale_provider.dart';
import '../../../core/l10n/app_strings.dart';
import '../../../core/responsive/responsive_layout.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../shared/widgets/nidraquell_button.dart';

/// 2. Welcome screen introducing NIDRAQUELL with clear paths to onboarding or login.
class WelcomeScreen extends ConsumerWidget {
  const WelcomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final strings = AppStrings.of(ref.watch(appLocaleProvider));

    return Scaffold(
      body: SafeArea(
        child: ResponsiveContentContainer(
          maxWidth: AppConstants.maxFormWidth,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Spacer(),
              Center(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(20),
                  child: Image.asset(
                    'assets/images/nidraquell_logo.png',
                    width: 280,
                    fit: BoxFit.contain,
                    semanticLabel: 'Nidraquell',
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              Semantics(
                header: true,
                child: Text(
                  strings.welcomeTitle,
                  textAlign: TextAlign.center,
                  style: textTheme.displaySmall ?? textTheme.headlineLarge,
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                strings.welcomeSubtitle,
                textAlign: TextAlign.center,
                style: textTheme.bodyLarge,
              ),
              const Spacer(),
              NidraquellButton(
                label: strings.getStarted,
                variant: NidraquellButtonVariant.gold,
                fullWidth: true,
                onPressed: () => context.push(AppRoutes.languageSelection),
              ),
              const SizedBox(height: AppSpacing.sm),
              NidraquellButton(
                label: strings.alreadyHaveAccount,
                variant: NidraquellButtonVariant.ghost,
                fullWidth: true,
                onPressed: () => context.push(AppRoutes.login),
              ),
              const SizedBox(height: AppSpacing.md),
            ],
          ),
        ),
      ),
    );
  }
}
