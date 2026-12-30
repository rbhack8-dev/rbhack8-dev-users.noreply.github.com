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

/// 9. Relaxation content preferences screen (multi-select).
class RelaxationPreferencesScreen extends ConsumerWidget {
  const RelaxationPreferencesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = AppStrings.of(ref.watch(appLocaleProvider));
    final prefs = ref.watch(onboardingControllerProvider);
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return OnboardingStepScaffold(
      stepIndex: 7,
      totalSteps: 8,
      title: strings.relaxationTitle,
      subtitle: strings.relaxationSubtitle,
      primaryLabel: strings.continueLabel,
      onPrimaryPressed: () => context.push(AppRoutes.avatarUpload),
      secondaryLabel: strings.skip,
      onSecondaryPressed: () => context.push(AppRoutes.avatarUpload),
      child: Column(
        children: [
          for (final (id, label) in strings.relaxationOptions) ...[
            Builder(
              builder: (context) {
                final selected = prefs.relaxationPreferences.contains(id);
                return NidraquellCard(
                  variant: selected
                      ? NidraquellCardVariant.elevated
                      : NidraquellCardVariant.surface,
                  onTap: () => ref
                      .read(onboardingControllerProvider.notifier)
                      .toggleRelaxationPreference(id),
                  child: Row(
                    children: [
                      Expanded(child: Text(label, style: textTheme.bodyLarge)),
                      ExcludeSemantics(
                        child: Icon(
                          selected
                              ? Icons.check_circle_rounded
                              : Icons.circle_outlined,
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
