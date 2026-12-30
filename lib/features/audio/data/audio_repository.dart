import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/config/supabase_config.dart';
import '../../../core/supabase/supabase_tables.dart';
import '../../auth/data/auth_repository.dart';
import '../../auth/presentation/auth_controller.dart';
import 'audio_models.dart';

/// Contract for NIDRAQUELL's sleep sound library, playlists, favourites,
/// recently played, and secure signed-URL media delivery.
abstract class AudioRepository {
  Future<AudioLibrarySnapshot> fetchLibrary();

  Future<String> resolveSecurePlaybackUrl(AudioTrackRecord track);

  Future<void> setFavourite({required String trackId, required bool favourite});

  Future<void> recordRecentlyPlayed({
    required String trackId,
    int positionSeconds = 0,
  });

  Future<AudioPlaylistRecord> createPlaylist({
    required String name,
    String description = '',
  });

  Future<void> addTrackToPlaylist({
    required String playlistId,
    required String trackId,
  });
}

/// Production [AudioRepository] reading published metadata and RLS-protected
/// user audio state from Supabase. Never uses `service_role` keys or fake URLs.
class SupabaseAudioRepository implements AudioRepository {
  SupabaseAudioRepository({this.client});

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
      throw const AuthException('Sign in to manage favourites and playlists.');
    }
    return userId;
  }

  @override
  Future<AudioLibrarySnapshot> fetchLibrary() async {
    final active = client;
    if (active == null || !SupabaseConfig.isConfigured) {
      return const AudioLibrarySnapshot(isConfigured: false);
    }

    final user = active.auth.currentUser;
    final trackRows = await active
        .from(SupabaseTables.audioTracks)
        .select(
          'id, slug, title, title_hi, category, description, description_hi, '
          'audio_url, storage_bucket, storage_path, duration_seconds, '
          'license_name, license_url, attribution_text, is_premium, '
          'is_full_length, is_offline_allowed, is_sample',
        )
        .eq('is_published', true)
        .order('title', ascending: true);

    final tracks = trackRows
        .map(AudioTrackRecord.fromMap)
        .toList(growable: false);

    final favouriteIds = <String>{};
    final recentIds = <String>[];
    final playlists = <AudioPlaylistRecord>[];
    var hasActiveSub = false;

    if (user != null) {
      final results = await Future.wait<List<Map<String, dynamic>>>([
        active
            .from(SupabaseTables.userSavedItems)
            .select('item_id')
            .eq('user_id', user.id)
            .eq('item_type', 'audio')
            .eq('save_kind', 'favourite'),
        active
            .from(SupabaseTables.audioRecentlyPlayed)
            .select('audio_track_id, played_at')
            .eq('user_id', user.id)
            .order('played_at', ascending: false)
            .limit(10),
        active
            .from(SupabaseTables.audioPlaylists)
            .select('id, name, description')
            .eq('user_id', user.id)
            .order('created_at', ascending: false),
        active
            .from(SupabaseTables.audioPlaylistItems)
            .select('playlist_id, audio_track_id, sort_order')
            .eq('user_id', user.id)
            .order('sort_order', ascending: true),
        active
            .from(SupabaseTables.subscriptions)
            .select('status')
            .eq('user_id', user.id)
            .inFilter('status', ['active', 'trialing'])
            .limit(1),
      ]);

      for (final r in results[0]) {
        final id = r['item_id'] as String?;
        if (id != null) favouriteIds.add(id);
      }
      for (final r in results[1]) {
        final id = r['audio_track_id'] as String?;
        if (id != null) recentIds.add(id);
      }
      final itemsByPlaylist = <String, List<String>>{};
      for (final item in results[3]) {
        final pid = item['playlist_id'] as String?;
        final tid = item['audio_track_id'] as String?;
        if (pid != null && tid != null) {
          itemsByPlaylist.putIfAbsent(pid, () => []).add(tid);
        }
      }
      for (final p in results[2]) {
        final pid = p['id'] as String;
        playlists.add(
          AudioPlaylistRecord(
            id: pid,
            name: (p['name'] as String?) ?? '',
            description: (p['description'] as String?) ?? '',
            trackIds: itemsByPlaylist[pid] ?? const [],
          ),
        );
      }
      hasActiveSub = results[4].isNotEmpty;
    }

    return AudioLibrarySnapshot(
      isConfigured: true,
      isAuthenticated: user != null,
      hasActiveSubscription: hasActiveSub,
      tracks: tracks,
      favouriteTrackIds: favouriteIds,
      recentlyPlayedTrackIds: recentIds,
      playlists: playlists,
    );
  }

  @override
  Future<String> resolveSecurePlaybackUrl(AudioTrackRecord track) async {
    final active = _requireClient();
    if (track.storageBucket != null &&
        track.storageBucket!.isNotEmpty &&
        track.storagePath != null &&
        track.storagePath!.isNotEmpty) {
      // Short-lived signed URL for private/secure Supabase Storage buckets.
      return active.storage
          .from(track.storageBucket!)
          .createSignedUrl(track.storagePath!, 3600);
    }

    final uri = Uri.tryParse(track.audioUrl);
    if (uri != null && uri.scheme == 'https' && uri.host.isNotEmpty) {
      return track.audioUrl;
    }

    throw StateError(
      'No licensed HTTPS or Storage audio asset is attached to this track yet.',
    );
  }

  @override
  Future<void> setFavourite({
    required String trackId,
    required bool favourite,
  }) async {
    final active = _requireClient();
    final userId = _requireUserId(active);
    if (favourite) {
      await active.from(SupabaseTables.userSavedItems).upsert({
        'user_id': userId,
        'item_type': 'audio',
        'item_id': trackId,
        'save_kind': 'favourite',
      }, onConflict: 'user_id,item_type,item_id,save_kind');
    } else {
      await active
          .from(SupabaseTables.userSavedItems)
          .delete()
          .eq('user_id', userId)
          .eq('item_type', 'audio')
          .eq('item_id', trackId)
          .eq('save_kind', 'favourite');
    }
  }

  @override
  Future<void> recordRecentlyPlayed({
    required String trackId,
    int positionSeconds = 0,
  }) async {
    final active = client;
    final user = active?.auth.currentUser;
    if (active == null || user == null) return;

    await active.from(SupabaseTables.audioRecentlyPlayed).upsert({
      'user_id': user.id,
      'audio_track_id': trackId,
      'last_position_seconds': positionSeconds < 0 ? 0 : positionSeconds,
      'played_at': DateTime.now().toUtc().toIso8601String(),
    }, onConflict: 'user_id,audio_track_id');
  }

  @override
  Future<AudioPlaylistRecord> createPlaylist({
    required String name,
    String description = '',
  }) async {
    final active = _requireClient();
    final userId = _requireUserId(active);
    final row = await active
        .from(SupabaseTables.audioPlaylists)
        .insert({
          'user_id': userId,
          'name': name.trim(),
          'description': description.trim(),
        })
        .select('id, name, description')
        .single();
    return AudioPlaylistRecord(
      id: row['id'] as String,
      name: (row['name'] as String?) ?? '',
      description: (row['description'] as String?) ?? '',
    );
  }

  @override
  Future<void> addTrackToPlaylist({
    required String playlistId,
    required String trackId,
  }) async {
    final active = _requireClient();
    final userId = _requireUserId(active);
    await active.from(SupabaseTables.audioPlaylistItems).upsert({
      'playlist_id': playlistId,
      'user_id': userId,
      'audio_track_id': trackId,
    }, onConflict: 'playlist_id,audio_track_id');
  }
}

final audioRepositoryProvider = Provider<AudioRepository>((ref) {
  final client = ref.watch(supabaseClientProvider);
  return SupabaseAudioRepository(client: client);
});
