import 'package:flutter/material.dart';

import '../../../shared/widgets/feature_placeholder_screen.dart';

class OnboardingScreen extends StatelessWidget {
  const OnboardingScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const FeaturePlaceholderScreen(
      title: 'Onboarding',
      icon: Icons.auto_awesome_rounded,
      description:
          'Welcome experience and personalization flow will be built here.',
    );
  }
}
