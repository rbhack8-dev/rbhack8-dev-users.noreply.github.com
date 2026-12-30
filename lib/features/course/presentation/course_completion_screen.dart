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

/// Celebratory yet calm completion screen shown when all published 90-day
/// course lessons are completed.
class CourseCompletionScreen extends ConsumerWidget {
  const CourseCompletionScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = AppStrings.of(ref.watch(appLocaleProvider));
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(title: Text(strings.courseCompletedTitle)),
      body: SafeArea(
        child: ResponsiveContentContainer(
          maxWidth: AppConstants.maxFormWidth,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Spacer(),
              Center(
                child: Container(
                  width: 96,
                  height: 96,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: scheme.secondaryContainer,
                    border: Border.all(color: scheme.secondary, width: 1.5),
                  ),
                  child: ExcludeSemantics(
                    child: Icon(
                      Icons.workspace_premium_rounded,
                      size: 48,
                      color: scheme.secondary,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              Semantics(
                header: true,
                child: Text(
                  strings.courseCompletedTitle,
                  textAlign: TextAlign.center,
                  style: textTheme.headlineMedium,
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                strings.courseCompletedSubtitle,
                textAlign: TextAlign.center,
                style: textTheme.bodyLarge,
              ),
              const Spacer(),
              NidraquellButton(
                label: strings.returnHomeBtn,
                variant: NidraquellButtonVariant.gold,
                fullWidth: true,
                onPressed: () => context.go(AppRoutes.home),
              ),
              const SizedBox(height: AppSpacing.sm),
              NidraquellButton(
                label: strings.backToCourseBtn,
                variant: NidraquellButtonVariant.ghost,
                fullWidth: true,
                onPressed: () => context.go(AppRoutes.course),
              ),
              const SizedBox(height: AppSpacing.md),
            ],
          ),
        ),
      ),
    );
  }
}
