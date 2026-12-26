import 'package:flutter/material.dart';

import '../../../shared/widgets/feature_placeholder_screen.dart';

class ProgressScreen extends StatelessWidget {
  const ProgressScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const FeaturePlaceholderScreen(
      title: 'Progress',
      icon: Icons.insights_rounded,
      description:
          'Sleep consistency trends and milestone summaries will appear here.',
    );
  }
}
