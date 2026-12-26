import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:somniva_app/core/theme/app_theme.dart';
import 'package:somniva_app/shared/widgets/somniva_button.dart';
import 'package:somniva_app/shared/widgets/somniva_card.dart';
import 'package:somniva_app/shared/widgets/somniva_empty_state.dart';
import 'package:somniva_app/shared/widgets/somniva_error_view.dart';
import 'package:somniva_app/shared/widgets/somniva_loading_indicator.dart';
import 'package:somniva_app/shared/widgets/somniva_text_field.dart';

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
  testWidgets('SomnivaButton handles taps and loading state',
      (WidgetTester tester) async {
    var tapped = false;

    await tester.pumpWidget(
      _wrap(
        SomnivaButton(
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
        SomnivaButton(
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

  testWidgets('SomnivaCard and SomnivaTextField render cleanly',
      (WidgetTester tester) async {
    var cardTapped = false;
    await tester.pumpWidget(
      _wrap(
        SomnivaCard(
          onTap: () => cardTapped = true,
          child: const SomnivaTextField(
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

  testWidgets('SomnivaLoadingIndicator respects reduced motion',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      _wrap(
        const SomnivaLoadingIndicator(label: 'Calm loading'),
        disableAnimations: true,
      ),
    );

    expect(find.text('Calm loading'), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsNothing);
    expect(find.byIcon(Icons.hourglass_empty_rounded), findsOneWidget);
  });

  testWidgets('SomnivaEmptyState and SomnivaErrorView invoke actions',
      (WidgetTester tester) async {
    var actionTriggered = false;
    var retryTriggered = false;

    await tester.pumpWidget(
      _wrap(
        SingleChildScrollView(
          child: Column(
            children: [
              SomnivaEmptyState(
                icon: Icons.inbox_outlined,
                title: 'Empty',
                message: 'Nothing here yet.',
                actionLabel: 'Explore',
                onAction: () => actionTriggered = true,
              ),
              const SizedBox(height: 16),
              SomnivaErrorView(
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
