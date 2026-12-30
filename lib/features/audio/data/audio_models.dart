/// All 11 required NIDRAQUELL sleep-sound categories.
enum AudioCategory {
  rain('rain', 'Rain', 'बारिश'),
  ocean('ocean', 'Ocean', 'समुद्र'),
  forest('forest', 'Forest', 'जंगल'),
  wind('wind', 'Wind', 'हवा'),
  nightAmbience('night_ambience', 'Night ambience', 'रात्रि वातावरण'),
  whiteNoise('white_noise', 'White noise', 'व्हाइट नॉइज़'),
  pinkNoise('pink_noise', 'Pink noise', 'पिंक नॉइज़'),
  brownNoise('brown_noise', 'Brown noise', 'ब्राउन नॉइज़'),
  instrumentalAmbience(
    'instrumental_ambience',
    'Gentle instrumental ambience',
    'सौम्य वाद्य संगीत',
  ),
  singingBowl(
    'singing_bowl',
    'Singing-bowl-style ambience',
    'सिंगिंग बाउल ध्वनि',
  ),
  natureSounds('nature_sounds', 'Nature sounds', 'प्रकृति की ध्वनियाँ');

  const AudioCategory(this.dbValue, this.labelEn, this.labelHi);

  final String dbValue;
  final String labelEn;
  final String labelHi;

  String label(bool isHindi) => isHindi ? labelHi : labelEn;

  static AudioCategory? tryParse(String? raw) {
    if (raw == null) return null;
    for (final c in AudioCategory.values) {
      if (c.dbValue == raw) return c;
    }
    return null;
  }
}

class AudioTrackRecord {
  const AudioTrackRecord({
    required this.id,
    required this.slug,
    required this.title,
    required this.titleHi,
    required this.category,
    this.description = '',
    this.descriptionHi = '',
    this.audioUrl = '',
    this.storageBucket,
    this.storagePath,
    this.durationSeconds,
    this.licenseName = '',
    this.licenseUrl,
    this.attributionText = '',
    this.isPremium = false,
    this.isFullLength = false,
    this.isOfflineAllowed = false,
    this.isSample = false,
  });

  final String id;
  final String slug;
  final String title;
  final String titleHi;
  final String category;
  final String description;
  final String descriptionHi;
  final String audioUrl;
  final String? storageBucket;
  final String? storagePath;
  final int? durationSeconds;
  final String licenseName;
  final String? licenseUrl;
  final String attributionText;
  final bool isPremium;
  final bool isFullLength;
  final bool isOfflineAllowed;
  final bool isSample;

  bool get hasSecurePlayableUrl {
    if (audioUrl.isNotEmpty) {
      final uri = Uri.tryParse(audioUrl);
      return uri != null && uri.scheme == 'https' && uri.host.isNotEmpty;
    }
    return storageBucket != null &&
        storageBucket!.isNotEmpty &&
        storagePath != null &&
        storagePath!.isNotEmpty;
  }

  bool get meetsFullLengthStandard =>
      durationSeconds != null && durationSeconds! >= 3600;

  String localizedTitle(bool isHindi) =>
      isHindi && titleHi.isNotEmpty ? titleHi : title;

  String localizedDescription(bool isHindi) =>
      isHindi && descriptionHi.isNotEmpty ? descriptionHi : description;

  factory AudioTrackRecord.fromMap(Map<String, dynamic> map) {
    return AudioTrackRecord(
      id: map['id'] as String,
      slug: (map['slug'] as String?) ?? '',
      title: (map['title'] as String?) ?? '',
      titleHi: (map['title_hi'] as String?) ?? '',
      category: (map['category'] as String?) ?? 'rain',
      description: (map['description'] as String?) ?? '',
      descriptionHi: (map['description_hi'] as String?) ?? '',
      audioUrl: (map['audio_url'] as String?) ?? '',
      storageBucket: map['storage_bucket'] as String?,
      storagePath: map['storage_path'] as String?,
      durationSeconds: map['duration_seconds'] as int?,
      licenseName: (map['license_name'] as String?) ?? '',
      licenseUrl: map['license_url'] as String?,
      attributionText: (map['attribution_text'] as String?) ?? '',
      isPremium: (map['is_premium'] as bool?) ?? false,
      isFullLength: (map['is_full_length'] as bool?) ?? false,
      isOfflineAllowed: (map['is_offline_allowed'] as bool?) ?? false,
      isSample: (map['is_sample'] as bool?) ?? false,
    );
  }
}

