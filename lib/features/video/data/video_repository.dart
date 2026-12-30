import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/config/supabase_config.dart';
import '../../../core/supabase/supabase_tables.dart';
import '../../auth/data/auth_repository.dart';
import '../../auth/presentation/auth_controller.dart';
import 'video_models.dart';

/// Exception thrown when a user requests a premium video without entitlement.
class VideoEntitlementRequiredException implements Exception {
  const VideoEntitlementRequiredException();
}

/// Exception thrown when a video metadata record has no playable media URL yet.
class VideoMediaUnavailableException implements Exception {
  const VideoMediaUnavailableException();
}

/// Contract for NIDRAQUELL's guided relaxation & hypnosis-style video backend.
abstract class VideoRepository {
  Future<VideoLibrarySnapshot> fetchLibrary();

  Future<String> resolveSecureVideoUrl({
    required GuidedVideoRecord video,
    required bool isHindi,
  });

  /// Fetches a short-lived signed URL for the Day 1 guided video
  /// (`Day 001/205921.mp4`) from the private `somniva-videos` bucket using
  /// the authenticated user session.
  Future<String> getSignedDay1VideoUrl({int expiresInSeconds = 3600});

  Future<void> saveProgress({
    required GuidedVideoRecord video,
    required int positionSeconds,
    required int durationSeconds,
    required bool isHindi,
    required bool completed,
  });
}

/// Production [VideoRepository] backed by Supabase with RLS enforcement,
/// short-lived signed Storage URLs, and course completion sync to
/// `public.therapy_progress`. Never uses `service_role` keys or fake URLs.
class SupabaseVideoRepository implements VideoRepository {
  SupabaseVideoRepository({this.client});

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
      throw const AuthException('Sign in to save video playback progress.');
    }
    return userId;
  }

  @override
  Future<VideoLibrarySnapshot> fetchLibrary() async {
    final active = client;
    if (active == null || !SupabaseConfig.isConfigured) {
      return const VideoLibrarySnapshot(isConfigured: false);
    }

    final user = active.auth.currentUser;
    final videoRows = await active
        .from(SupabaseTables.hypnosisVideos)
        .select(
          'id, therapy_day_id, day_number, slug, title, title_hi, '
          'description, description_hi, session_style, video_url, video_url_hi, '
          'thumbnail_url, storage_bucket, storage_path, storage_path_hi, '
          'duration_seconds, locale, transcript_en, transcript_hi, '
          'caption_vtt_en, caption_vtt_hi, license_name, license_url, '
          'attribution_text, content_status, is_premium, is_sample',
        )
        .eq('is_published', true)
        .order('day_number', ascending: true, nullsFirst: false)
        .order('title', ascending: true);

    final videos = videoRows
        .map(GuidedVideoRecord.fromMap)
        .toList(growable: false);

    final progressByVideoId = <String, VideoProgressRecord>{};
    var hasActiveSub = false;

    if (user != null) {
      final results = await Future.wait<List<Map<String, dynamic>>>([
        active
            .from(SupabaseTables.videoProgress)
            .select(
              'video_id, therapy_day_id, preferred_locale, '
              'last_position_seconds, duration_seconds, completed',
            )
            .eq('user_id', user.id),
        active
            .from(SupabaseTables.subscriptions)
            .select('status')
            .eq('user_id', user.id)
            .inFilter('status', ['active', 'trialing'])
            .limit(1),
      ]);

      for (final row in results[0]) {
        final progress = VideoProgressRecord.fromMap(row);
        if (progress.videoId.isNotEmpty) {
          progressByVideoId[progress.videoId] = progress;
        }
      }
      hasActiveSub = results[1].isNotEmpty;
    }

    return VideoLibrarySnapshot(
      isConfigured: true,
      isAuthenticated: user != null,
      hasActiveSubscription: hasActiveSub,
      videos: videos,
      progressByVideoId: progressByVideoId,
    );
  }

  @override
  Future<String> resolveSecureVideoUrl({
    required GuidedVideoRecord video,
    required bool isHindi,
  }) async {
    final active = _requireClient();

    if (video.isPremium) {
      final userId = active.auth.currentUser?.id;
      if (userId == null) {
        throw const VideoEntitlementRequiredException();
      }
      final subRows = await active
          .from(SupabaseTables.subscriptions)
          .select('status')
          .eq('user_id', userId)
          .inFilter('status', ['active', 'trialing'])
          .limit(1);
      if (subRows.isEmpty) {
        throw const VideoEntitlementRequiredException();
      }
    }

    final preferredUrl =
        isHindi && video.videoUrlHi.trim().startsWith('https://')
        ? video.videoUrlHi.trim()
        : video.videoUrl.trim();

    final bucket = video.storageBucket?.trim();
    final preferredPath =
        isHindi && (video.storagePathHi?.trim().isNotEmpty ?? false)
        ? video.storagePathHi!.trim()
        : video.storagePath?.trim();

    if (active.auth.currentUser != null &&
        bucket != null &&
        bucket.isNotEmpty &&
        preferredPath != null &&
        preferredPath.isNotEmpty) {
      try {
        return await active.storage
            .from(bucket)
            .createSignedUrl(preferredPath, 3600);
      } catch (_) {
        if (preferredUrl.startsWith('https://')) {
          return preferredUrl;
        }
        rethrow;
      }
    }

    if (preferredUrl.startsWith('https://')) {
      return preferredUrl;
    }

    throw const VideoMediaUnavailableException();
  }

  @override
  Future<String> getSignedDay1VideoUrl({int expiresInSeconds = 3600}) async {
    final active = _requireClient();
    _requireUserId(active);

    const bucket = 'somniva-videos';
    const objectPath = 'Day 001/205921.mp4';

    return active.storage
        .from(bucket)
        .createSignedUrl(objectPath, expiresInSeconds);
  }

  @override
  Future<void> saveProgress({
    required GuidedVideoRecord video,
    required int positionSeconds,
    required int durationSeconds,
    required bool isHindi,
    required bool completed,
  }) async {
    final active = _requireClient();
    final userId = _requireUserId(active);
    final nowIso = DateTime.now().toUtc().toIso8601String();
    final safePosition = positionSeconds < 0 ? 0 : positionSeconds;
    final safeDuration = durationSeconds < 0 ? 0 : durationSeconds;

    await active.from(SupabaseTables.videoProgress).upsert({
      'user_id': userId,
      'video_id': video.id,
      'therapy_day_id': video.therapyDayId,
      'preferred_locale': isHindi ? 'hi' : 'en',
      'last_position_seconds': safePosition,
      'duration_seconds': safeDuration > 0
          ? safeDuration
          : video.durationSeconds,
      'completed': completed,
      'completed_at': completed ? nowIso : null,
      'last_watched_at': nowIso,
    }, onConflict: 'user_id,video_id');

    // Course completion synchronization when video maps to a therapy day.
    final therapyDayId = video.therapyDayId;
    if (completed && therapyDayId != null && therapyDayId.isNotEmpty) {
      await active.from(SupabaseTables.therapyProgress).upsert({
        'user_id': userId,
        'therapy_day_id': therapyDayId,
        'status': 'completed',
        'progress_percent': 100,
        'completed_at': nowIso,
      }, onConflict: 'user_id,therapy_day_id');
    }
  }
}

final videoRepositoryProvider = Provider<VideoRepository>((ref) {
  final client = ref.watch(supabaseClientProvider);
  return SupabaseVideoRepository(client: client);
});
