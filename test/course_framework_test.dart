import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:nidraquell/app/router/app_router.dart';
import 'package:nidraquell/app/router/app_routes.dart';
import 'package:nidraquell/app/nidraquell_app.dart';
import 'package:nidraquell/core/storage/preferences_provider.dart';
import 'package:nidraquell/features/course/data/course_models.dart';
import 'package:nidraquell/features/course/data/course_repository.dart';
import 'package:nidraquell/features/course/presentation/course_screen.dart';

/// Test-only in-memory [CourseRepository]. Production code always reads
/// live Supabase tables.
class _TestCourseRepository implements CourseRepository {
  _TestCourseRepository(this.data);

  final CourseOverviewData data;
  final List<(String, String)> completedCalls = [];

  @override
  Future<CourseOverviewData> fetchCourseOverview() async => data;

  @override
  Future<void> markLessonCompleted({
    required String therapyDayId,
    required String lessonId,
  }) async {
    completedCalls.add((therapyDayId, lessonId));
  }
}

CourseOverviewData _sampleOverview({
  bool isAuthenticated = true,
  Set<String> completedLessonIds = const {},
}) {
  return CourseOverviewData(
    isConfigured: true,
    isAuthenticated: isAuthenticated,
    traditions: const [
      CourseTradition(
        id: 't1',
        slug: 'indian',
        name: '[SAMPLE] Indian Traditions',
        nameHi: '[SAMPLE] भारतीय परंपराएँ',
        description: '[SAMPLE] Days 1–15 section',
        descriptionHi: '[SAMPLE] दिन 1–15 अनुभाग',
        sortOrder: 1,
        dayRangeStart: 1,
        dayRangeEnd: 15,
        culturalHistoryEn: '[SAMPLE] Historical placeholder',
        culturalHistoryHi: '[SAMPLE] ऐतिहासिक प्लेसहोल्डर',
        modernAdaptationEn: '[SAMPLE] Modern adaptation placeholder',
        modernAdaptationHi: '[SAMPLE] आधुनिक रूपांतरण प्लेसहोल्डर',
        safetyNotesEn: '[SAMPLE] Safety placeholder',
        safetyNotesHi: '[SAMPLE] सुरक्षा प्लेसहोल्डर',
        evidenceGrade: EvidenceGrade.b,
        isSample: true,
      ),
      CourseTradition(
        id: 't2',
        slug: 'chinese',
        name: '[SAMPLE] Chinese Traditions',
        nameHi: '[SAMPLE] चीनी परंपराएँ',
        description: '[SAMPLE] Days 16–30 section',
        descriptionHi: '[SAMPLE] दिन 16–30 अनुभाग',
        sortOrder: 2,
        dayRangeStart: 16,
        dayRangeEnd: 30,
        evidenceGrade: EvidenceGrade.c,
        isSample: true,
      ),
      CourseTradition(
        id: 't3',
        slug: 'japanese',
        name: '[SAMPLE] Japanese Traditions',
        nameHi: '[SAMPLE] जापानी परंपराएँ',
        description: '[SAMPLE] Days 31–45 section',
        descriptionHi: '[SAMPLE] दिन 31–45 अनुभाग',
        sortOrder: 3,
        dayRangeStart: 31,
        dayRangeEnd: 45,
        evidenceGrade: EvidenceGrade.c,
        isSample: true,
      ),
      CourseTradition(
        id: 't4',
        slug: 'tibetan',
        name: '[SAMPLE] Tibetan and Himalayan-inspired Practices',
        nameHi: '[SAMPLE] तिब्बती एवं हिमालय-प्रेरित अभ्यास',
        description: '[SAMPLE] Days 46–60 section',
        descriptionHi: '[SAMPLE] दिन 46–60 अनुभाग',
        sortOrder: 4,
        dayRangeStart: 46,
        dayRangeEnd: 60,
        evidenceGrade: EvidenceGrade.d,
        isSample: true,
      ),
      CourseTradition(
        id: 't5',
        slug: 'mediterranean',
        name: '[SAMPLE] Ancient Mediterranean Traditions',
        nameHi: '[SAMPLE] प्राचीन भूमध्यसागरीय परंपराएँ',
        description: '[SAMPLE] Days 61–75 section',
        descriptionHi: '[SAMPLE] दिन 61–75 अनुभाग',
        sortOrder: 5,
        dayRangeStart: 61,
        dayRangeEnd: 75,
        evidenceGrade: EvidenceGrade.b,
        isSample: true,
      ),
      CourseTradition(
        id: 't6',
        slug: 'nordic',
        name: '[SAMPLE] Nordic and Other World Traditions',
        nameHi: '[SAMPLE] नॉर्डिक और अन्य विश्व परंपराएँ',
        description: '[SAMPLE] Days 76–90 section',
        descriptionHi: '[SAMPLE] दिन 76–90 अनुभाग',
        sortOrder: 6,
        dayRangeStart: 76,
        dayRangeEnd: 90,
        evidenceGrade: EvidenceGrade.a,
        isSample: true,
      ),
    ],
    days: const [
      CourseDay(
        id: 'd1',
        traditionId: 't1',
        dayNumber: 1,
        title: '[SAMPLE] Day 1',
        titleHi: '[SAMPLE] दिन 1',
        summary: '[SAMPLE] Summary 1',
        summaryHi: '[SAMPLE] सारांश 1',
        evidenceGrade: EvidenceGrade.b,
        isSample: true,
      ),
      CourseDay(
        id: 'd2',
        traditionId: 't1',
        dayNumber: 2,
        title: '[SAMPLE] Day 2',
        titleHi: '[SAMPLE] दिन 2',
        summary: '[SAMPLE] Summary 2',
        summaryHi: '[SAMPLE] सारांश 2',
        evidenceGrade: EvidenceGrade.b,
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
        content: '[SAMPLE] Content 1',
        contentHi: '[SAMPLE] सामग्री 1',
        lessonOrder: 1,
        durationMinutes: 6,
        culturalHistoryEn: '[SAMPLE] History 1',
        culturalHistoryHi: '[SAMPLE] इतिहास 1',
        modernAdaptationEn: '[SAMPLE] Adaptation 1',
        modernAdaptationHi: '[SAMPLE] रूपांतरण 1',
        safetyNotesEn: '[SAMPLE] Safety 1',
        safetyNotesHi: '[SAMPLE] सुरक्षा 1',
        referenceNotes: '[SAMPLE] Ref 1',
        evidenceGrade: EvidenceGrade.b,
        isSample: true,
      ),
      CourseLesson(
        id: 'l2',
        therapyDayId: 'd2',
        title: '[SAMPLE] Lesson 2',
        titleHi: '[SAMPLE] पाठ 2',
        content: '[SAMPLE] Content 2',
        contentHi: '[SAMPLE] सामग्री 2',
        lessonOrder: 1,
        durationMinutes: 8,
        culturalHistoryEn: '[SAMPLE] History 2',
        modernAdaptationEn: '[SAMPLE] Adaptation 2',
        safetyNotesEn: '[SAMPLE] Safety 2',
        referenceNotes: '[SAMPLE] Ref 2',
        evidenceGrade: EvidenceGrade.b,
        isSample: true,
      ),
    ],
    evidenceSources: const [
      CourseEvidenceSource(
        id: 'e1',
        techniqueId: 'tech1',
        title: '[SAMPLE] Evidence Citation',
        evidenceGrade: EvidenceGrade.b,
        isSample: true,
      ),
    ],
    completedLessonIds: completedLessonIds,
  );
}

