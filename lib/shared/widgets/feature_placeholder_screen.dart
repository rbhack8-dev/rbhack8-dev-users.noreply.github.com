import 'package:flutter/material.dart';

import '../../core/responsive/responsive_layout.dart';
import '../../core/theme/app_spacing.dart';
import 'nidraquell_empty_state.dart';

/// Minimal placeholder screen used by Phase 2 feature modules prior to
/// implementing real functionality in later phases.
class FeaturePlaceholderScreen extends StatelessWidget {
  const FeaturePlaceholderScreen({
    required this.title,
    required this.icon,
    required this.description,
    this.phaseLabel = 'Scheduled for a future phase',
    super.key,
  });

  final String title;
  final IconData icon;
  final String description;
  final String phaseLabel;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: SafeArea(
        child: SingleChildScrollView(
          child: ResponsiveContentContainer(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                NidraquellEmptyState(
                  icon: icon,
                  title: title,
                  message: description,
                ),
                const SizedBox(height: AppSpacing.md),
                Center(
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.sm,
                      vertical: AppSpacing.xs,
                    ),
                    decoration: BoxDecoration(
                      color: scheme.secondaryContainer,
                      borderRadius: AppRadius.button,
                    ),
                    child: Text(
                      phaseLabel,
                      style: textTheme.labelMedium?.copyWith(
                        color: scheme.onSecondaryContainer,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
