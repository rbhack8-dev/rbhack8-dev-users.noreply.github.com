import 'package:flutter/material.dart';

import '../../../shared/widgets/feature_placeholder_screen.dart';

class SubscriptionsScreen extends StatelessWidget {
  const SubscriptionsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const FeaturePlaceholderScreen(
      title: 'Subscriptions',
      icon: Icons.workspace_premium_outlined,
      description:
          'Membership plans and billing integration will be implemented in a later phase.',
    );
  }
}
