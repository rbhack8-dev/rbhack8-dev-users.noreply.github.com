import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/router/app_routes.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/l10n/app_locale_provider.dart';
import '../../../core/l10n/app_strings.dart';
import '../../../core/responsive/responsive_layout.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../shared/widgets/somniva_button.dart';

/// 2. Welcome screen introducing SOMNIVA with clear paths to onboarding or login.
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
                child: Container(
                  width: 96,
                  height: 96,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: scheme.surfaceContainer,
                    border: Border.all(
                      color: scheme.secondary.withValues(alpha: 0.7),
                      width: 1.5,
                    ),
                  ),
                  child: ExcludeSemantics(
                    child: Icon(
                      Icons.nights_stay_rounded,
                      size: 46,
                      color: scheme.secondary,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              Text(
                AppConstants.appName,
                textAlign: TextAlign.center,
                style: textTheme.labelMedium?.copyWith(
                  color: scheme.secondary,
                  letterSpacing: 3.2,
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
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
              SomnivaButton(
                label: strings.getStarted,
                variant: SomnivaButtonVariant.gold,
                fullWidth: true,
                onPressed: () => context.push(AppRoutes.languageSelection),
              ),
              const SizedBox(height: AppSpacing.sm),
              SomnivaButton(
                label: strings.alreadyHaveAccount,
                variant: SomnivaButtonVariant.ghost,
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
