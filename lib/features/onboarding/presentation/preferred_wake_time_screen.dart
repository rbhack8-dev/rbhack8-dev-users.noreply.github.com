import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/router/app_routes.dart';
import '../../../core/l10n/app_locale_provider.dart';
import '../../../core/l10n/app_strings.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../shared/widgets/nidraquell_button.dart';
import '../../../shared/widgets/nidraquell_card.dart';
import 'onboarding_controller.dart';
import 'widgets/onboarding_step_scaffold.dart';

/// 7. Preferred wake-up time picker screen with computed sleep window.
class PreferredWakeTimeScreen extends ConsumerWidget {
  const PreferredWakeTimeScreen({super.key});

  Future<void> _pickTime(
    BuildContext context,
    WidgetRef ref,
    TimeOfDay initial,
  ) async {
    final picked = await showTimePicker(context: context, initialTime: initial);
    if (picked != null) {
      await ref.read(onboardingControllerProvider.notifier).setWakeTime(picked);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = AppStrings.of(ref.watch(appLocaleProvider));
    final prefs = ref.watch(onboardingControllerProvider);
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final formatted = MaterialLocalizations.of(context)
        .formatTimeOfDay(prefs.wakeTime);

    final duration = prefs.estimatedSleepDuration;
    final hours = duration.inHours;
    final minutes = duration.inMinutes.remainder(60);
    final windowLabel = minutes == 0 ? '${hours}h' : '${hours}h ${minutes}m';

    return OnboardingStepScaffold(
      stepIndex: 5,
      totalSteps: 8,
      title: strings.wakeTimeTitle,
      subtitle: strings.wakeTimeSubtitle,
      primaryLabel: strings.continueLabel,
      onPrimaryPressed: () => context.push(AppRoutes.dietaryPreference),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          NidraquellCard(
            padding: const EdgeInsets.all(AppSpacing.xl),
            child: Column(
              children: [
                ExcludeSemantics(
                  child: Icon(
                    Icons.wb_twilight_rounded,
                    size: 44,
                    color: scheme.secondary,
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                Text(formatted, style: textTheme.displayMedium),
                const SizedBox(height: AppSpacing.lg),
                NidraquellButton(
                  label: strings.changeTime,
                  variant: NidraquellButtonVariant.secondary,
                  icon: Icons.schedule_rounded,
                  onPressed: () => _pickTime(context, ref, prefs.wakeTime),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          NidraquellCard(
            variant: NidraquellCardVariant.outlined,
            child: Row(
              children: [
                ExcludeSemantics(
                  child: Icon(
                    Icons.nights_stay_outlined,
                    color: scheme.primary,
                    size: 20,
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Text(
                    strings.estimatedSleep,
                    style: textTheme.bodyMedium,
                  ),
                ),
                Text(
                  windowLabel,
                  style: textTheme.titleMedium?.copyWith(
                    color: scheme.secondary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
