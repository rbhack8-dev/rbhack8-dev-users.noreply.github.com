import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/router/app_routes.dart';
import '../../../core/l10n/app_locale_provider.dart';
import '../../../core/l10n/app_strings.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../shared/widgets/nidraquell_card.dart';
import 'onboarding_controller.dart';
import 'widgets/onboarding_step_scaffold.dart';

/// 8. Dietary preference selection screen.
class DietaryPreferenceScreen extends ConsumerWidget {
  const DietaryPreferenceScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = AppStrings.of(ref.watch(appLocaleProvider));
    final prefs = ref.watch(onboardingControllerProvider);
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return OnboardingStepScaffold(
      stepIndex: 6,
      totalSteps: 8,
      title: strings.dietTitle,
      subtitle: strings.dietSubtitle,
      primaryLabel: strings.continueLabel,
      onPrimaryPressed: () => context.push(AppRoutes.relaxationPreferences),
      secondaryLabel: strings.skip,
      onSecondaryPressed: () => context.push(AppRoutes.relaxationPreferences),
      child: Column(
        children: [
          for (final (id, label) in strings.dietaryOptions) ...[
            Builder(
              builder: (context) {
                final selected = prefs.dietaryPreference == id;
                return NidraquellCard(
                  variant: selected
                      ? NidraquellCardVariant.elevated
                      : NidraquellCardVariant.surface,
                  onTap: () => ref
                      .read(onboardingControllerProvider.notifier)
                      .setDietaryPreference(id),
                  child: Row(
                    children: [
                      Expanded(child: Text(label, style: textTheme.bodyLarge)),
                      ExcludeSemantics(
                        child: Icon(
                          selected
                              ? Icons.check_circle_rounded
                              : Icons.radio_button_unchecked_rounded,
                          color: selected ? scheme.secondary : scheme.outline,
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
            const SizedBox(height: AppSpacing.xs + 2),
          ],
        ],
      ),
    );
  }
}
