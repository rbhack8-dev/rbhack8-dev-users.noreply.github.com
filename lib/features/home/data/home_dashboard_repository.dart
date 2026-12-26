import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/config/supabase_config.dart';
import '../../../core/supabase/supabase_tables.dart';
import '../../auth/presentation/auth_controller.dart';
import 'home_dashboard_data.dart';

/// Contract for loading and updating the Phase 5 Home Dashboard.
abstract class HomeDashboardRepository {
  Future<HomeDashboardData> fetchDashboard();

  Future<void> setRoutineCompleted({
    required String routineId,
    required bool completed,
  });
}

/// Production [HomeDashboardRepository] reading published educational content
/// and RLS-protected private user records from Supabase.
///
/// Never embeds hardcoded production content.
class SupabaseHomeDashboardRepository implements HomeDashboardRepository {
  SupabaseHomeDashboardRepository({this.client});

  final SupabaseClient? client;

  String _todayIsoDate() {
    final now = DateTime.now();
    final month = now.month.toString().padLeft(2, '0');
    final day = now.day.toString().padLeft(2, '0');
    return '${now.year}-$month-$day';
  }

  String _sevenDaysAgoIsoDate() {
    final past = DateTime.now().subtract(const Duration(days: 6));
    final month = past.month.toString().padLeft(2, '0');
    final day = past.day.toString().padLeft(2, '0');
    return '${past.year}-$month-$day';
  }

