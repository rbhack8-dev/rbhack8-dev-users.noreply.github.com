import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:nidraquell/app/router/app_router.dart';
import 'package:nidraquell/app/router/app_routes.dart';
import 'package:nidraquell/app/nidraquell_app.dart';
import 'package:nidraquell/core/theme/app_colors.dart';

void main() {
  testWidgets('NidraquellApp boots in dark mode with navigation shell', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(412, 915);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appInitialLocationProvider.overrideWithValue(AppRoutes.home),
          enforceAuthGuardProvider.overrideWithValue(false),
        ],
        child: const NidraquellApp(),
      ),
    );
    await tester.pump();

    expect(find.text('NidraQuell'), findsOneWidget);
    expect(find.text('Restorative Sleep Wellness'), findsOneWidget);
    expect(find.text('Start Your Journey'), findsOneWidget);
    expect(find.text('Sleep Diary'), findsOneWidget);
    expect(find.text('Nutrition Summary'), findsOneWidget);
    expect(find.text('Sleeping Sounds'), findsOneWidget);
    expect(find.text('Daily Relaxation Video'), findsOneWidget);
    expect(find.text('Book Appointment with Psychiatrist'), findsOneWidget);
    expect(find.text('Wearable Sleeping Tracking Devices'), findsOneWidget);
    expect(find.text('Sleeping Medicines'), findsOneWidget);
    expect(find.text('Coming Soon'), findsNWidgets(3));
    expect(find.text('Home'), findsOneWidget);
    expect(find.text('Journey'), findsOneWidget);
    expect(find.text('Progress Report'), findsOneWidget);
    expect(find.text('AI Coach'), findsOneWidget);
    expect(find.text('Profile'), findsOneWidget);

    final materialApp = tester.widget<MaterialApp>(find.byType(MaterialApp));
    expect(materialApp.themeMode, ThemeMode.dark);
    expect(materialApp.darkTheme?.scaffoldBackgroundColor, AppColors.deepNavy);
  });

  testWidgets('GoRouter bottom navigation switches between shell tabs', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(412, 915);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appInitialLocationProvider.overrideWithValue(AppRoutes.home),
          enforceAuthGuardProvider.overrideWithValue(false),
        ],
        child: const NidraquellApp(),
      ),
    );
    await tester.pump();

    await tester.tap(find.text('Journey'));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('90-Day Journey'), findsWidgets);

    await tester.tap(find.text('Progress Report'));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Progress Report'), findsWidgets);

    await tester.tap(find.text('AI Coach'));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('AI Coach'), findsWidgets);

    await tester.tap(find.text('Profile'));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Full Name *'), findsOneWidget);
  });

  testWidgets('Theme toggle in Settings switches dark and light modes', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(412, 915);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appInitialLocationProvider.overrideWithValue(AppRoutes.settings),
          enforceAuthGuardProvider.overrideWithValue(false),
        ],
        child: const NidraquellApp(),
      ),
    );
    await tester.pump();

    var materialApp = tester.widget<MaterialApp>(find.byType(MaterialApp));
    expect(materialApp.themeMode, ThemeMode.dark);

    await tester.tap(find.byType(Switch));
    await tester.pump(const Duration(milliseconds: 300));

    materialApp = tester.widget<MaterialApp>(find.byType(MaterialApp));
    expect(materialApp.themeMode, ThemeMode.light);
  });

  testWidgets('Wide screens render NavigationRail instead of NavigationBar', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(900, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appInitialLocationProvider.overrideWithValue(AppRoutes.home),
          enforceAuthGuardProvider.overrideWithValue(false),
        ],
        child: const NidraquellApp(),
      ),
    );
    await tester.pump();

    expect(find.byType(NavigationRail), findsOneWidget);
    expect(find.byType(NavigationBar), findsNothing);
  });
}
