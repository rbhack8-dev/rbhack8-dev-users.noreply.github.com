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

/// 6. Preferred bedtime picker screen.
class PreferredBedtimeScreen extends ConsumerWidget {
  const PreferredBedtimeScreen({super.key});

  Future<void> _pickTime(
    BuildContext context,
    WidgetRef ref,
    TimeOfDay initial,
  ) async {
    final picked = await showTimePicker(context: context, initialTime: initial);
    if (picked != null) {
      await ref.read(onboardingControllerProvider.notifier).setBedtime(picked);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = AppStrings.of(ref.watch(appLocaleProvider));
    final prefs = ref.watch(onboardingControllerProvider);
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final formatted = MaterialLocalizations.of(context)
        .formatTimeOfDay(prefs.bedtime);

    return OnboardingStepScaffold(
      stepIndex: 4,
      totalSteps: 8,
      title: strings.bedtimeTitle,
      subtitle: strings.bedtimeSubtitle,
      primaryLabel: strings.continueLabel,
      onPrimaryPressed: () => context.push(AppRoutes.preferredWakeTime),
      child: NidraquellCard(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: Column(
          children: [
            ExcludeSemantics(
              child: Icon(
                Icons.bedtime_outlined,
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
              onPressed: () => _pickTime(context, ref, prefs.bedtime),
            ),
          ],
        ),
      ),
    );
  }
}
