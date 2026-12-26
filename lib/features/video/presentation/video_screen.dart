import 'package:flutter/material.dart';

import '../../../shared/widgets/feature_placeholder_screen.dart';

class VideoScreen extends StatelessWidget {
  const VideoScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const FeaturePlaceholderScreen(
      title: 'Video',
      icon: Icons.play_circle_outline_rounded,
      description:
          'Evening wind-down and educational videos will be presented here.',
    );
  }
}
