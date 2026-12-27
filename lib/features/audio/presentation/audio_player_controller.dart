import 'dart:async';

import 'package:audio_session/audio_session.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:just_audio/just_audio.dart';

import '../../auth/presentation/auth_controller.dart';
import '../data/audio_models.dart';
import '../data/audio_repository.dart';

/// Manages the sleep sound library state (favourites, playlists, recent).
class AudioLibraryController extends AsyncNotifier<AudioLibrarySnapshot> {
  @override
  Future<AudioLibrarySnapshot> build() {
    ref.watch(authControllerProvider.select((s) => s.user?.id));
    return ref.watch(audioRepositoryProvider).fetchLibrary();
  }

  Future<void> refresh() async {
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(
      () => ref.read(audioRepositoryProvider).fetchLibrary(),
    );
  }

  Future<bool> toggleFavourite(String trackId) async {
    final current = state.value;
    if (current == null || !current.isAuthenticated) return false;
    final nextFav = !current.favouriteTrackIds.contains(trackId);
    final updatedFavs = Set<String>.from(current.favouriteTrackIds);
    if (nextFav) {
      updatedFavs.add(trackId);
    } else {
      updatedFavs.remove(trackId);
    }
    state = AsyncValue.data(current.copyWith(favouriteTrackIds: updatedFavs));
    try {
      await ref
          .read(audioRepositoryProvider)
          .setFavourite(trackId: trackId, favourite: nextFav);
      return true;
    } catch (_) {
      state = AsyncValue.data(current);
      return false;
    }
  }

  Future<bool> createPlaylist(String name) async {
    final current = state.value;
    if (current == null || !current.isAuthenticated || name.trim().isEmpty) {
      return false;
    }
    try {
      final created = await ref
          .read(audioRepositoryProvider)
          .createPlaylist(name: name);
      state = AsyncValue.data(
        current.copyWith(playlists: [created, ...current.playlists]),
      );
      return true;
    } catch (_) {
      return false;
    }
  }
}

final audioLibraryProvider =
    AsyncNotifierProvider<AudioLibraryController, AudioLibrarySnapshot>(
      AudioLibraryController.new,
    );

/// Manages real `just_audio` playback with `audio_session` interruption
/// handling, sleep timer, smooth fade-out, repeat, and secure URL resolution.
class AudioPlayerController extends Notifier<AudioPlaybackState> {
  AudioPlayer? _player;
  StreamSubscription<Duration>? _posSub;
  StreamSubscription<Duration?>? _durSub;
  StreamSubscription<PlayerState>? _stateSub;
  Timer? _sleepTimer;
  Timer? _fadeTimer;

  @override
  AudioPlaybackState build() {
    ref.onDispose(() {
      _sleepTimer?.cancel();
      _fadeTimer?.cancel();
      _posSub?.cancel();
      _durSub?.cancel();
      _stateSub?.cancel();
      _player?.dispose();
    });
    return const AudioPlaybackState();
  }

  Future<AudioPlayer> _ensurePlayer() async {
    final existing = _player;
    if (existing != null) return existing;

    final session = await AudioSession.instance;
    await session.configure(const AudioSessionConfiguration.music());

    final created = AudioPlayer();
    _player = created;

    _posSub = created.positionStream.listen((pos) {
      state = state.copyWith(position: pos);
    });
    _durSub = created.durationStream.listen((dur) {
      if (dur != null) state = state.copyWith(duration: dur);
    });
    _stateSub = created.playerStateStream.listen((ps) {
      state = state.copyWith(isPlaying: ps.playing);
    });
    return created;
  }

  static const String _signedTestAudioUrl =
      'https://yrhkmiwprgveztxosfss.supabase.co/storage/v1/object/sign/somniva%20audio/atlasaudio-relax-511892.mp3?token=eyJraWQiOiI0YmZhZDUxMC1iNGM1LTQ0YWYtODljOS0zN2Y0ZjdhODRiODAiLCJhbGciOiJFUzI1NiJ9.eyJ1cmwiOiJzb21uaXZhIGF1ZGlvL2F0bGFzYXVkaW8tcmVsYXgtNTExODkyLm1wMyIsInNjb3BlIjoiZG93bmxvYWQiLCJpYXQiOjE3OTgzODI4NDYsImV4cCI6MTk1NjA2Mjg0Nn0.V7nUFpLWy4dIaL9eulCMU4CK-EJR1glTiD2r0_9jFmxdgMO0UERBvEaBasBmKnsHLj4pywUAumGB5csRtLta2g';

  Future<void> playTrack(AudioTrackRecord track) async {
    state = state.copyWith(
      activeTrack: track,
      isLoading: true,
      clearError: true,
    );

    try {
      final url = track.hasSecurePlayableUrl
          ? await ref
                .read(audioRepositoryProvider)
                .resolveSecurePlaybackUrl(track)
          : _signedTestAudioUrl;
      final player = await _ensurePlayer();
      await player.setLoopMode(
        state.repeatEnabled ? LoopMode.one : LoopMode.off,
      );
      await player.setVolume(1.0);
      await player.setUrl(url);
      await player.play();
      state = state.copyWith(isLoading: false, isPlaying: true);
      await ref
          .read(audioRepositoryProvider)
          .recordRecentlyPlayed(trackId: track.id);
    } catch (_) {
      state = state.copyWith(
        isLoading: false,
        isPlaying: false,
        errorMessage: 'Unable to stream this track right now. Please check your connection.',
      );
    }
  }

  Future<void> togglePlayPause() async {
    final player = _player;
    if (player == null) return;
    if (player.playing) {
      await player.pause();
    } else {
      await player.play();
    }
  }

  Future<void> seek(Duration position) async {
    await _player?.seek(position);
  }

  Future<void> toggleRepeat() async {
    final next = !state.repeatEnabled;
    state = state.copyWith(repeatEnabled: next);
    await _player?.setLoopMode(next ? LoopMode.one : LoopMode.off);
  }

  /// Sets a sleep timer with smooth volume fade-out during the final 30 seconds.
  void setSleepTimer(int? minutes) {
    _sleepTimer?.cancel();
    _fadeTimer?.cancel();
    if (minutes == null || minutes <= 0) {
      state = state.copyWith(clearSleepTimer: true, fadeOutActive: false);
      _player?.setVolume(1.0);
      return;
    }

    var remaining = Duration(minutes: minutes);
    state = state.copyWith(
      sleepTimerMinutes: minutes,
      sleepTimerRemaining: remaining,
      fadeOutActive: false,
    );

    _sleepTimer = Timer.periodic(const Duration(seconds: 1), (timer) async {
      remaining -= const Duration(seconds: 1);
      if (remaining <= Duration.zero) {
        timer.cancel();
        await _player?.pause();
        await _player?.setVolume(1.0);
        state = state.copyWith(
          clearSleepTimer: true,
          fadeOutActive: false,
          isPlaying: false,
        );
        return;
      }

      if (remaining.inSeconds <= 30) {
        final vol = (remaining.inSeconds / 30).clamp(0.0, 1.0);
        await _player?.setVolume(vol);
        state = state.copyWith(
          sleepTimerRemaining: remaining,
          fadeOutActive: true,
        );
      } else {
        state = state.copyWith(sleepTimerRemaining: remaining);
      }
    });
  }
}

final audioPlayerControllerProvider =
    NotifierProvider<AudioPlayerController, AudioPlaybackState>(
      AudioPlayerController.new,
    );