class AudioPlaylistRecord {
  const AudioPlaylistRecord({
    required this.id,
    required this.name,
    this.description = '',
    this.trackIds = const [],
  });

  final String id;
  final String name;
  final String description;
  final List<String> trackIds;
}

class AudioLibrarySnapshot {
  const AudioLibrarySnapshot({
    this.isConfigured = true,
    this.isAuthenticated = false,
    this.hasActiveSubscription = false,
    this.tracks = const [],
    this.favouriteTrackIds = const {},
    this.recentlyPlayedTrackIds = const [],
    this.playlists = const [],
  });

  final bool isConfigured;
  final bool isAuthenticated;
  final bool hasActiveSubscription;
  final List<AudioTrackRecord> tracks;
  final Set<String> favouriteTrackIds;
  final List<String> recentlyPlayedTrackIds;
  final List<AudioPlaylistRecord> playlists;

  bool canDownloadOffline(AudioTrackRecord track) =>
      hasActiveSubscription &&
      track.isOfflineAllowed &&
      track.hasSecurePlayableUrl;

  AudioLibrarySnapshot copyWith({
    Set<String>? favouriteTrackIds,
    List<String>? recentlyPlayedTrackIds,
    List<AudioPlaylistRecord>? playlists,
  }) {
    return AudioLibrarySnapshot(
      isConfigured: isConfigured,
      isAuthenticated: isAuthenticated,
      hasActiveSubscription: hasActiveSubscription,
      tracks: tracks,
      favouriteTrackIds: favouriteTrackIds ?? this.favouriteTrackIds,
      recentlyPlayedTrackIds:
          recentlyPlayedTrackIds ?? this.recentlyPlayedTrackIds,
      playlists: playlists ?? this.playlists,
    );
  }
}

class AudioPlaybackState {
  const AudioPlaybackState({
    this.activeTrack,
    this.isPlaying = false,
    this.isLoading = false,
    this.position = Duration.zero,
    this.duration = Duration.zero,
    this.repeatEnabled = false,
    this.sleepTimerMinutes,
    this.sleepTimerRemaining,
    this.fadeOutActive = false,
    this.errorMessage,
  });

  final AudioTrackRecord? activeTrack;
  final bool isPlaying;
  final bool isLoading;
  final Duration position;
  final Duration duration;
  final bool repeatEnabled;
  final int? sleepTimerMinutes;
  final Duration? sleepTimerRemaining;
  final bool fadeOutActive;
  final String? errorMessage;

  AudioPlaybackState copyWith({
    AudioTrackRecord? activeTrack,
    bool clearTrack = false,
    bool? isPlaying,
    bool? isLoading,
    Duration? position,
    Duration? duration,
    bool? repeatEnabled,
    int? sleepTimerMinutes,
    bool clearSleepTimer = false,
    Duration? sleepTimerRemaining,
    bool? fadeOutActive,
    String? errorMessage,
    bool clearError = false,
  }) {
    return AudioPlaybackState(
      activeTrack: clearTrack ? null : (activeTrack ?? this.activeTrack),
      isPlaying: isPlaying ?? this.isPlaying,
      isLoading: isLoading ?? this.isLoading,
      position: position ?? this.position,
      duration: duration ?? this.duration,
      repeatEnabled: repeatEnabled ?? this.repeatEnabled,
      sleepTimerMinutes: clearSleepTimer
          ? null
          : (sleepTimerMinutes ?? this.sleepTimerMinutes),
      sleepTimerRemaining: clearSleepTimer
          ? null
          : (sleepTimerRemaining ?? this.sleepTimerRemaining),
      fadeOutActive: fadeOutActive ?? this.fadeOutActive,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }
}
