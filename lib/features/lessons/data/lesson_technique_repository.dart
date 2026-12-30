import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/config/supabase_config.dart';
import '../../../core/supabase/supabase_tables.dart';
import '../../auth/data/auth_repository.dart';
import '../../auth/presentation/auth_controller.dart';
import '../../course/data/course_models.dart';
import 'technique_models.dart';

/// Contract for Phase 7 technique details, favourites/bookmarks, lesson resume
/// position, and inaccurate-content reporting.
abstract class LessonTechniqueRepository {
  Future<TechniqueDetail?> fetchTechniqueDetail(String techniqueId);

  Future<SavedItemState> fetchSavedState({
    required String itemType,
    required String itemId,
    String? therapyDayId,
  });

  Future<void> setSavedItem({
    required String itemType,
    required String itemId,
    required UserSavedKind kind,
    required bool saved,
  });

  Future<void> saveResumePosition({
    required String therapyDayId,
    required String lessonId,
    required int positionSeconds,
  });

  Future<void> reportInaccurateContent({
    required String entityType,
    required String entityId,
    required String message,
  });
}

/// Production Supabase repository enforcing RLS on private user tables and
/// returning only published educational content.
class SupabaseLessonTechniqueRepository implements LessonTechniqueRepository {
  SupabaseLessonTechniqueRepository({this.client});

  final SupabaseClient? client;

  SupabaseClient _requireClient() {
    final active = client;
    if (active == null || !SupabaseConfig.isConfigured) {
      throw const SupabaseNotConfiguredException();
    }
    return active;
  }

  String _requireUserId(SupabaseClient active) {
    final userId = active.auth.currentUser?.id;
    if (userId == null) {
      throw const AuthException('Sign in to perform this action.');
    }
    return userId;
  }

  @override
  Future<TechniqueDetail?> fetchTechniqueDetail(String techniqueId) async {
    final active = _requireClient();
    final row = await active
        .from(SupabaseTables.techniques)
        .select(
          'id, slug, category, difficulty, duration_minutes, '
          'original_name, cultural_origin, evidence_grade, is_sample',
        )
        .eq('id', techniqueId)
        .eq('is_published', true)
        .maybeSingle();

    if (row == null) return null;

    final results = await Future.wait<List<Map<String, dynamic>>>([
      active
          .from(SupabaseTables.techniqueTranslations)
          .select(
            'locale, title, summary, instructions, benefits, precautions, '
            'historical_background, traditional_purpose, modern_interpretation, '
            'contraindications, beginner_modifications, steps',
          )
          .eq('technique_id', techniqueId)
          .eq('is_published', true),
      active
          .from(SupabaseTables.evidenceSources)
          .select(
            'id, technique_id, title, authors, publication, publication_year, '
            'source_url, summary, evidence_grade, is_sample',
          )
          .eq('technique_id', techniqueId)
          .eq('is_published', true),
      active
          .from(SupabaseTables.audioTracks)
          .select('id, title, title_hi, duration_seconds, is_sample')
          .eq('technique_id', techniqueId)
          .eq('is_published', true),
      active
          .from(SupabaseTables.hypnosisVideos)
          .select('id, title, title_hi, duration_seconds, is_sample')
          .eq('is_published', true)
          .limit(2),
    ]);

    TechniqueTranslation? en;
    TechniqueTranslation? hi;
    for (final t in results[0]) {
      final parsed = TechniqueTranslation.fromMap(t);
      if (parsed.locale == 'en') en = parsed;
      if (parsed.locale == 'hi') hi = parsed;
    }

    return TechniqueDetail(
      id: row['id'] as String,
      slug: (row['slug'] as String?) ?? '',
      category: (row['category'] as String?) ?? 'general',
      difficulty: (row['difficulty'] as String?) ?? 'beginner',
      originalName: row['original_name'] as String?,
      culturalOrigin: (row['cultural_origin'] as String?) ?? '',
      durationMinutes: row['duration_minutes'] as int?,
      evidenceGrade: EvidenceGrade.tryParse(row['evidence_grade'] as String?),
      english: en,
      hindi: hi,
      references: results[1]
          .map(CourseEvidenceSource.fromMap)
          .toList(growable: false),
      relatedAudio: results[2]
          .map(
            (a) => RelatedMediaItem(
              id: a['id'] as String,
              title: (a['title'] as String?) ?? '',
              titleHi: (a['title_hi'] as String?) ?? '',
              durationSeconds: a['duration_seconds'] as int?,
              isSample: (a['is_sample'] as bool?) ?? false,
            ),
          )
          .toList(growable: false),
      relatedVideos: results[3]
          .map(
            (v) => RelatedMediaItem(
              id: v['id'] as String,
              title: (v['title'] as String?) ?? '',
              titleHi: (v['title_hi'] as String?) ?? '',
              durationSeconds: v['duration_seconds'] as int?,
              isSample: (v['is_sample'] as bool?) ?? false,
            ),
          )
          .toList(growable: false),
      isSample: (row['is_sample'] as bool?) ?? false,
      isAuthenticated: active.auth.currentUser != null,
    );
  }

