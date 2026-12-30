import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/router/app_routes.dart';
import '../../../core/l10n/app_locale_provider.dart';
import '../../../core/l10n/app_strings.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../shared/widgets/nidraquell_card.dart';
import 'widgets/onboarding_step_scaffold.dart';

/// 4. Onboarding introduction highlighting core pillars of NIDRAQUELL.
class OnboardingIntroScreen extends ConsumerWidget {
  const OnboardingIntroScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = AppStrings.of(ref.watch(appLocaleProvider));
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    final pillars = [
      (Icons.flag_outlined, strings.introStep1Title, strings.introStep1Body),
      (Icons.spa_outlined, strings.introStep2Title, strings.introStep2Body),
      (
        Icons.verified_user_outlined,
        strings.introStep3Title,
        strings.introStep3Body,
      ),
    ];

    return OnboardingStepScaffold(
      stepIndex: 2,
      totalSteps: 8,
      title: strings.introTitle,
      subtitle: strings.tagline,
      primaryLabel: strings.continueLabel,
      onPrimaryPressed: () => context.push(AppRoutes.sleepGoals),
      child: Column(
        children: [
          for (final (icon, title, body) in pillars) ...[
            NidraquellCard(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: scheme.primaryContainer,
                      borderRadius: AppRadius.input,
                    ),
                    child: ExcludeSemantics(
                      child: Icon(icon, color: scheme.primary),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(title, style: textTheme.titleMedium),
                        const SizedBox(height: AppSpacing.xxs),
                        Text(body, style: textTheme.bodyMedium),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
          ],
        ],
      ),
    );
  }
}
