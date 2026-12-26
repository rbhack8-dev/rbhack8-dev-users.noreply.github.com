import 'package:flutter/material.dart';

import '../../../shared/widgets/feature_placeholder_screen.dart';

class TraditionsScreen extends StatelessWidget {
  const TraditionsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const FeaturePlaceholderScreen(
      title: 'Traditions',
      icon: Icons.self_improvement_rounded,
      description:
          'Curated restorative traditions and evening rituals will appear here.',
    );
  }
}
