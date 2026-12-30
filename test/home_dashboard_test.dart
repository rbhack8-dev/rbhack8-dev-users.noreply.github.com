import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:nidraquell/app/router/app_router.dart';
import 'package:nidraquell/app/router/app_routes.dart';
import 'package:nidraquell/app/nidraquell_app.dart';
import 'package:nidraquell/core/storage/preferences_provider.dart';
import 'package:nidraquell/features/home/data/home_dashboard_data.dart';
import 'package:nidraquell/features/home/data/home_dashboard_repository.dart';
import 'package:nidraquell/shared/widgets/nidraquell_empty_state.dart';
import 'package:nidraquell/shared/widgets/nidraquell_error_view.dart';
import 'package:nidraquell/shared/widgets/nidraquell_loading_indicator.dart';

/// Test-only stub repository (production code never uses fake data).
class _TestHomeDashboardRepository implements HomeDashboardRepository {
  _TestHomeDashboardRepository({
    this.data = const HomeDashboardData(),
    this.shouldFail = false,
    this.completer,
  });

  final HomeDashboardData data;
  bool shouldFail;
  final Completer<HomeDashboardData>? completer;
  final List<(String, bool)> routineCalls = [];

  @override
  Future<HomeDashboardData> fetchDashboard() async {
    if (completer != null) return completer!.future;
    if (shouldFail) throw Exception('Network error');
    return data;
  }

  @override
  Future<void> setRoutineCompleted({
    required String routineId,
    required bool completed,
  }) async {
    routineCalls.add((routineId, completed));
  }
}

HomeDashboardData _sampleData({bool isAuthenticated = true}) =>
    HomeDashboardData(
      isConfigured: true,
      isAuthenticated: isAuthenticated,
      displayName: 'Asha',
      currentCourseDay: 1,
      totalCourseDays: 90,
      completedLessonsCount: 1,
      totalLessonsCount: 2,
      todayLesson: const HomeLessonItem(
        id: 'l1',
        dayNumber: 1,
        title: '[SAMPLE] Evening Awareness Lesson',
        titleHi: '[SAMPLE] संध्या जागरूकता पाठ',
        summary: '[SAMPLE] Calm wind-down overview.',
        summaryHi: '[SAMPLE] शाम की शांत दिनचर्या।',
        durationMinutes: 6,
        isSample: true,
      ),
      dailyTechnique: const HomeTechniqueItem(
        id: 't1',
        category: 'breathwork',
        title: '[SAMPLE] Alternate Nostril Breathing',
        titleHi: '[SAMPLE] अनुलोम-विलोम श्वास अभ्यास',
        summary: '[SAMPLE] Slow breathing.',
        summaryHi: '[SAMPLE] धीमी श्वास।',
        durationMinutes: 8,
        isSample: true,
      ),
      todayVideo: const HomeVideoItem(
        id: 'v1',
        title: '[SAMPLE] Evening Drift Video',
        titleHi: '[SAMPLE] शाम का दृश्य मार्गदर्शन',
        description: '[SAMPLE] Placeholder guide.',
        durationSeconds: 600,
        isSample: true,
      ),
      recommendedSounds: const [
        HomeAudioItem(
          id: 'a1',
          title: '[SAMPLE] Gentle Rain',
          titleHi: '[SAMPLE] हल्की बारिश',
          category: 'soundscape',
          durationSeconds: 900,
          isSample: true,
        ),
      ],
      nutritionSummary: const HomeNutritionSummary(
        planId: 'n1',
        name: '[SAMPLE] Sattvic Evening Guide',
        nameHi: '[SAMPLE] संध्या सात्विक मार्गदर्शन',
        description: '[SAMPLE] Light evening meals.',
        descriptionHi: '[SAMPLE] हल्का संध्या भोजन।',
        featuredMealTitle: '[SAMPLE] Warm Herbal Infusion',
        featuredMealTitleHi: '[SAMPLE] गुनगुनी हर्बल चाय',
        isSample: true,
      ),
      dailyRoutines: const [
        HomeRoutineItem(
          id: 'r1',
          title: '[SAMPLE] Dim Screens & Lights',
          titleHi: '[SAMPLE] स्क्रीन और रोशनी धीमी करें',
          timeWindow: 'wind_down',
          durationMinutes: 5,
          completedToday: false,
          isSample: true,
        ),
      ],
      weeklySummary: const WeeklyProgressSummary(
        diaryEntriesLast7Days: 4,
        averageSleepQuality: 4.2,
        completedRoutinesToday: 0,
        totalRoutinesToday: 1,
      ),
    );

Future<void> _pumpHome(
  WidgetTester tester, {
  required HomeDashboardRepository repo,
  Map<String, Object> prefsValues = const {},
}) async {
  tester.view.physicalSize = const Size(412, 915);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);

  SharedPreferences.setMockInitialValues(prefsValues);
  final prefs = await SharedPreferences.getInstance();

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        homeDashboardRepositoryProvider.overrideWithValue(repo),
        appInitialLocationProvider.overrideWithValue(AppRoutes.home),
        enforceAuthGuardProvider.overrideWithValue(false),
      ],
      child: const NidraquellApp(),
    ),
  );
  await tester.pump();
}

