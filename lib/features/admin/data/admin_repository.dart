import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/config/supabase_config.dart';
import '../../../core/supabase/supabase_tables.dart';
import 'admin_models.dart';

final adminRepositoryProvider = Provider<AdminRepository>((ref) {
  final client = SupabaseConfig.isConfigured ? Supabase.instance.client : null;
  return AdminRepository(client: client);
});

class AdminRepository {
  AdminRepository({this.client});

  final SupabaseClient? client;

  String? get _currentUserId => client?.auth.currentUser?.id;

  bool get isAuthenticated => _currentUserId != null;

  /// Resolves the signed-in user's server-verified staff role.
  /// Never trusts client-editable metadata or local storage.
  Future<AdminRole?> fetchCurrentStaffRole() async {
    final c = client;
    final uid = _currentUserId;
    if (c == null || uid == null) return null;

    final row = await c
        .from(SupabaseTables.adminRoleMembers)
        .select('role, is_active')
        .eq('user_id', uid)
        .eq('is_active', true)
        .maybeSingle();

    if (row != null) {
      return AdminRole.fromDb(row['role'] as String?);
    }

    // Backwards-compatible fallback for server-assigned app_metadata.role = 'admin'
    final appMetaRole = c.auth.currentUser?.appMetadata['role'] as String?;
    if (appMetaRole == 'admin') {
      return AdminRole.administrator;
    }

    return null;
  }

  Future<AdminAnalytics> fetchAnalytics() async {
    final c = client;
    if (c == null) {
      throw StateError('Supabase is not configured.');
    }
    final result = await c.rpc('get_admin_analytics');
    return AdminAnalytics.fromJson(Map<String, dynamic>.from(result as Map));
  }

  Future<List<AdminRoleMember>> fetchRoleMembers() async {
    final c = client;
    if (c == null) return const [];
    final rows = await c
        .from(SupabaseTables.adminRoleMembers)
        .select('id, user_id, role, is_active, notes, created_at')
        .order('created_at', ascending: false);
    return rows
        .map((r) => AdminRoleMember.fromJson(Map<String, dynamic>.from(r)))
        .toList();
  }

  Future<void> upsertRoleMember({
    required String userId,
    required AdminRole role,
    bool isActive = true,
    String notes = '',
  }) async {
    final c = client;
    if (c == null) return;
    await c.from(SupabaseTables.adminRoleMembers).upsert({
      'user_id': userId.trim(),
      'role': role.dbValue,
      'is_active': isActive,
      'assigned_by': _currentUserId,
      'notes': notes.trim(),
    }, onConflict: 'user_id');
  }

