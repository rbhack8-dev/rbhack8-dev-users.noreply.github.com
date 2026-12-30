import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/l10n/app_locale_provider.dart';
import '../../../../core/l10n/app_strings.dart';
import '../../../../core/responsive/responsive_layout.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../shared/widgets/nidraquell_button.dart';

/// Shared responsive scaffold used across onboarding steps.
class OnboardingStepScaffold extends ConsumerWidget {
  const OnboardingStepScaffold({
    required this.stepIndex,
    required this.totalSteps,
    required this.title,
    required this.subtitle,
    required this.child,
    required this.primaryLabel,
    required this.onPrimaryPressed,
    this.secondaryLabel,
    this.onSecondaryPressed,
    this.errorText,
    super.key,
  });

  final int stepIndex;
  final int totalSteps;
  final String title;
  final String subtitle;
  final Widget child;
  final String primaryLabel;
  final VoidCallback? onPrimaryPressed;
  final String? secondaryLabel;
  final VoidCallback? onSecondaryPressed;
  final String? errorText;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final strings = AppStrings.of(ref.watch(appLocaleProvider));
    final progress = (stepIndex / totalSteps).clamp(0.0, 1.0);

    return Scaffold(
      appBar: AppBar(
        leading: Navigator.of(context).canPop()
            ? BackButton(onPressed: () => Navigator.of(context).maybePop())
            : null,
        title: Semantics(
          label: 'Step $stepIndex of $totalSteps',
          child: ClipRRect(
            borderRadius: AppRadius.button,
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 5,
              backgroundColor: scheme.outlineVariant,
              valueColor: AlwaysStoppedAnimation<Color>(scheme.secondary),
            ),
          ),
        ),
        actions: [
          if (secondaryLabel != null && onSecondaryPressed != null)
            TextButton(
              onPressed: onSecondaryPressed,
              child: Text(secondaryLabel!),
            )
          else
            const SizedBox(width: AppSpacing.md),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                child: ResponsiveContentContainer(
                  maxWidth: AppConstants.maxFormWidth + 80,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        '${strings.appName} • $stepIndex/$totalSteps',
                        style: textTheme.labelSmall?.copyWith(
                          color: scheme.secondary,
                          letterSpacing: 1.2,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      Semantics(
                        header: true,
                        child: Text(title, style: textTheme.headlineMedium),
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      Text(subtitle, style: textTheme.bodyLarge),
                      const SizedBox(height: AppSpacing.lg),
                      child,
                      if (errorText != null) ...[
                        const SizedBox(height: AppSpacing.md),
                        Semantics(
                          liveRegion: true,
                          child: Text(
                            errorText!,
                            style: textTheme.bodyMedium?.copyWith(
                              color: scheme.error,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
            Container(
              decoration: BoxDecoration(
                color: Theme.of(context).scaffoldBackgroundColor,
                border: Border(top: BorderSide(color: scheme.outlineVariant)),
              ),
              child: SafeArea(
                top: false,
                child: ResponsiveContentContainer(
                  maxWidth: AppConstants.maxFormWidth + 80,
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.md,
                    vertical: AppSpacing.sm,
                  ),
                  child: NidraquellButton(
                    label: primaryLabel,
                    fullWidth: true,
                    onPressed: onPrimaryPressed,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
