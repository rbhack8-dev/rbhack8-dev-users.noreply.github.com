import 'package:flutter/material.dart';

import '../../../shared/widgets/feature_placeholder_screen.dart';

class AuthScreen extends StatelessWidget {
  const AuthScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const FeaturePlaceholderScreen(
      title: 'Authentication',
      icon: Icons.lock_outline_rounded,
      description:
          'Sign-in and account creation screens backed by Supabase will be added in a later phase.',
    );
  }
}