  Future<List<AdminContentItem>> fetchContentSection(
    AdminSection section,
  ) async {
    final c = client;
    if (c == null) return const [];

    switch (section) {
      case AdminSection.traditions:
        final rows = await c
            .from(SupabaseTables.traditions)
            .select('id, slug, name, name_hi, is_published, updated_at')
            .order('sort_order', ascending: true);
        return rows.map((r) {
          return AdminContentItem(
            id: r['id'] as String,
            entityType: 'tradition',
            title: r['name'] as String? ?? r['slug'] as String? ?? 'Tradition',
            subtitle: r['name_hi'] as String? ?? '',
            isPublished: r['is_published'] as bool? ?? false,
            updatedAt: DateTime.tryParse(r['updated_at'] as String? ?? ''),
          );
        }).toList();

      case AdminSection.techniques:
        final rows = await c
            .from(SupabaseTables.techniques)
            .select(
              'id, slug, original_name, evidence_grade, is_published, updated_at',
            )
            .order('created_at', ascending: false)
            .limit(100);
        return rows.map((r) {
          return AdminContentItem(
            id: r['id'] as String,
            entityType: 'technique',
            title:
                r['original_name'] as String? ??
                r['slug'] as String? ??
                'Technique',
            subtitle: 'Evidence Grade ${r['evidence_grade'] ?? 'C'}',
            isPublished: r['is_published'] as bool? ?? false,
            updatedAt: DateTime.tryParse(r['updated_at'] as String? ?? ''),
          );
        }).toList();

      case AdminSection.course:
        final rows = await c
            .from(SupabaseTables.therapyDays)
            .select('id, day_number, title, title_hi, is_published, updated_at')
            .order('day_number', ascending: true)
            .limit(90);
        return rows.map((r) {
          return AdminContentItem(
            id: r['id'] as String,
            entityType: 'therapy_day',
            title: 'Day ${r['day_number']}: ${r['title'] ?? ''}',
            subtitle: r['title_hi'] as String? ?? '',
            isPublished: r['is_published'] as bool? ?? false,
            updatedAt: DateTime.tryParse(r['updated_at'] as String? ?? ''),
          );
        }).toList();

      case AdminSection.lessons:
        final rows = await c
            .from(SupabaseTables.lessons)
            .select(
              'id, title, title_hi, duration_minutes, is_published, updated_at',
            )
            .order('created_at', ascending: false)
            .limit(100);
        return rows.map((r) {
          return AdminContentItem(
            id: r['id'] as String,
            entityType: 'lesson',
            title: r['title'] as String? ?? 'Lesson',
            subtitle:
                '${r['duration_minutes'] ?? 0} min · ${r['title_hi'] ?? ''}',
            isPublished: r['is_published'] as bool? ?? false,
            updatedAt: DateTime.tryParse(r['updated_at'] as String? ?? ''),
          );
        }).toList();

      case AdminSection.videos:
        final rows = await c
            .from(SupabaseTables.hypnosisVideos)
            .select(
              'id, title, duration_seconds, storage_path, is_published, updated_at',
            )
            .order('created_at', ascending: false)
            .limit(100);
        return rows.map((r) {
          final secs = (r['duration_seconds'] as num?)?.toInt() ?? 0;
          return AdminContentItem(
            id: r['id'] as String,
            entityType: 'hypnosis_video',
            title: r['title'] as String? ?? 'Guided Video',
            subtitle:
                '${(secs / 60).round()} min · ${r['storage_path'] ?? 'No file path'}',
            isPublished: r['is_published'] as bool? ?? false,
            updatedAt: DateTime.tryParse(r['updated_at'] as String? ?? ''),
          );
        }).toList();

      case AdminSection.audio:
        final rows = await c
            .from(SupabaseTables.audioTracks)
            .select(
              'id, title, category, duration_seconds, is_published, updated_at',
            )
            .order('created_at', ascending: false)
            .limit(100);
        return rows.map((r) {
          final secs = (r['duration_seconds'] as num?)?.toInt() ?? 0;
          return AdminContentItem(
            id: r['id'] as String,
            entityType: 'audio_track',
            title: r['title'] as String? ?? 'Audio Track',
            subtitle:
                '${r['category'] ?? 'ambience'} · ${(secs / 60).round()} min',
            isPublished: r['is_published'] as bool? ?? false,
            updatedAt: DateTime.tryParse(r['updated_at'] as String? ?? ''),
          );
        }).toList();

      case AdminSection.nutrition:
        final rows = await c
            .from(SupabaseTables.mealOptions)
            .select('id, title, meal_slot, diet_type, is_published, updated_at')
            .order('created_at', ascending: false)
            .limit(100);
        return rows.map((r) {
          return AdminContentItem(
            id: r['id'] as String,
            entityType: 'meal_option',
            title: r['title'] as String? ?? 'Meal Option',
            subtitle: '${r['meal_slot'] ?? ''} · ${r['diet_type'] ?? ''}',
            isPublished: r['is_published'] as bool? ?? false,
            updatedAt: DateTime.tryParse(r['updated_at'] as String? ?? ''),
          );
        }).toList();

      case AdminSection.translations:
        final rows = await c
            .from(SupabaseTables.techniqueTranslations)
            .select('id, locale, title, summary, updated_at')
            .order('updated_at', ascending: false)
            .limit(100);
        return rows.map((r) {
          return AdminContentItem(
            id: r['id'] as String,
            entityType: 'technique_translation',
            title: r['title'] as String? ?? 'Translation',
            subtitle: '[${r['locale'] ?? 'en'}] ${r['summary'] ?? ''}',
            isPublished: true,
            locale: r['locale'] as String?,
            updatedAt: DateTime.tryParse(r['updated_at'] as String? ?? ''),
          );
        }).toList();

      case AdminSection.evidence:
        final rows = await c
            .from(SupabaseTables.evidenceSources)
            .select(
              'id, title, authors, publication_year, evidence_grade, updated_at',
            )
            .order('publication_year', ascending: false)
            .limit(100);
        return rows.map((r) {
          return AdminContentItem(
            id: r['id'] as String,
            entityType: 'evidence_source',
            title: r['title'] as String? ?? 'Reference',
            subtitle:
                'Grade ${r['evidence_grade'] ?? 'C'} · ${r['authors'] ?? ''} (${r['publication_year'] ?? ''})',
            isPublished: true,
            updatedAt: DateTime.tryParse(r['updated_at'] as String? ?? ''),
          );
        }).toList();

      default:
        return const [];
    }
  }

