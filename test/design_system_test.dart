import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:nidraquell/core/theme/app_theme.dart';
import 'package:nidraquell/shared/widgets/nidraquell_button.dart';
import 'package:nidraquell/shared/widgets/nidraquell_card.dart';
import 'package:nidraquell/shared/widgets/nidraquell_empty_state.dart';
import 'package:nidraquell/shared/widgets/nidraquell_error_view.dart';
import 'package:nidraquell/shared/widgets/nidraquell_loading_indicator.dart';
import 'package:nidraquell/shared/widgets/nidraquell_text_field.dart';

Widget _wrap(Widget child, {bool disableAnimations = false}) {
  return MaterialApp(
    theme: AppTheme.light(),
    darkTheme: AppTheme.dark(),
    themeMode: ThemeMode.dark,
    home: MediaQuery(
      data: MediaQueryData(disableAnimations: disableAnimations),
      child: Scaffold(
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: child,
          ),
        ),
      ),
    ),
  );
}

void main() {
  testWidgets('NidraquellButton handles taps and loading state',
      (WidgetTester tester) async {
    var tapped = false;

    await tester.pumpWidget(
      _wrap(
        NidraquellButton(
          label: 'Continue',
          onPressed: () => tapped = true,
        ),
      ),
    );

    await tester.tap(find.text('Continue'));
    await tester.pump();
    expect(tapped, isTrue);

    tapped = false;
    await tester.pumpWidget(
      _wrap(
        NidraquellButton(
          label: 'Saving',
          isLoading: true,
          onPressed: () => tapped = true,
        ),
      ),
    );

    await tester.tap(find.text('Saving'));
    await tester.pump();
    expect(tapped, isFalse);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
  });

  testWidgets('NidraquellCard and NidraquellTextField render cleanly',
      (WidgetTester tester) async {
    var cardTapped = false;
    await tester.pumpWidget(
      _wrap(
        NidraquellCard(
          onTap: () => cardTapped = true,
          child: const NidraquellTextField(
            label: 'Sleep Reflection',
            hintText: 'Write a brief note',
          ),
        ),
      ),
    );

    expect(find.text('Sleep Reflection'), findsOneWidget);
    expect(find.text('Write a brief note'), findsOneWidget);
    await tester.tap(find.text('Sleep Reflection'));
    expect(cardTapped, isTrue);
  });

  testWidgets('NidraquellLoadingIndicator respects reduced motion',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      _wrap(
        const NidraquellLoadingIndicator(label: 'Calm loading'),
        disableAnimations: true,
      ),
    );

    expect(find.text('Calm loading'), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsNothing);
    expect(find.byIcon(Icons.hourglass_empty_rounded), findsOneWidget);
  });

  testWidgets('NidraquellEmptyState and NidraquellErrorView invoke actions',
      (WidgetTester tester) async {
    var actionTriggered = false;
    var retryTriggered = false;

    await tester.pumpWidget(
      _wrap(
        SingleChildScrollView(
          child: Column(
            children: [
              NidraquellEmptyState(
                icon: Icons.inbox_outlined,
                title: 'Empty',
                message: 'Nothing here yet.',
                actionLabel: 'Explore',
                onAction: () => actionTriggered = true,
              ),
              const SizedBox(height: 16),
              NidraquellErrorView(
                title: 'Error',
                message: 'Something went wrong.',
                onRetry: () => retryTriggered = true,
              ),
            ],
          ),
        ),
      ),
    );

    await tester.tap(find.text('Explore'));
    await tester.tap(find.text('Try again'));
    expect(actionTriggered, isTrue);
    expect(retryTriggered, isTrue);
  });
}
