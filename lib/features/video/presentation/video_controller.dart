import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:video_player/video_player.dart';

import '../../course/presentation/course_controller.dart';
import '../../home/presentation/home_dashboard_controller.dart';
import '../data/video_models.dart';
import '../data/video_repository.dart';

/// Loads and manages the Phase 9 guided video library snapshot.
final videoLibraryControllerProvider =
    AsyncNotifierProvider<VideoLibraryController, VideoLibrarySnapshot>(
      VideoLibraryController.new,
    );

class VideoLibraryController extends AsyncNotifier<VideoLibrarySnapshot> {
  @override
  Future<VideoLibrarySnapshot> build() async {
    return ref.watch(videoRepositoryProvider).fetchLibrary();
  }

  Future<void> refresh() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(
      () => ref.read(videoRepositoryProvider).fetchLibrary(),
    );
  }

  /// Saves playback position and synchronizes course completion when >= 90%
  /// or explicitly marked complete.
  Future<bool> saveProgress({
    required GuidedVideoRecord video,
    required int positionSeconds,
    required int durationSeconds,
    required bool isHindi,
    bool forceComplete = false,
  }) async {
    final snapshot = state.value;
    if (snapshot == null || !snapshot.isAuthenticated) {
      return false;
    }

    final existing = snapshot.progressFor(video.id);
    final effectiveDuration = durationSeconds > 0
        ? durationSeconds
        : video.durationSeconds;
    final completed =
        forceComplete ||
        (existing?.completed ?? false) ||
        (effectiveDuration > 0 && positionSeconds >= (effectiveDuration * 0.9));

    await ref
        .read(videoRepositoryProvider)
        .saveProgress(
          video: video,
          positionSeconds: positionSeconds,
          durationSeconds: effectiveDuration,
          isHindi: isHindi,
          completed: completed,
        );

    final updatedMap = Map<String, VideoProgressRecord>.from(
      snapshot.progressByVideoId,
    );
    updatedMap[video.id] = VideoProgressRecord(
      videoId: video.id,
      therapyDayId: video.therapyDayId,
      preferredLocale: isHindi ? 'hi' : 'en',
      lastPositionSeconds: positionSeconds,
      durationSeconds: effectiveDuration,
      completed: completed,
    );

    state = AsyncData(
      VideoLibrarySnapshot(
        isConfigured: snapshot.isConfigured,
        isAuthenticated: snapshot.isAuthenticated,
        hasActiveSubscription: snapshot.hasActiveSubscription,
        videos: snapshot.videos,
        progressByVideoId: updatedMap,
      ),
    );

    if (completed && video.therapyDayId != null) {
      ref.invalidate(courseControllerProvider);
      ref.invalidate(homeDashboardProvider);
    }
    return true;
  }
}

/// Manages a single `video_player` controller lifecycle for secure streaming,
/// resume playback, caption tracking, interruptions, and graceful fallback
/// when a metadata-only sample row has no video file yet.
class VideoPlaybackState {
  const VideoPlaybackState({
    this.isInitializing = false,
    this.isReady = false,
    this.isPlaying = false,
    this.isMediaPending = false,
    this.isEntitlementLocked = false,
    this.errorMessage,
    this.position = Duration.zero,
    this.duration = Duration.zero,
    this.captionsEnabled = true,
    this.isHindi = false,
    this.isCompleted = false,
  });

  final bool isInitializing;
  final bool isReady;
  final bool isPlaying;
  final bool isMediaPending;
  final bool isEntitlementLocked;
  final String? errorMessage;
  final Duration position;
  final Duration duration;
  final bool captionsEnabled;
  final bool isHindi;
  final bool isCompleted;

  VideoPlaybackState copyWith({
    bool? isInitializing,
    bool? isReady,
    bool? isPlaying,
    bool? isMediaPending,
    bool? isEntitlementLocked,
    String? errorMessage,
    bool clearError = false,
    Duration? position,
    Duration? duration,
    bool? captionsEnabled,
    bool? isHindi,
    bool? isCompleted,
  }) {
    return VideoPlaybackState(
      isInitializing: isInitializing ?? this.isInitializing,
      isReady: isReady ?? this.isReady,
      isPlaying: isPlaying ?? this.isPlaying,
      isMediaPending: isMediaPending ?? this.isMediaPending,
      isEntitlementLocked: isEntitlementLocked ?? this.isEntitlementLocked,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      position: position ?? this.position,
      duration: duration ?? this.duration,
      captionsEnabled: captionsEnabled ?? this.captionsEnabled,
      isHindi: isHindi ?? this.isHindi,
      isCompleted: isCompleted ?? this.isCompleted,
    );
  }
}

/// Creates and manages a [VideoPlayerController] safely, pausing on app
/// lifecycle interruptions and persisting progress periodically.
class GuidedVideoSessionManager {
  GuidedVideoSessionManager({
    required this.ref,
    required this.video,
    required this.onStateChanged,
    bool initialIsHindi = false,
    this.initialResumeSeconds = 0,
    bool initialCompleted = false,
  }) : _state = VideoPlaybackState(
         isHindi: initialIsHindi,
         position: Duration(seconds: initialResumeSeconds),
         duration: Duration(seconds: video.durationSeconds),
         isCompleted: initialCompleted,
       );

