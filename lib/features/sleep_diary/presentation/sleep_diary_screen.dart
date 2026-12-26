import 'package:flutter/material.dart';

import '../../../shared/widgets/feature_placeholder_screen.dart';

class SleepDiaryScreen extends StatelessWidget {
  const SleepDiaryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const FeaturePlaceholderScreen(
      title: 'Sleep Diary',
      icon: Icons.nightlight_outlined,
      description:
          'Daily sleep reflections and journal entries will be implemented in a later phase.',
    );
  }
}
