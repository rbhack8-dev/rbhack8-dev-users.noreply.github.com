import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:somniva_app/features/progress/presentation/progress_screen.dart';
import 'package:somniva_app/features/sleep_diary/data/sleep_diary_models.dart';
import 'package:somniva_app/features/sleep_diary/data/sleep_diary_repository.dart';
import 'package:somniva_app/features/sleep_diary/presentation/sleep_diary_screen.dart';

class _FakeSleepDiaryRepository implements SleepDiaryRepository {
  _FakeSleepDiaryRepository(this.snapshot);

  final SleepProgressSnapshot snapshot;
  final List<SleepDiaryEntry> savedEntries = [];
  final List<DateTime> deletedDates = [];

  @override
  Future<SleepProgressSnapshot> fetchSnapshot() async => snapshot;

  @override
  Future<void> saveEntry(SleepDiaryEntry entry) async {
    savedEntries.add(entry);
  }

  @override
  Future<void> deleteEntry(DateTime entryDate) async {
    deletedDates.add(entryDate);
  }
}

SleepProgressSnapshot _sampleSnapshot() {
  final today = DateTime(2026, 12, 28);
  return SleepProgressSnapshot(
    isConfigured: true,
    isAuthenticated: true,
    completedCourseDays: 12,
    totalCourseDays: 90,
    completedRoutineChecks: 20,
    savedFavouritesCount: 5,
    entries: [
      SleepDiaryEntry(
        id: 'd1',
        entryDate: today,
        sleepDurationMinutes: 450,
        durationIsCalculated: true,
        sleepQuality: 4,
        morningEnergy: 4,
        nightAwakenings: 1,
        relaxationCompleted: true,
        routineCompleted: true,
        courseCompleted: true,
      ),
      SleepDiaryEntry(
        id: 'd2',
        entryDate: today.subtract(const Duration(days: 2)),
        sleepDurationMinutes: 390,
        sleepQuality: 3,
        morningEnergy: 3,
        nightAwakenings: 2,
        relaxationCompleted: true,
        routineCompleted: false,
      ),
    ],
  );
}

void main() {
  test('calculates overnight duration across midnight and timezones', () {
    final bedtime = DateTime.utc(2026, 12, 27, 17, 30); // 23:00 IST
    final wake = DateTime.utc(2026, 12, 28, 1, 0); // 06:30 IST
    final mins = SleepDiaryEntry.calculateDurationMinutes(
      bedtime: bedtime,
      wakeTime: wake,
    );
    expect(mins, 450); // 7h 30m

    // Same calendar day input where wake appears before bedtime (midnight rollover)
    final localBed = DateTime(2026, 12, 28, 23, 0);
    final localWake = DateTime(2026, 12, 28, 6, 30);
    expect(
      SleepDiaryEntry.calculateDurationMinutes(
        bedtime: localBed,
        wakeTime: localWake,
      ),
      450,
    );
  });

  test('computes weekly, monthly, and 90-day reports with missing days', () {
    final anchor = DateTime(2026, 12, 28);
    final snapshot = _sampleSnapshot();

    final weekly = snapshot.weeklyReport(anchorDate: anchor);
    expect(weekly.periodDays, 7);
    expect(weekly.loggedDays, 2);
    expect(weekly.missingDays, 5);
    expect(weekly.avgDurationMinutes, 420); // (450 + 390) / 2
    expect(weekly.avgSleepQuality, 3.5);
    expect(weekly.avgMorningEnergy, 3.5);
    expect(weekly.routineConsistency, 0.5);
    expect(weekly.relaxationDays, 2);

    final monthly = snapshot.monthlyReport(anchorDate: anchor);
    expect(monthly.periodDays, 30);
    expect(monthly.missingDays, 28);

    final endReport = snapshot.endOfProgrammeReport(anchorDate: anchor);
    expect(endReport.periodDays, 90);
    expect(endReport.missingDays, 88);
  });

  testWidgets('SleepDiaryScreen renders disclaimer and saves entry', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(412, 1400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final repo = _FakeSleepDiaryRepository(_sampleSnapshot());

    await tester.pumpWidget(
      ProviderScope(
        overrides: [sleepDiaryRepositoryProvider.overrideWithValue(repo)],
        child: const MaterialApp(home: SleepDiaryScreen()),
      ),
    );
    await tester.pumpAndSettle();

    expect(
      find.textContaining('self-reported or calculated estimates'),
      findsOneWidget,
    );
    expect(find.textContaining('does not diagnose'), findsOneWidget);

    await tester.tap(find.text('Save Diary Entry'));
    await tester.pumpAndSettle();
    expect(repo.savedEntries, hasLength(1));
  });

  testWidgets('ProgressScreen renders reports, course progress, and charts', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(412, 1400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final repo = _FakeSleepDiaryRepository(_sampleSnapshot());

    await tester.pumpWidget(
      ProviderScope(
        overrides: [sleepDiaryRepositoryProvider.overrideWithValue(repo)],
        child: const MaterialApp(home: ProgressScreen()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('12/90'), findsOneWidget);
    expect(find.text('Personal Favourites'), findsOneWidget);
    expect(find.text('5'), findsWidgets); // favourites + chart Y-axis label
    expect(find.text('Estimated Duration Trend (hrs)'), findsOneWidget);
    expect(find.text('Quality & Morning Energy (1–5)'), findsOneWidget);

    await tester.tap(find.text('90-Day Report'));
    await tester.pumpAndSettle();
    expect(find.text('End-of-Programme Summary'), findsOneWidget);
  });
}
