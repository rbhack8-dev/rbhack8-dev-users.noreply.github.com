import 'package:flutter/foundation.dart';

/// Distinguishes hypnosis-style guided sessions from non-hypnosis relaxation.
enum VideoSessionStyle {
  hypnosisStyle('hypnosis_style', 'Hypnosis-Style', 'हिप्नोसिस-शैली'),
  nonHypnosisRelaxation(
    'non_hypnosis_relaxation',
    'Non-Hypnosis Relaxation',
    'नॉन-हिप्नोसिस विश्राम',
  );

  const VideoSessionStyle(this.dbValue, this.labelEn, this.labelHi);

  final String dbValue;
  final String labelEn;
  final String labelHi;

  String label({required bool isHindi}) => isHindi ? labelHi : labelEn;

  static VideoSessionStyle fromDb(String? raw) {
    for (final value in VideoSessionStyle.values) {
      if (value.dbValue == raw) return value;
    }
    return VideoSessionStyle.nonHypnosisRelaxation;
  }
}

/// Editorial workflow state matching `public.hypnosis_videos.content_status`.
enum VideoContentStatus {
  draft('draft'),
  inReview('in_review'),
  published('published'),
  archived('archived');

  const VideoContentStatus(this.dbValue);
  final String dbValue;

  static VideoContentStatus fromDb(String? raw) {
    for (final value in VideoContentStatus.values) {
      if (value.dbValue == raw) return value;
    }
    return VideoContentStatus.draft;
  }
}

/// A parsed WebVTT caption cue for synchronized CC overlay playback.
@immutable
class VideoCaptionCue {
  const VideoCaptionCue({
    required this.start,
    required this.end,
    required this.text,
  });

  final Duration start;
  final Duration end;
  final String text;

  bool contains(Duration position) => position >= start && position <= end;

  /// Parses simple WebVTT text into ordered caption cues.
  static List<VideoCaptionCue> parseVtt(String rawVtt) {
    if (rawVtt.trim().isEmpty) return const [];
    final normalized = rawVtt.replaceAll('\r\n', '\n').replaceAll('\r', '\n');
    final blocks = normalized.split(RegExp(r'\n\s*\n'));
    final cues = <VideoCaptionCue>[];

    for (final block in blocks) {
      final lines = block
          .split('\n')
          .map((l) => l.trim())
          .where((l) => l.isNotEmpty)
          .toList();
      if (lines.isEmpty || lines.first.startsWith('WEBVTT')) continue;

      final timingIdx = lines.indexWhere((l) => l.contains('-->'));
      if (timingIdx < 0) continue;

      final parts = lines[timingIdx].split('-->');
      if (parts.length != 2) continue;

      final start = _parseTimestamp(parts[0].trim());
      final end = _parseTimestamp(parts[1].trim().split(' ').first);
      if (start == null || end == null || end < start) continue;

      final textLines = lines.sublist(timingIdx + 1);
      if (textLines.isEmpty) continue;

      cues.add(
        VideoCaptionCue(start: start, end: end, text: textLines.join('\n')),
      );
    }

    return cues;
  }

  static Duration? _parseTimestamp(String raw) {
    final parts = raw.split(':');
    if (parts.length < 2 || parts.length > 3) return null;

    int hours = 0;
    int minutes = 0;
    final secParts = parts.last.split('.');
    final seconds = int.tryParse(secParts.first);
    final millis = secParts.length > 1
        ? int.tryParse(secParts[1].padRight(3, '0').substring(0, 3))
        : 0;
    if (seconds == null || millis == null) return null;

    if (parts.length == 3) {
      final h = int.tryParse(parts[0]);
      final m = int.tryParse(parts[1]);
      if (h == null || m == null) return null;
      hours = h;
      minutes = m;
    } else {
      final m = int.tryParse(parts[0]);
      if (m == null) return null;
      minutes = m;
    }

    return Duration(
      hours: hours,
      minutes: minutes,
      seconds: seconds,
      milliseconds: millis,
    );
  }
}

/// Guided video metadata mapped from `public.hypnosis_videos`.
@immutable
class GuidedVideoRecord {
  const GuidedVideoRecord({
    required this.id,
    this.therapyDayId,
    this.dayNumber,
    required this.slug,
    required this.title,
    this.titleHi = '',
    this.description = '',
    this.descriptionHi = '',
    this.sessionStyle = VideoSessionStyle.nonHypnosisRelaxation,
    this.videoUrl = '',
    this.videoUrlHi = '',
    this.thumbnailUrl,
    this.storageBucket,
    this.storagePath,
    this.storagePathHi,
    this.durationSeconds = 330,
    this.locale = 'en',
    this.transcriptEn = '',
    this.transcriptHi = '',
    this.captionVttEn = '',
    this.captionVttHi = '',
    this.licenseName = '',
    this.licenseUrl,
    this.attributionText = '',
    this.contentStatus = VideoContentStatus.published,
    this.isPremium = false,
    this.isSample = false,
  });

  final String id;
  final String? therapyDayId;
  final int? dayNumber;
  final String slug;
  final String title;
  final String titleHi;
  final String description;
  final String descriptionHi;
  final VideoSessionStyle sessionStyle;
  final String videoUrl;
  final String videoUrlHi;
  final String? thumbnailUrl;
  final String? storageBucket;
  final String? storagePath;
  final String? storagePathHi;
  final int durationSeconds;
  final String locale;
  final String transcriptEn;
  final String transcriptHi;
  final String captionVttEn;
  final String captionVttHi;
  final String licenseName;
  final String? licenseUrl;
  final String attributionText;
  final VideoContentStatus contentStatus;
  final bool isPremium;
  final bool isSample;

