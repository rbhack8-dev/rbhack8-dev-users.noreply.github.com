import 'package:flutter/material.dart';

import '../../../../core/l10n/app_strings.dart';
import '../../../../shared/widgets/nidraquell_text_field.dart';

/// Prompts the user for a brief description when reporting potentially
/// inaccurate educational content.
Future<String?> showInaccurateContentDialog(
  BuildContext context, {
  required AppStrings strings,
}) {
  final controller = TextEditingController();
  return showDialog<String>(
    context: context,
    builder: (dialogContext) {
      return AlertDialog(
        title: Text(strings.reportDialogTitle),
        content: NidraquellTextField(
          label: strings.reportInaccurateBtn,
          hintText: strings.reportDialogHint,
          controller: controller,
          maxLines: 3,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: Text(strings.cancel),
          ),
          FilledButton(
            onPressed: () {
              final text = controller.text.trim();
              if (text.isEmpty) return;
              Navigator.of(dialogContext).pop(text);
            },
            child: Text(strings.submitReportBtn),
          ),
        ],
      );
    },
  );
}
