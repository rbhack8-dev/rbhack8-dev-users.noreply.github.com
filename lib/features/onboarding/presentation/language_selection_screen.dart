import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/router/app_routes.dart';
import '../../../core/l10n/app_locale_provider.dart';
import '../../../core/l10n/app_strings.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../shared/widgets/nidraquell_card.dart';
import 'widgets/onboarding_step_scaffold.dart';

/// 3. Language selection screen supporting English and Hindi.
class LanguageSelectionScreen extends ConsumerWidget {
  const LanguageSelectionScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final locale = ref.watch(appLocaleProvider);
    final strings = AppStrings.of(locale);
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return OnboardingStepScaffold(
      stepIndex: 1,
      totalSteps: 8,
      title: strings.languageTitle,
      subtitle: strings.languageSubtitle,
      primaryLabel: strings.continueLabel,
      onPrimaryPressed: () => context.push(AppRoutes.onboardingIntro),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _LanguageOptionCard(
            title: strings.englishLabel,
            subtitle: strings.englishNativeHint,
            selected: locale.languageCode == 'en',
            onTap: () => ref
                .read(appLocaleProvider.notifier)
                .setLocale(AppLocales.english),
            scheme: scheme,
            textTheme: textTheme,
          ),
          const SizedBox(height: AppSpacing.sm),
          _LanguageOptionCard(
            title: strings.hindiLabel,
            subtitle: strings.hindiNativeHint,
            selected: locale.languageCode == 'hi',
            onTap: () => ref
                .read(appLocaleProvider.notifier)
                .setLocale(AppLocales.hindi),
            scheme: scheme,
            textTheme: textTheme,
          ),
        ],
      ),
    );
  }
}

class _LanguageOptionCard extends StatelessWidget {
  const _LanguageOptionCard({
    required this.title,
    required this.subtitle,
    required this.selected,
    required this.onTap,
    required this.scheme,
    required this.textTheme,
  });

  final String title;
  final String subtitle;
  final bool selected;
  final VoidCallback onTap;
  final ColorScheme scheme;
  final TextTheme textTheme;

  @override
  Widget build(BuildContext context) {
    return NidraquellCard(
      variant: selected
          ? NidraquellCardVariant.elevated
          : NidraquellCardVariant.surface,
      onTap: onTap,
      semanticLabel: '$title, ${selected ? 'selected' : 'not selected'}',
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: selected
                  ? scheme.secondaryContainer
                  : scheme.primaryContainer,
            ),
            child: ExcludeSemantics(
              child: Icon(
                Icons.translate_rounded,
                color: selected ? scheme.secondary : scheme.primary,
                size: 20,
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: textTheme.titleMedium),
                Text(subtitle, style: textTheme.bodySmall),
              ],
            ),
          ),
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
  }
}
