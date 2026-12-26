import 'package:flutter/material.dart';

import '../../../shared/widgets/feature_placeholder_screen.dart';

class AiCoachScreen extends StatelessWidget {
  const AiCoachScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const FeaturePlaceholderScreen(
      title: 'AI Coach',
      icon: Icons.auto_awesome_outlined,
      description:
          'Guided coaching powered by Gemini via a secure backend will be added in a later phase.',
    );
  }
}
