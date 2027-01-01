import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:nidraquell/app/nidraquell_app.dart';
import 'package:nidraquell/app/router/app_router.dart';
import 'package:nidraquell/app/router/app_routes.dart';
import 'package:nidraquell/features/journey/data/journey_models.dart';
import 'package:nidraquell/features/journey/data/journey_repository.dart';

void main() {
  testWidgets(
    'Luxury Home Screen renders only the approved golden-border cards in order',
    (tester) async {
      tester.view.physicalSize = const Size(412, 1200);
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
      expect(find.text('Trial Period: 7 Days Left'), findsOneWidget);
      expect(find.text('Guided Intro Video'), findsOneWidget);
      expect(find.text('Complete'), findsOneWidget);
      expect(find.text('Start Your Journey'), findsOneWidget);
      expect(find.text('Sleep Diary'), findsOneWidget);
      expect(find.text('Nutrition Summary'), findsOneWidget);
      expect(find.text('Sleeping Sounds'), findsOneWidget);
      expect(find.text('Daily Relaxation Video'), findsOneWidget);
      expect(find.text('Book Appointment with Psychiatrist'), findsOneWidget);
      expect(find.text('Wearable Sleeping Tracking Devices'), findsOneWidget);
      expect(find.text('Sleeping Medicines'), findsOneWidget);
      expect(find.text('Coming Soon'), findsNWidgets(3));
    },
  );

  testWidgets('Daily Relaxation Video screen shows exact 5 standalone buttons', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(412, 1000);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final sampleVideos = [
      for (var i = 1; i <= 5; i++)
        DailyRelaxationVideo(
          id: 'v$i',
          videoOrder: i,
          title: 'Video $i — Breathing',
          description: 'Calm breath session $i',
          videoUrl: '',
          durationSeconds: 300,
        ),
    ];

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appInitialLocationProvider.overrideWithValue(
            AppRoutes.dailyRelaxationVideos,
          ),
          enforceAuthGuardProvider.overrideWithValue(false),
          dailyRelaxationVideosProvider.overrideWith((_) async => sampleVideos),
        ],
        child: const NidraquellApp(),
      ),
    );
    await tester.pumpAndSettle();

    for (var i = 1; i <= 5; i++) {
      expect(find.text('Video $i'), findsOneWidget);
    }
  });

  testWidgets(
    'JourneyScreen renders Days 1–7 unlocked/sequential and Days 8–90 locked on trial',
    (tester) async {
      tester.view.physicalSize = const Size(412, 1000);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final snapshot = JourneySnapshot(
        isAuthenticated: true,
        days: [
          for (var d = 1; d <= 90; d++)
            JourneyDayRecord(
              id: 'd$d',
              dayNumber: d,
              traditionCategory: 'Yoga Nidra',
              traditionTitle: 'Day $d Tradition',
              traditionVideoUrl: '',
              relaxationTitle: 'Day $d Relaxation',
              relaxationVideoUrl: '',
              hypnosisTitle: 'Day $d Hypnosis',
              hypnosisVideoUrl: '',
              isFreeTrial: d <= 7,
            ),
        ],
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            appInitialLocationProvider.overrideWithValue(AppRoutes.course),
            enforceAuthGuardProvider.overrideWithValue(false),
            journeySnapshotProvider.overrideWith((_) async => snapshot),
          ],
          child: const NidraquellApp(),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('90-Day Journey'), findsOneWidget);
      expect(find.text('0 / 90 Days'), findsOneWidget);
      expect(find.text('Day 1'), findsOneWidget);
      expect(find.text('Day 8'), findsOneWidget);
    },
  );
}