void main() {
  testWidgets('Shows loading state while dashboard fetches', (tester) async {
    final completer = Completer<HomeDashboardData>();
    await _pumpHome(
      tester,
      repo: _TestHomeDashboardRepository(completer: completer),
    );

    expect(find.byType(NidraquellLoadingIndicator), findsOneWidget);
    completer.complete(_sampleData());
    await tester.pumpAndSettle();
  });

  testWidgets('Shows error state and retries cleanly', (tester) async {
    final repo = _TestHomeDashboardRepository(
      data: _sampleData(),
      shouldFail: true,
    );
    await _pumpHome(tester, repo: repo);
    await tester.pumpAndSettle();

    expect(find.byType(NidraquellErrorView), findsOneWidget);
    repo.shouldFail = false;

    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Asha'), findsOneWidget);
  });

  testWidgets('Shows empty state when no published content exists', (
    tester,
  ) async {
    await _pumpHome(
      tester,
      repo: _TestHomeDashboardRepository(
        data: const HomeDashboardData(isConfigured: true),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(NidraquellEmptyState), findsOneWidget);
    expect(find.text('No Published Content Yet'), findsOneWidget);
  });

  testWidgets('Renders all 13 sections and toggles authenticated routine', (
    tester,
  ) async {
    final repo = _TestHomeDashboardRepository(data: _sampleData());
    await _pumpHome(tester, repo: repo);
    await tester.pumpAndSettle();

    expect(find.textContaining('Asha'), findsOneWidget);
    expect(find.text('Day 1 of 90'), findsOneWidget);
    expect(find.text('50%'), findsOneWidget);
    expect(find.text('[SAMPLE] Evening Awareness Lesson'), findsOneWidget);
    expect(find.text('Continue Learning'), findsOneWidget);
    expect(find.text('[SAMPLE] Alternate Nostril Breathing'), findsOneWidget);
    expect(find.text('[SAMPLE] Evening Drift Video'), findsOneWidget);
    expect(find.text('[SAMPLE] Gentle Rain'), findsOneWidget);
    expect(find.text('[SAMPLE] Sattvic Evening Guide'), findsOneWidget);
    expect(find.text('[SAMPLE] Dim Screens & Lights'), findsOneWidget);
    expect(find.text('Sleep Diary'), findsOneWidget);
    expect(find.text('AI Sleep Coach'), findsOneWidget);
    expect(find.text('Weekly Progress Summary'), findsOneWidget);
    expect(find.text('4.2/5'), findsOneWidget);

    final checkbox = find.byType(CheckboxListTile);
    await tester.ensureVisible(checkbox);
    await tester.tap(checkbox);
    await tester.pump();

    expect(repo.routineCalls, [('r1', true)]);
    expect(find.text('1/1'), findsOneWidget);
  });

  testWidgets('Renders Hindi labels when locale is hi', (tester) async {
    await _pumpHome(
      tester,
      repo: _TestHomeDashboardRepository(data: _sampleData()),
      prefsValues: {'nidraquell_locale_code': 'hi'},
    );
    await tester.pumpAndSettle();

    expect(find.text('दिन 1 / 90'), findsOneWidget);
    expect(find.text('[SAMPLE] संध्या जागरूकता पाठ'), findsOneWidget);
    expect(find.text('सीखना जारी रखें'), findsOneWidget);
    expect(find.text('होम'), findsOneWidget);
    expect(find.text('यात्रा'), findsOneWidget);
    expect(find.text('ध्वनियाँ'), findsOneWidget);
    expect(find.text('AI कोच'), findsOneWidget);
    expect(find.text('प्रोफ़ाइल'), findsOneWidget);
  });

  testWidgets('Guest tapping routine sees sign-in prompt and does not save', (
    tester,
  ) async {
    final repo = _TestHomeDashboardRepository(
      data: _sampleData(isAuthenticated: false),
    );
    await _pumpHome(tester, repo: repo);
    await tester.pumpAndSettle();

    final checkbox = find.byType(CheckboxListTile);
    await tester.ensureVisible(checkbox);
    await tester.tap(checkbox);
    await tester.pump();

    expect(repo.routineCalls, isEmpty);
    expect(
      find.text('Sign in to save your daily routine progress.'),
      findsWidgets,
    );
  });

  testWidgets('Continue Learning navigates to Lessons route', (tester) async {
    await _pumpHome(
      tester,
      repo: _TestHomeDashboardRepository(data: _sampleData()),
    );
    await tester.pumpAndSettle();

    final btn = find.text('Continue Learning');
    await tester.ensureVisible(btn);
    await tester.tap(btn);
    await tester.pumpAndSettle();

    expect(find.text('Lessons'), findsWidgets);
  });
}
