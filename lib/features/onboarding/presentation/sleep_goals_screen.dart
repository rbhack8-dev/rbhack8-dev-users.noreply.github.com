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

/// 5. Multi-select sleep-wellness goals screen.
class SleepGoalsScreen extends ConsumerStatefulWidget {
  const SleepGoalsScreen({super.key});

  @override
  ConsumerState<SleepGoalsScreen> createState() => _SleepGoalsScreenState();
}

class _SleepGoalsScreenState extends ConsumerState<SleepGoalsScreen> {
  String? _error;

  void _onContinue() {
    final goals = ref.read(onboardingControllerProvider).sleepGoals;
    if (goals.isEmpty) {
      setState(() {
        _error = AppStrings.of(ref.read(appLocaleProvider)).selectAtLeastOne;
      });
      return;
    }
    setState(() => _error = null);
    context.push(AppRoutes.preferredBedtime);
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(ref.watch(appLocaleProvider));
    final prefs = ref.watch(onboardingControllerProvider);
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return OnboardingStepScaffold(
      stepIndex: 3,
      totalSteps: 8,
      title: strings.goalsTitle,
      subtitle: strings.goalsSubtitle,
      primaryLabel: strings.continueLabel,
      onPrimaryPressed: _onContinue,
      secondaryLabel: strings.skip,
      onSecondaryPressed: () => context.push(AppRoutes.preferredBedtime),
      errorText: _error,
      child: Column(
        children: [
          for (final (id, label) in strings.sleepGoalOptions) ...[
            Builder(
              builder: (context) {
                final selected = prefs.sleepGoals.contains(id);
                return NidraquellCard(
                  variant: selected
                      ? NidraquellCardVariant.elevated
                      : NidraquellCardVariant.surface,
                  onTap: () {
                    setState(() => _error = null);
                    ref
                        .read(onboardingControllerProvider.notifier)
                        .toggleSleepGoal(id);
                  },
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