  final WidgetRef ref;
  final GuidedVideoRecord video;
  final void Function(VideoPlaybackState) onStateChanged;
  final int initialResumeSeconds;

  VideoPlaybackState _state;
  VideoPlaybackState get state => _state;

  VideoPlayerController? _controller;
  VideoPlayerController? get controller => _controller;

  int _lastSavedSecond = -1;
  bool _disposed = false;

  void _emit(VideoPlaybackState next) {
    if (_disposed) return;
    _state = next;
    onStateChanged(next);
  }

  Future<void> initialize({required bool isHindi}) async {
    _emit(
      _state.copyWith(
        isInitializing: true,
        isReady: false,
        isMediaPending: false,
        isEntitlementLocked: false,
        clearError: true,
        isHindi: isHindi,
      ),
    );

    final old = _controller;
    _controller = null;
    if (old != null) {
      old.removeListener(_onControllerTick);
      await old.dispose();
    }

    try {
      final url = await ref
          .read(videoRepositoryProvider)
          .resolveSecureVideoUrl(video: video, isHindi: isHindi);

      if (_disposed) return;

      final ctrl = VideoPlayerController.networkUrl(Uri.parse(url));
      _controller = ctrl;
      await ctrl.initialize();
      if (_disposed) {
        await ctrl.dispose();
        return;
      }

      ctrl.addListener(_onControllerTick);

      final duration = ctrl.value.duration > Duration.zero
          ? ctrl.value.duration
          : Duration(seconds: video.durationSeconds);

      if (initialResumeSeconds > 0 &&
          initialResumeSeconds < duration.inSeconds) {
        await ctrl.seekTo(Duration(seconds: initialResumeSeconds));
      }

      _emit(
        _state.copyWith(
          isInitializing: false,
          isReady: true,
          isPlaying: ctrl.value.isPlaying,
          position: ctrl.value.position,
          duration: duration,
        ),
      );
    } on VideoEntitlementRequiredException {
      _emit(_state.copyWith(isInitializing: false, isEntitlementLocked: true));
    } on VideoMediaUnavailableException {
      _emit(
        _state.copyWith(
          isInitializing: false,
          isMediaPending: true,
          duration: Duration(seconds: video.durationSeconds),
        ),
      );
    } catch (e) {
      _emit(
        _state.copyWith(
          isInitializing: false,
          errorMessage: 'Unable to load video stream right now.',
        ),
      );
    }
  }

  void _onControllerTick() {
    final ctrl = _controller;
    if (ctrl == null || _disposed) return;
    final val = ctrl.value;
    final posSec = val.position.inSeconds;
    final durSec = val.duration.inSeconds;
    final reachedComplete =
        durSec > 0 && posSec >= (durSec * 0.9) && !_state.isCompleted;

    _emit(
      _state.copyWith(
        isPlaying: val.isPlaying,
        position: val.position,
        duration: val.duration > Duration.zero ? val.duration : _state.duration,
        isCompleted: _state.isCompleted || reachedComplete,
      ),
    );

    if (reachedComplete || (posSec - _lastSavedSecond).abs() >= 15) {
      _lastSavedSecond = posSec;
      unawaited(persistProgress(forceComplete: reachedComplete));
    }
  }

  Future<void> togglePlayPause() async {
    final ctrl = _controller;
    if (ctrl == null || !_state.isReady) return;
    if (ctrl.value.isPlaying) {
      await ctrl.pause();
      await persistProgress();
    } else {
      await ctrl.play();
    }
  }

  Future<void> pauseForInterruption() async {
    final ctrl = _controller;
    if (ctrl != null && ctrl.value.isPlaying) {
      await ctrl.pause();
      await persistProgress();
    }
  }

  Future<void> seekTo(Duration target) async {
    final ctrl = _controller;
    if (ctrl != null && _state.isReady) {
      await ctrl.seekTo(target);
      await persistProgress();
    } else {
      _emit(_state.copyWith(position: target));
    }
  }

  void toggleCaptions() {
    _emit(_state.copyWith(captionsEnabled: !_state.captionsEnabled));
  }

  Future<void> switchLocale(bool isHindi) async {
    if (_state.isHindi == isHindi) return;
    await persistProgress();
    await initialize(isHindi: isHindi);
  }

  Future<bool> persistProgress({bool forceComplete = false}) async {
    final posSec =
        _controller?.value.position.inSeconds ?? _state.position.inSeconds;
    final durSec = (_controller?.value.duration.inSeconds ?? 0) > 0
        ? _controller!.value.duration.inSeconds
        : _state.duration.inSeconds;
    final ok = await ref
        .read(videoLibraryControllerProvider.notifier)
        .saveProgress(
          video: video,
          positionSeconds: posSec,
          durationSeconds: durSec,
          isHindi: _state.isHindi,
          forceComplete: forceComplete,
        );
    if (forceComplete && ok) {
      _emit(_state.copyWith(isCompleted: true));
    }
    return ok;
  }

  Future<void> dispose() async {
    _disposed = true;
    final ctrl = _controller;
    _controller = null;
    if (ctrl != null) {
      ctrl.removeListener(_onControllerTick);
      await ctrl.dispose();
    }
  }
}