  @override
  Future<HomeDashboardData> fetchDashboard() async {
    final active = client;
    if (active == null || !SupabaseConfig.isConfigured) {
      return const HomeDashboardData(isConfigured: false);
    }

    final user = active.auth.currentUser;
    final today = _todayIsoDate();

    // Fetch public published content in parallel.
    final results = await Future.wait<List<Map<String, dynamic>>>([
      active
          .from(SupabaseTables.therapyDays)
          .select(
            'id, day_number, title, title_hi, summary, summary_hi, is_sample',
          )
          .eq('is_published', true)
          .order('day_number', ascending: true),
      active
          .from(SupabaseTables.lessons)
          .select(
            'id, therapy_day_id, title, title_hi, duration_minutes, is_sample',
          )
          .eq('is_published', true)
          .order('lesson_order', ascending: true),
      active
          .from(SupabaseTables.techniques)
          .select('id, category, duration_minutes, is_sample')
          .eq('is_published', true)
          .limit(1),
      active
          .from(SupabaseTables.techniqueTranslations)
          .select('technique_id, locale, title, summary, is_sample')
          .eq('is_published', true),
      active
          .from(SupabaseTables.hypnosisVideos)
          .select(
            'id, title, title_hi, description, duration_seconds, is_sample',
          )
          .eq('is_published', true)
          .limit(1),
      active
          .from(SupabaseTables.audioTracks)
          .select('id, title, title_hi, category, duration_seconds, is_sample')
          .eq('is_published', true)
          .limit(4),
      active
          .from(SupabaseTables.dietPlans)
          .select('id, name, name_hi, description, description_hi, is_sample')
          .eq('is_published', true)
          .limit(1),
      active
          .from(SupabaseTables.mealOptions)
          .select('diet_plan_id, title, title_hi, sort_order')
          .eq('is_published', true)
          .order('sort_order', ascending: true)
          .limit(1),
      active
          .from(SupabaseTables.dailyRoutines)
          .select(
            'id, title, title_hi, time_window, duration_minutes, sort_order, is_sample',
          )
          .eq('is_published', true)
          .order('sort_order', ascending: true),
    ]);

    final therapyDays = results[0];
    final lessons = results[1];
    final techniques = results[2];
    final translations = results[3];
    final videos = results[4];
    final audios = results[5];
    final dietPlans = results[6];
    final mealOptions = results[7];
    final routinesRaw = results[8];

    // Private user state (strictly RLS-scoped when authenticated).
    var displayName = '';
    var completedLessons = <String>{};
    var completedRoutineIds = <String>{};
    var diaryEntriesLast7Days = 0;
    double? avgQuality;

    if (user != null) {
      final profileRow = await active
          .from(SupabaseTables.profiles)
          .select('display_name')
          .eq('id', user.id)
          .maybeSingle();
      displayName = (profileRow?['display_name'] as String?) ?? '';

      final progressRows = await active
          .from(SupabaseTables.therapyProgress)
          .select('lesson_id, status')
          .eq('user_id', user.id)
          .eq('status', 'completed');
      for (final row in progressRows) {
        final lessonId = row['lesson_id'] as String?;
        if (lessonId != null) completedLessons.add(lessonId);
      }

      final routineProgRows = await active
          .from(SupabaseTables.routineProgress)
          .select('routine_id, completed')
          .eq('user_id', user.id)
          .eq('progress_date', today)
          .eq('completed', true);
      for (final row in routineProgRows) {
        final rid = row['routine_id'] as String?;
        if (rid != null) completedRoutineIds.add(rid);
      }

      final diaryRows = await active
          .from(SupabaseTables.sleepDiaries)
          .select('sleep_quality')
          .eq('user_id', user.id)
          .gte('entry_date', _sevenDaysAgoIsoDate());
      diaryEntriesLast7Days = diaryRows.length;
      final qualities = diaryRows
          .map((r) => r['sleep_quality'])
          .whereType<num>()
          .toList();
      if (qualities.isNotEmpty) {
        avgQuality = qualities.reduce((a, b) => a + b) / qualities.length;
      }
    }

    // Resolve current day & today's lesson.
    final dayById = {for (final d in therapyDays) d['id'] as String: d};
    HomeLessonItem? todayLesson;
    var currentDay = 1;
    if (lessons.isNotEmpty) {
      final nextLesson = lessons.firstWhere(
        (l) => !completedLessons.contains(l['id']),
        orElse: () => lessons.first,
      );
      final day = dayById[nextLesson['therapy_day_id']];
      currentDay = (day?['day_number'] as int?) ?? 1;
      todayLesson = HomeLessonItem(
        id: nextLesson['id'] as String,
        dayNumber: currentDay,
        title: (nextLesson['title'] as String?) ?? '',
        titleHi: (nextLesson['title_hi'] as String?) ?? '',
        summary: (day?['summary'] as String?) ?? '',
        summaryHi: (day?['summary_hi'] as String?) ?? '',
        durationMinutes: nextLesson['duration_minutes'] as int?,
        isSample: (nextLesson['is_sample'] as bool?) ?? false,
      );
    } else if (therapyDays.isNotEmpty) {
      final firstDay = therapyDays.first;
      currentDay = (firstDay['day_number'] as int?) ?? 1;
      todayLesson = HomeLessonItem(
        id: firstDay['id'] as String,
        dayNumber: currentDay,
        title: (firstDay['title'] as String?) ?? '',
        titleHi: (firstDay['title_hi'] as String?) ?? '',
        summary: (firstDay['summary'] as String?) ?? '',
        summaryHi: (firstDay['summary_hi'] as String?) ?? '',
        isSample: (firstDay['is_sample'] as bool?) ?? false,
      );
    }

    // Daily relaxation technique (EN + HI translations).
    HomeTechniqueItem? dailyTechnique;
    if (techniques.isNotEmpty) {
      final tech = techniques.first;
      final techId = tech['id'] as String;
      Map<String, dynamic>? enRow;
      Map<String, dynamic>? hiRow;
      for (final t in translations) {
        if (t['technique_id'] == techId) {
          if (t['locale'] == 'en') enRow = t;
          if (t['locale'] == 'hi') hiRow = t;
        }
      }
      dailyTechnique = HomeTechniqueItem(
        id: techId,
        category: (tech['category'] as String?) ?? 'general',
        title: (enRow?['title'] as String?) ?? '',
        titleHi: (hiRow?['title'] as String?) ?? '',
        summary: (enRow?['summary'] as String?) ?? '',
        summaryHi: (hiRow?['summary'] as String?) ?? '',
        durationMinutes: tech['duration_minutes'] as int?,
        isSample: (tech['is_sample'] as bool?) ?? false,
      );
    }

    // Today's guided video.
    HomeVideoItem? todayVideo;
    if (videos.isNotEmpty) {
      final v = videos.first;
      todayVideo = HomeVideoItem(
        id: v['id'] as String,
        title: (v['title'] as String?) ?? '',
        titleHi: (v['title_hi'] as String?) ?? '',
        description: (v['description'] as String?) ?? '',
        durationSeconds: v['duration_seconds'] as int?,
        isSample: (v['is_sample'] as bool?) ?? false,
      );
    }

    // Recommended sleep sounds.
    final recommendedSounds = audios
        .map(
          (a) => HomeAudioItem(
            id: a['id'] as String,
            title: (a['title'] as String?) ?? '',
            titleHi: (a['title_hi'] as String?) ?? '',
            category: (a['category'] as String?) ?? 'soundscape',
            durationSeconds: a['duration_seconds'] as int?,
            isSample: (a['is_sample'] as bool?) ?? false,
          ),
        )
        .toList(growable: false);

    // Daily nutrition summary.
    HomeNutritionSummary? nutritionSummary;
    if (dietPlans.isNotEmpty) {
      final p = dietPlans.first;
      final meal = mealOptions.isNotEmpty ? mealOptions.first : null;
      nutritionSummary = HomeNutritionSummary(
        planId: p['id'] as String,
        name: (p['name'] as String?) ?? '',
        nameHi: (p['name_hi'] as String?) ?? '',
        description: (p['description'] as String?) ?? '',
        descriptionHi: (p['description_hi'] as String?) ?? '',
        featuredMealTitle: meal?['title'] as String?,
        featuredMealTitleHi: meal?['title_hi'] as String?,
        isSample: (p['is_sample'] as bool?) ?? false,
      );
    }

    // Daily routine checklist.
    final dailyRoutines = routinesRaw
        .map(
          (r) => HomeRoutineItem(
            id: r['id'] as String,
            title: (r['title'] as String?) ?? '',
            titleHi: (r['title_hi'] as String?) ?? '',
            timeWindow: (r['time_window'] as String?) ?? 'evening',
            durationMinutes: r['duration_minutes'] as int?,
            completedToday: completedRoutineIds.contains(r['id']),
            isSample: (r['is_sample'] as bool?) ?? false,
          ),
        )
        .toList(growable: false);

    final completedTodayCount = dailyRoutines
        .where((r) => r.completedToday)
        .length;

    return HomeDashboardData(
      isConfigured: true,
      isAuthenticated: user != null,
      displayName: displayName,
      currentCourseDay: currentDay,
      totalCourseDays: 90,
      completedLessonsCount: completedLessons.length,
      totalLessonsCount: lessons.length,
      todayLesson: todayLesson,
      dailyTechnique: dailyTechnique,
      todayVideo: todayVideo,
      recommendedSounds: recommendedSounds,
      nutritionSummary: nutritionSummary,
      dailyRoutines: dailyRoutines,
      weeklySummary: WeeklyProgressSummary(
        diaryEntriesLast7Days: diaryEntriesLast7Days,
        averageSleepQuality: avgQuality,
        completedRoutinesToday: completedTodayCount,
        totalRoutinesToday: dailyRoutines.length,
      ),
    );
  }

  @override
  Future<void> setRoutineCompleted({
    required String routineId,
    required bool completed,
  }) async {
    final active = client;
    if (active == null || !SupabaseConfig.isConfigured) {
      throw const AuthException('Supabase is not configured.');
    }
    final user = active.auth.currentUser;
    if (user == null) {
      throw const AuthException('Sign in to save your daily routine progress.');
    }

    await active.from(SupabaseTables.routineProgress).upsert({
      'user_id': user.id,
      'routine_id': routineId,
      'progress_date': _todayIsoDate(),
      'completed': completed,
      'completed_at': completed
          ? DateTime.now().toUtc().toIso8601String()
          : null,
    }, onConflict: 'user_id,routine_id,progress_date');
  }
}

final homeDashboardRepositoryProvider = Provider<HomeDashboardRepository>((
  ref,
) {
  final client = ref.watch(supabaseClientProvider);
  return SupabaseHomeDashboardRepository(client: client);
});
