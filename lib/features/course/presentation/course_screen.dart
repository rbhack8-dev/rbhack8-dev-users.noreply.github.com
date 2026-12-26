import 'package:flutter/material.dart';

import '../../../shared/widgets/feature_placeholder_screen.dart';

class CourseScreen extends StatelessWidget {
  const CourseScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const FeaturePlaceholderScreen(
      title: 'Course',
      icon: Icons.menu_book_rounded,
      description:
          'Structured sleep wellness course overview will live here.',
    );
  }
}