Future<void> _pumpAt(
  WidgetTester tester, {
  required String route,
  required CourseRepository repo,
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
        courseRepositoryProvider.overrideWithValue(repo),
        appInitialLocationProvider.overrideWithValue(route),
        enforceAuthGuardProvider.overrideWithValue(false),
      ],
      child: const NidraquellApp(),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  group('Course progression & access logic', () {
    test('sequentially locks/unlocks lessons and computes completion', () {
      final fresh = _sampleOverview();
      expect(fresh.accessStateFor('l1'), LessonAccessState.unlocked);
      expect(fresh.accessStateFor('l2'), LessonAccessState.locked);
      expect(fresh.resumeLesson?.id, 'l1');
      expect(fresh.progressPercent, 0);
      expect(fresh.isCourseCompleted, isFalse);

      final afterOne = _sampleOverview(completedLessonIds: {'l1'});
      expect(afterOne.accessStateFor('l1'), LessonAccessState.completed);
      expect(afterOne.accessStateFor('l2'), LessonAccessState.unlocked);
      expect(afterOne.resumeLesson?.id, 'l2');
      expect(afterOne.progressPercent, 50);
      expect(afterOne.isCourseCompleted, isFalse);

      final done = _sampleOverview(completedLessonIds: {'l1', 'l2'});
      expect(done.progressPercent, 100);
      expect(done.isCourseCompleted, isTrue);
    });
  });

  group('Phase 6 Course UI', () {
    testWidgets(
      'Course overview displays all 6 tradition sections and ranges',
      (tester) async {
        tester.view.physicalSize = const Size(412, 915);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        SharedPreferences.setMockInitialValues(const {});
        final prefs = await SharedPreferences.getInstance();

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              sharedPreferencesProvider.overrideWithValue(prefs),
              courseRepositoryProvider.overrideWithValue(
                _TestCourseRepository(_sampleOverview()),
              ),
            ],
            child: const MaterialApp(home: CourseScreen()),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Resume Course'), findsOneWidget);
        expect(find.text('Days 1–15'), findsOneWidget);
        expect(find.text('Days 16–30'), findsOneWidget);
        expect(find.text('Days 31–45'), findsOneWidget);
        expect(find.text('Days 46–60'), findsOneWidget);
        expect(find.text('Days 61–75'), findsOneWidget);
        expect(find.text('Days 76–90'), findsOneWidget);
      },
    );

    testWidgets(
      'Tradition detail separates cultural history from modern adaptation and shows locked state',
      (tester) async {
        await _pumpAt(
          tester,
          route: AppRoutes.traditionDetailPath('t1'),
          repo: _TestCourseRepository(_sampleOverview()),
        );

        expect(find.text('Cultural History'), findsOneWidget);
        expect(find.text('Modern Adaptation'), findsOneWidget);
        expect(find.text('Safety Information'), findsOneWidget);
        expect(find.text('Unlocked'), findsOneWidget);
        expect(find.text('Locked'), findsOneWidget);
      },
    );

    testWidgets(
      'Lesson detail shows evidence grade, references, safety, and marks complete for auth user',
      (tester) async {
        final repo = _TestCourseRepository(_sampleOverview());
        await _pumpAt(
          tester,
          route: AppRoutes.lessonDetailPath('l1'),
          repo: repo,
        );

        expect(find.text('B • Moderate evidence'), findsOneWidget);
        expect(find.text('References'), findsOneWidget);
        expect(find.text('• [SAMPLE] Evidence Citation'), findsOneWidget);

        final btn = find.text('Mark Lesson Complete');
        await tester.ensureVisible(btn);
        await tester.tap(btn);
        await tester.pumpAndSettle();

        expect(repo.completedCalls, [('d1', 'l1')]);
        expect(find.text('Completed'), findsWidgets);
      },
    );

    testWidgets(
      'Completing final lesson navigates to Course Completion screen',
      (tester) async {
        final repo = _TestCourseRepository(
          _sampleOverview(completedLessonIds: {'l1'}),
        );
        await _pumpAt(
          tester,
          route: AppRoutes.lessonDetailPath('l2'),
          repo: repo,
        );

        final btn = find.text('Mark Lesson Complete');
        await tester.ensureVisible(btn);
        await tester.tap(btn);
        await tester.pumpAndSettle();

        expect(find.text('Course Completed'), findsWidgets);
        expect(find.text('Return Home'), findsOneWidget);
      },
    );

    testWidgets('Locked lesson route refuses access', (tester) async {
      await _pumpAt(
        tester,
        route: AppRoutes.lessonDetailPath('l2'),
        repo: _TestCourseRepository(_sampleOverview()),
      );

      expect(find.text('Locked'), findsOneWidget);
      expect(
        find.text('Complete the previous lesson to unlock this one.'),
        findsOneWidget,
      );
    });

    testWidgets('Hindi locale renders Hindi tradition and lesson labels', (
      tester,
    ) async {
      await _pumpAt(
        tester,
        route: AppRoutes.traditionDetailPath('t1'),
        repo: _TestCourseRepository(_sampleOverview()),
        prefsValues: {'nidraquell_locale_code': 'hi'},
      );

      expect(find.text('[SAMPLE] भारतीय परंपराएँ'), findsOneWidget);
      expect(find.text('सांस्कृतिक इतिहास'), findsOneWidget);
      expect(find.text('आधुनिक कल्याण रूपांतरण'), findsOneWidget);
      expect(find.text('सुरक्षा जानकारी'), findsOneWidget);
    });
  });
}