  String localizedTitle({required bool isHindi}) =>
      isHindi && titleHi.trim().isNotEmpty ? titleHi : title;

  String localizedDescription({required bool isHindi}) =>
      isHindi && descriptionHi.trim().isNotEmpty ? descriptionHi : description;

  String localizedTranscript({required bool isHindi}) =>
      isHindi && transcriptHi.trim().isNotEmpty ? transcriptHi : transcriptEn;

  String localizedCaptionsVtt({required bool isHindi}) =>
      isHindi && captionVttHi.trim().isNotEmpty ? captionVttHi : captionVttEn;

  List<VideoCaptionCue> parsedCaptions({required bool isHindi}) =>
      VideoCaptionCue.parseVtt(localizedCaptionsVtt(isHindi: isHindi));

  bool hasMediaForLocale({required bool isHindi}) {
    if (isHindi) {
      return videoUrlHi.trim().startsWith('https://') ||
          (storagePathHi?.trim().isNotEmpty ?? false) ||
          videoUrl.trim().startsWith('https://') ||
          (storagePath?.trim().isNotEmpty ?? false);
    }
    return videoUrl.trim().startsWith('https://') ||
        (storagePath?.trim().isNotEmpty ?? false);
  }

  /// Target duration is 5–6 minutes (300–360 seconds).
  bool get meetsTargetDuration =>
      durationSeconds >= 300 && durationSeconds <= 360;

  String get formattedDuration {
    final total = durationSeconds > 0 ? durationSeconds : 0;
    final mins = total ~/ 60;
    final secs = total % 60;
    return '$mins:${secs.toString().padLeft(2, '0')}';
  }

  factory GuidedVideoRecord.fromMap(Map<String, dynamic> map) {
    return GuidedVideoRecord(
      id: map['id'] as String? ?? '',
      therapyDayId: map['therapy_day_id'] as String?,
      dayNumber: map['day_number'] as int?,
      slug: map['slug'] as String? ?? '',
      title: map['title'] as String? ?? '',
      titleHi: map['title_hi'] as String? ?? '',
      description: map['description'] as String? ?? '',
      descriptionHi: map['description_hi'] as String? ?? '',
      sessionStyle: VideoSessionStyle.fromDb(map['session_style'] as String?),
      videoUrl: map['video_url'] as String? ?? '',
      videoUrlHi: map['video_url_hi'] as String? ?? '',
      thumbnailUrl: map['thumbnail_url'] as String?,
      storageBucket: map['storage_bucket'] as String?,
      storagePath: map['storage_path'] as String?,
      storagePathHi: map['storage_path_hi'] as String?,
      durationSeconds: map['duration_seconds'] as int? ?? 330,
      locale: map['locale'] as String? ?? 'en',
      transcriptEn: map['transcript_en'] as String? ?? '',
      transcriptHi: map['transcript_hi'] as String? ?? '',
      captionVttEn: map['caption_vtt_en'] as String? ?? '',
      captionVttHi: map['caption_vtt_hi'] as String? ?? '',
      licenseName: map['license_name'] as String? ?? '',
      licenseUrl: map['license_url'] as String?,
      attributionText: map['attribution_text'] as String? ?? '',
      contentStatus: VideoContentStatus.fromDb(
        map['content_status'] as String?,
      ),
      isPremium: map['is_premium'] as bool? ?? false,
      isSample: map['is_sample'] as bool? ?? false,
    );
  }
}

/// Per-user playback state mapped from `public.video_progress`.
@immutable
class VideoProgressRecord {
  const VideoProgressRecord({
    required this.videoId,
    this.therapyDayId,
    this.preferredLocale = 'en',
    this.lastPositionSeconds = 0,
    this.durationSeconds,
    this.completed = false,
  });

  final String videoId;
  final String? therapyDayId;
  final String preferredLocale;
  final int lastPositionSeconds;
  final int? durationSeconds;
  final bool completed;

  double get fraction {
    final total = durationSeconds ?? 0;
    if (total <= 0) return completed ? 1.0 : 0.0;
    return (lastPositionSeconds / total).clamp(0.0, 1.0);
  }

  factory VideoProgressRecord.fromMap(Map<String, dynamic> map) {
    return VideoProgressRecord(
      videoId: map['video_id'] as String? ?? '',
      therapyDayId: map['therapy_day_id'] as String?,
      preferredLocale: map['preferred_locale'] as String? ?? 'en',
      lastPositionSeconds: map['last_position_seconds'] as int? ?? 0,
      durationSeconds: map['duration_seconds'] as int?,
      completed: map['completed'] as bool? ?? false,
    );
  }
}

/// Combined state snapshot for the Phase 9 Guided Video System.
@immutable
class VideoLibrarySnapshot {
  const VideoLibrarySnapshot({
    this.isConfigured = true,
    this.isAuthenticated = false,
    this.hasActiveSubscription = false,
    this.videos = const [],
    this.progressByVideoId = const {},
  });

  final bool isConfigured;
  final bool isAuthenticated;
  final bool hasActiveSubscription;
  final List<GuidedVideoRecord> videos;
  final Map<String, VideoProgressRecord> progressByVideoId;

  bool canAccessVideo(GuidedVideoRecord video) =>
      !video.isPremium || hasActiveSubscription;

  VideoProgressRecord? progressFor(String videoId) =>
      progressByVideoId[videoId];

  List<GuidedVideoRecord> filtered({VideoSessionStyle? style, int? dayNumber}) {
    return videos
        .where((video) {
          if (style != null && video.sessionStyle != style) return false;
          if (dayNumber != null && video.dayNumber != dayNumber) return false;
          return true;
        })
        .toList(growable: false);
  }
}