  @override
  Future<SavedItemState> fetchSavedState({
    required String itemType,
    required String itemId,
    String? therapyDayId,
  }) async {
    final active = client;
    if (active == null || !SupabaseConfig.isConfigured) {
      return const SavedItemState();
    }
    final user = active.auth.currentUser;
    if (user == null) {
      return const SavedItemState();
    }

    final savedRows = await active
        .from('user_saved_items')
        .select('save_kind')
        .eq('user_id', user.id)
        .eq('item_type', itemType)
        .eq('item_id', itemId);

    var isFav = false;
    var isBookmarked = false;
    for (final row in savedRows) {
      if (row['save_kind'] == UserSavedKind.favourite.dbValue) isFav = true;
      if (row['save_kind'] == UserSavedKind.bookmark.dbValue) {
        isBookmarked = true;
      }
    }

    var resumeSeconds = 0;
    if (itemType == 'lesson' && therapyDayId != null) {
      final progRow = await active
          .from(SupabaseTables.therapyProgress)
          .select('last_position_seconds')
          .eq('user_id', user.id)
          .eq('therapy_day_id', therapyDayId)
          .eq('lesson_id', itemId)
          .maybeSingle();
      resumeSeconds = (progRow?['last_position_seconds'] as int?) ?? 0;
    }

    return SavedItemState(
      isFavourite: isFav,
      isBookmarked: isBookmarked,
      resumePositionSeconds: resumeSeconds,
    );
  }

  @override
  Future<void> setSavedItem({
    required String itemType,
    required String itemId,
    required UserSavedKind kind,
    required bool saved,
  }) async {
    final active = _requireClient();
    final userId = _requireUserId(active);

    if (saved) {
      await active.from('user_saved_items').upsert({
        'user_id': userId,
        'item_type': itemType,
        'item_id': itemId,
        'save_kind': kind.dbValue,
      }, onConflict: 'user_id,item_type,item_id,save_kind');
    } else {
      await active
          .from('user_saved_items')
          .delete()
          .eq('user_id', userId)
          .eq('item_type', itemType)
          .eq('item_id', itemId)
          .eq('save_kind', kind.dbValue);
    }
  }

  @override
  Future<void> saveResumePosition({
    required String therapyDayId,
    required String lessonId,
    required int positionSeconds,
  }) async {
    final active = _requireClient();
    final userId = _requireUserId(active);
    final safeSeconds = positionSeconds < 0 ? 0 : positionSeconds;

    final existing = await active
        .from(SupabaseTables.therapyProgress)
        .select('id, status')
        .eq('user_id', userId)
        .eq('therapy_day_id', therapyDayId)
        .eq('lesson_id', lessonId)
        .maybeSingle();

    if (existing != null && existing['id'] != null) {
      final currentStatus = existing['status'] as String?;
      await active
          .from(SupabaseTables.therapyProgress)
          .update({
            if (currentStatus != 'completed') 'status': 'in_progress',
            'last_position_seconds': safeSeconds,
          })
          .eq('id', existing['id'] as String);
    } else {
      await active.from(SupabaseTables.therapyProgress).insert({
        'user_id': userId,
        'therapy_day_id': therapyDayId,
        'lesson_id': lessonId,
        'status': 'in_progress',
        'last_position_seconds': safeSeconds,
      });
    }
  }

  @override
  Future<void> reportInaccurateContent({
    required String entityType,
    required String entityId,
    required String message,
  }) async {
    final active = _requireClient();
    final userId = _requireUserId(active);

    await active.from(SupabaseTables.userFeedback).insert({
      'user_id': userId,
      'category': 'content_accuracy',
      'message': '[$entityType:$entityId] ${message.trim()}',
    });
  }
}

final lessonTechniqueRepositoryProvider = Provider<LessonTechniqueRepository>((
  ref,
) {
  final client = ref.watch(supabaseClientProvider);
  return SupabaseLessonTechniqueRepository(client: client);
});
