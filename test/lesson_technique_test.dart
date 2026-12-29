import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:somniva_app/app/router/app_router.dart';
import 'package:somniva_app/app/router/app_routes.dart';
import 'package:somniva_app/app/somniva_app.dart';
import 'package:somniva_app/core/storage/preferences_provider.dart';
import 'package:somniva_app/features/course/data/course_models.dart';
import 'package:somniva_app/features/course/data/course_repository.dart';
import 'package:somniva_app/features/lessons/data/lesson_technique_repository.dart';
import 'package:somniva_app/features/lessons/data/technique_models.dart';

/// Test-only in-memory repository for Phase 7 tests.
class _TestLessonTechniqueRepository implements LessonTechniqueRepository {
  _TestLessonTechniqueRepository({
    this.detail,
    this.savedState = const SavedItemState(),
  });

  final TechniqueDetail? detail;
  SavedItemState savedState;
  final List<(String, String, UserSavedKind, bool)> saveCalls = [];
  final List<(String, String, int)> resumeCalls = [];
  final List<(String, String, String)> reportCalls = [];

  @override
  Future<TechniqueDetail?> fetchTechniqueDetail(String techniqueId) async =>
      detail;

  @override
  Future<SavedItemState> fetchSavedState({
    required String itemType,
    required String itemId,
    String? therapyDayId,
  }) async => savedState;

  @override
  Future<void> setSavedItem({
    required String itemType,
    required String itemId,
    required UserSavedKind kind,
    required bool saved,
  }) async {
    saveCalls.add((itemType, itemId, kind, saved));
    savedState = kind == UserSavedKind.favourite
        ? savedState.copyWith(isFavourite: saved)
        : savedState.copyWith(isBookmarked: saved);
  }

  @override
  Future<void> saveResumePosition({
    required String therapyDayId,
    required String lessonId,
    required int positionSeconds,
  }) async {
    resumeCalls.add((therapyDayId, lessonId, positionSeconds));
    savedState = savedState.copyWith(resumePositionSeconds: positionSeconds);
  }

  @override
  Future<void> reportInaccurateContent({
    required String entityType,
    required String entityId,
    required String message,
  }) async {
    reportCalls.add((entityType, entityId, message));
  }
}

class _TestCourseRepo implements CourseRepository {
  _TestCourseRepo(this.data);
  final CourseOverviewData data;

  @override
  Future<CourseOverviewData> fetchCourseOverview() async => data;

  @override
  Future<void> markLessonCompleted({
    required String therapyDayId,
    required String lessonId,
  }) async {}
}

TechniqueDetail _sampleTechnique({bool isAuthenticated = true}) =>
    TechniqueDetail(
      id: 'tech1',
      slug: 'sample-nadi-shodhana',
      category: 'breathwork',
      difficulty: 'beginner',
      originalName: 'Nāḍī Śodhana',
      culturalOrigin: '[SAMPLE] South Asia',
      durationMinutes: 8,
      evidenceGrade: EvidenceGrade.b,
      english: const TechniqueTranslation(
        locale: 'en',
        title: '[SAMPLE] Alternate Nostril Breathing',
        summary: '[SAMPLE] Gentle evening breathwork.',
        benefits: '[SAMPLE] Calm awareness.',
        precautions: '[SAMPLE] Stop if dizzy.',
        historicalBackground: '[SAMPLE] Verified history placeholder.',
        traditionalPurpose: '[SAMPLE] Traditional purpose placeholder.',
        modernInterpretation: '[SAMPLE] Non-medical relaxation framing.',
        contraindications: '[SAMPLE] Acute breathing discomfort.',
        beginnerModifications: '[SAMPLE] Start with 2–3 minutes.',
        steps: ['[SAMPLE] Sit comfortably.', '[SAMPLE] Breathe calmly.'],
      ),
      hindi: const TechniqueTranslation(
        locale: 'hi',
        title: '[SAMPLE] अनुलोम-विलोम श्वास अभ्यास',
        summary: '[SAMPLE] शांत संध्या श्वास अभ्यास।',
      ),
      references: const [
        CourseEvidenceSource(
          id: 'e1',
          techniqueId: 'tech1',
          title: '[SAMPLE] Placeholder Citation',
          evidenceGrade: EvidenceGrade.b,
          isSample: true,
        ),
      ],
      relatedAudio: const [
        RelatedMediaItem(
          id: 'a1',
          title: '[SAMPLE] Gentle Rain',
          titleHi: '[SAMPLE] हल्की बारिश',
          isSample: true,
        ),
      ],
      relatedVideos: const [
        RelatedMediaItem(
          id: 'v1',
          title: '[SAMPLE] Evening Drift Video',
          titleHi: '[SAMPLE] शाम का दृश्य मार्गदर्शन',
          isSample: true,
        ),
      ],
      isSample: true,
      isAuthenticated: isAuthenticated,
    );