  /// Calls the server-enforced `admin_set_content_published` RPC (Owner/Admin only).
  Future<bool> setContentPublished({
    required String entityType,
    required String entityId,
    required bool isPublished,
  }) async {
    final c = client;
    if (c == null) return false;
    final res = await c.rpc(
      'admin_set_content_published',
      params: {
        'p_entity_type': entityType,
        'p_entity_id': entityId,
        'p_is_published': isPublished,
      },
    );
    return res == true;
  }

  Future<List<AdminReviewItem>> fetchContentReviews() async {
    final c = client;
    if (c == null) return const [];
    final rows = await c
        .from(SupabaseTables.contentReviews)
        .select(
          'id, entity_type, entity_id, review_domain, status, review_notes, reviewed_at, updated_at',
        )
        .order('updated_at', ascending: false)
        .limit(100);
    return rows
        .map((r) => AdminReviewItem.fromJson(Map<String, dynamic>.from(r)))
        .toList();
  }

  Future<void> updateReviewStatus({
    required String reviewId,
    required String status,
    required String notes,
  }) async {
    final c = client;
    if (c == null) return;
    await c
        .from(SupabaseTables.contentReviews)
        .update({
          'status': status,
          'review_notes': notes.trim(),
          'reviewer_id': _currentUserId,
          'reviewed_at': DateTime.now().toUtc().toIso8601String(),
        })
        .eq('id', reviewId);
  }

  Future<List<AdminFeedbackItem>> fetchFeedback() async {
    final c = client;
    if (c == null) return const [];
    final rows = await c
        .from(SupabaseTables.userFeedback)
        .select('id, user_id, category, message, status, rating, created_at')
        .order('created_at', ascending: false)
        .limit(100);
    return rows
        .map((r) => AdminFeedbackItem.fromJson(Map<String, dynamic>.from(r)))
        .toList();
  }

  Future<void> updateFeedbackStatus({
    required String feedbackId,
    required String status,
  }) async {
    final c = client;
    if (c == null) return;
    await c
        .from(SupabaseTables.userFeedback)
        .update({'status': status})
        .eq('id', feedbackId);
  }

  Future<List<AdminSubscriptionSummary>> fetchSubscriptions() async {
    final c = client;
    if (c == null) return const [];
    final rows = await c
        .from(SupabaseTables.subscriptions)
        .select('id, user_id, plan_code, status, provider, current_period_end')
        .order('updated_at', ascending: false)
        .limit(100);
    return rows
        .map(
          (r) =>
              AdminSubscriptionSummary.fromJson(Map<String, dynamic>.from(r)),
        )
        .toList();
  }
}
