import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/config/supabase_config.dart';
import '../../../core/supabase/supabase_tables.dart';
import '../../auth/presentation/auth_controller.dart';
import 'course_models.dart';

/// Contract for loading the 90-day course framework and saving lesson progress.
abstract class CourseRepository {
  Future<CourseOverviewData> fetchCourseOverview();

  Future<void> markLessonCompleted({
    required String therapyDayId,
    required String lessonId,
  });
}

/// Production [CourseRepository] backed by Supabase published tables and
/// RLS-protected `public.therapy_progress`.
///
/// Content is fetched live from the backend so administrators can publish
/// updated English/Hindi lessons without shipping an app update.
class SupabaseCourseRepository implements CourseRepository {
  SupabaseCourseRepository({this.client});

  final SupabaseClient? client;

  @override
  Future<CourseOverviewData> fetchCourseOverview() async {
    final active = client;
    if (active == null || !SupabaseConfig.isConfigured) {
      return const CourseOverviewData(isConfigured: false);
    }

    final user = active.auth.currentUser;

    final results = await Future.wait<List<Map<String, dynamic>>>([
      active
          .from(SupabaseTables.traditions)
          .select(
            'id, slug, name, name_hi, description, description_hi, sort_order, '
            'day_range_start, day_range_end, cultural_history_en, cultural_history_hi, '
            'modern_adaptation_en, modern_adaptation_hi, safety_notes_en, safety_notes_hi, '
            'evidence_grade, is_sample',
          )
          .eq('is_published', true)
          .not('day_range_start', 'is', null)
          .order('day_range_start', ascending: true),
      active
          .from(SupabaseTables.therapyDays)
          .select(
            'id, tradition_id, day_number, title, title_hi, summary, summary_hi, '
            'evidence_grade, is_sample',
          )
          .eq('is_published', true)
          .order('day_number', ascending: true),
      active
          .from(SupabaseTables.lessons)
          .select(
            'id, therapy_day_id, technique_id, title, title_hi, content, content_hi, '
            'lesson_order, duration_minutes, cultural_history_en, cultural_history_hi, '
            'modern_adaptation_en, modern_adaptation_hi, safety_notes_en, safety_notes_hi, '
            'reference_notes, evidence_grade, is_premium, is_sample',
          )
          .eq('is_published', true)
          .order('lesson_order', ascending: true),
      active
          .from(SupabaseTables.evidenceSources)
          .select(
            'id, technique_id, title, authors, publication, publication_year, '
            'source_url, summary, evidence_grade, is_sample',
          )
          .eq('is_published', true),
    ]);

    final completedLessonIds = <String>{};
    if (user != null) {
      final progressRows = await active
          .from(SupabaseTables.therapyProgress)
          .select('lesson_id, status')
          .eq('user_id', user.id)
          .eq('status', 'completed');
      for (final row in progressRows) {
        final lessonId = row['lesson_id'] as String?;
        if (lessonId != null) completedLessonIds.add(lessonId);
      }
    }

    return CourseOverviewData(
      isConfigured: true,
      isAuthenticated: user != null,
      traditions: results[0]
          .map(CourseTradition.fromMap)
          .toList(growable: false),
      days: results[1].map(CourseDay.fromMap).toList(growable: false),
      lessons: results[2].map(CourseLesson.fromMap).toList(growable: false),
      evidenceSources: results[3]
          .map(CourseEvidenceSource.fromMap)
          .toList(growable: false),
      completedLessonIds: completedLessonIds,
    );
  }

  @override
  Future<void> markLessonCompleted({
    required String therapyDayId,
    required String lessonId,
  }) async {
    final active = client;
    if (active == null || !SupabaseConfig.isConfigured) {
      throw const AuthException('Supabase is not configured.');
    }
    final user = active.auth.currentUser;
    if (user == null) {
      throw const AuthException('Sign in to save your course progress.');
    }

    final existing = await active
        .from(SupabaseTables.therapyProgress)
        .select('id')
        .eq('user_id', user.id)
        .eq('therapy_day_id', therapyDayId)
        .eq('lesson_id', lessonId)
        .maybeSingle();

    final nowIso = DateTime.now().toUtc().toIso8601String();
    if (existing != null && existing['id'] != null) {
      await active
          .from(SupabaseTables.therapyProgress)
          .update({
            'status': 'completed',
            'completion_percent': 100,
            'completed_at': nowIso,
          })
          .eq('id', existing['id'] as String);
    } else {
      await active.from(SupabaseTables.therapyProgress).insert({
        'user_id': user.id,
        'therapy_day_id': therapyDayId,
        'lesson_id': lessonId,
        'status': 'completed',
        'completion_percent': 100,
        'completed_at': nowIso,
      });
    }
  }
}

final courseRepositoryProvider = Provider<CourseRepository>((ref) {
  final client = ref.watch(supabaseClientProvider);
  return SupabaseCourseRepository(client: client);
});