CourseOverviewData _sampleCourse({bool isAuthenticated = true}) =>
    CourseOverviewData(
      isConfigured: true,
      isAuthenticated: isAuthenticated,
      days: const [
        CourseDay(
          id: 'd1',
          dayNumber: 1,
          title: '[SAMPLE] Day 1',
          titleHi: '[SAMPLE] दिन 1',
          summary: '[SAMPLE] Summary',
          summaryHi: '[SAMPLE] सारांश',
          isSample: true,
        ),
      ],
      lessons: const [
        CourseLesson(
          id: 'l1',
          therapyDayId: 'd1',
          techniqueId: 'tech1',
          title: '[SAMPLE] Lesson 1',
          titleHi: '[SAMPLE] पाठ 1',
          content: '[SAMPLE] Lesson body.',
          contentHi: '[SAMPLE] पाठ सामग्री।',
          lessonOrder: 1,
          durationMinutes: 5,
          evidenceGrade: EvidenceGrade.b,
          isSample: true,
        ),
      ],
    );

Future<void> _pumpRoute(
  WidgetTester tester, {
  required String route,
  required LessonTechniqueRepository techRepo,
  CourseRepository? courseRepo,
}) async {
  tester.view.physicalSize = const Size(412, 915);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);

  SharedPreferences.setMockInitialValues({});
  final prefs = await SharedPreferences.getInstance();

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        lessonTechniqueRepositoryProvider.overrideWithValue(techRepo),
        if (courseRepo != null)
          courseRepositoryProvider.overrideWithValue(courseRepo),
        appInitialLocationProvider.overrideWithValue(route),
        enforceAuthGuardProvider.overrideWithValue(false),
      ],
      child: const SomnivaApp(),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets(
    'Technique detail displays all required sections and saves fav/bookmark',
    (tester) async {
      final repo = _TestLessonTechniqueRepository(detail: _sampleTechnique());
      await _pumpRoute(
        tester,
        route: AppRoutes.techniqueDetailPath('tech1'),
        techRepo: repo,
      );

      expect(find.text('[SAMPLE] Alternate Nostril Breathing'), findsOneWidget);
      expect(find.textContaining('Nāḍī Śodhana'), findsOneWidget);
      expect(find.text('English Translation'), findsOneWidget);
      expect(find.text('Hindi Translation'), findsOneWidget);
      expect(find.text('Cultural Origin'), findsOneWidget);
      expect(find.text('Historical Background'), findsOneWidget);
      expect(find.text('Traditional Purpose'), findsOneWidget);
      expect(find.text('Modern Interpretation'), findsOneWidget);
      expect(find.text('B • Moderate evidence'), findsOneWidget);
      expect(find.text('Scientific References'), findsOneWidget);
      expect(find.text('Potential Wellness Benefits'), findsOneWidget);
      expect(find.text('Step-by-Step Practice Instructions'), findsOneWidget);
      expect(find.text('Beginner Modifications'), findsOneWidget);
      expect(find.text('Safety Precautions'), findsOneWidget);
      expect(find.text('Contraindications'), findsOneWidget);
      expect(find.text('Related Audio'), findsOneWidget);
      expect(find.text('Related Video'), findsOneWidget);

      await tester.tap(find.text('Favourite'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Bookmark'));
      await tester.pumpAndSettle();

      expect(repo.saveCalls, [
        ('technique', 'tech1', UserSavedKind.favourite, true),
        ('technique', 'tech1', UserSavedKind.bookmark, true),
      ]);
    },
  );

  testWidgets('Guest tapping Favourite sees sign-in prompt and does not save', (
    tester,
  ) async {
    final repo = _TestLessonTechniqueRepository(
      detail: _sampleTechnique(isAuthenticated: false),
    );
    await _pumpRoute(
      tester,
      route: AppRoutes.techniqueDetailPath('tech1'),
      techRepo: repo,
    );

    await tester.tap(find.text('Favourite'));
    await tester.pump();
    expect(repo.saveCalls, isEmpty);
    expect(
      find.text('Please sign in to save favourites, bookmarks, or reports.'),
      findsOneWidget,
    );
  });

  testWidgets(
    'Lesson player saves resume position and submits inaccuracy report',
    (tester) async {
      final repo = _TestLessonTechniqueRepository(
        detail: _sampleTechnique(),
        savedState: const SavedItemState(resumePositionSeconds: 45),
      );
      await _pumpRoute(
        tester,
        route: AppRoutes.lessonDetailPath('l1'),
        techRepo: repo,
        courseRepo: _TestCourseRepo(_sampleCourse()),
      );

      expect(find.text('Daily Lesson Player'), findsOneWidget);
      expect(find.text('00:45 / 05:00'), findsOneWidget);

      await tester.tap(find.text('Save Progress'));
      await tester.pumpAndSettle();
      expect(repo.resumeCalls, [('d1', 'l1', 45)]);

      final reportBtn = find.text('Report Inaccurate Content');
      await tester.ensureVisible(reportBtn);
      await tester.tap(reportBtn);
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byType(TextField),
        'Citation year needs verification',
      );
      await tester.tap(find.text('Submit Report'));
      await tester.pumpAndSettle();

      expect(repo.reportCalls, [
        ('lesson', 'l1', 'Citation year needs verification'),
      ]);
    },
  );
}
