import 'package:flutter/material.dart';

import '../../../shared/widgets/feature_placeholder_screen.dart';

class NutritionScreen extends StatelessWidget {
  const NutritionScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const FeaturePlaceholderScreen(
      title: 'Nutrition',
      icon: Icons.eco_outlined,
      description:
          'Sleep-supportive nutrition guidance will be built here.',
    );
  }
}
