import 'package:flutter/material.dart';

import '../../../shared/widgets/feature_placeholder_screen.dart';

class LessonsScreen extends StatelessWidget {
  const LessonsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const FeaturePlaceholderScreen(
      title: 'Lessons',
      icon: Icons.view_list_rounded,
      description:
          'Individual guided lessons and reading materials will appear here.',
    );
  }
}
