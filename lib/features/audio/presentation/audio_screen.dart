import 'package:flutter/material.dart';

import '../../../shared/widgets/feature_placeholder_screen.dart';

class AudioScreen extends StatelessWidget {
  const AudioScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const FeaturePlaceholderScreen(
      title: 'Audio',
      icon: Icons.graphic_eq_rounded,
      description:
          'Calming soundscapes and guided audio sessions will be added here.',
    );
  }
}
