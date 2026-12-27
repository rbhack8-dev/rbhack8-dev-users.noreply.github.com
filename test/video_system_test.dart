import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:somniva_app/features/video/data/video_models.dart';
import 'package:somniva_app/features/video/data/video_repository.dart';
import 'package:somniva_app/features/video/presentation/video_player_screen.dart';
import 'package:somniva_app/features/video/presentation/video_screen.dart';

class _FakeVideoRepository implements VideoRepository {
  _FakeVideoRepository({required this.snapshot});

  final VideoLibrarySnapshot snapshot;
  final List<({String videoId, int position, bool completed, bool isHindi})>
  savedCalls = [];

  @override
  Future<VideoLibrarySnapshot> fetchLibrary() async => snapshot;

  @override
  Future<String> resolveSecureVideoUrl({
    required GuidedVideoRecord video,
    required bool isHindi,
  }) async {
    if (video.isPremium && !snapshot.hasActiveSubscription) {
      throw const VideoEntitlementRequiredException();
    }
    throw const VideoMediaUnavailableException();
  }

  @override
  Future<String> getSignedDay1VideoUrl({int expiresInSeconds = 3600}) async {
    return 'https://example.supabase.co/storage/v1/object/sign/somniva-videos/day-001/205921.mp4';
  }

  @override
  Future<void> saveProgress({
    required GuidedVideoRecord video,
    required int positionSeconds,
    required int durationSeconds,
    required bool isHindi,
    required bool completed,
  }) async {
    savedCalls.add((
      videoId: video.id,
      position: positionSeconds,
      completed: completed,
      isHindi: isHindi,
    ));
  }
}

VideoLibrarySnapshot _sampleSnapshot({
  bool isAuthenticated = true,
  bool hasActiveSubscription = false,
}) {
  return VideoLibrarySnapshot(
    isConfigured: true,
    isAuthenticated: isAuthenticated,
    hasActiveSubscription: hasActiveSubscription,
    videos: const [
      GuidedVideoRecord(
        id: 'vid-1',
        therapyDayId: 'day-1',
        dayNumber: 1,
        slug: 'sample-hypnosis',
        title: '[SAMPLE] Evening Drift Hypnosis-Style',
        titleHi: '[SAMPLE] शाम विश्राम हिप्नोसिस-शैली',
        description: 'Calm wind-down placeholder.',
        descriptionHi: 'शांत विश्राम प्लेसहोल्डर।',
        sessionStyle: VideoSessionStyle.hypnosisStyle,
        durationSeconds: 330,
        transcriptEn: 'Welcome to tonight pause.',
        transcriptHi: 'आज रात के शांत विश्राम में स्वागत है।',
        captionVttEn: 'WEBVTT\n\n00:00:00.000 --> 00:00:10.000\nWelcome to tonight pause.',
        isSample: true,
      ),
      GuidedVideoRecord(
        id: 'vid-2',
        therapyDayId: 'day-1',
        dayNumber: 1,
        slug: 'sample-non-hypnosis',
        title: '[SAMPLE] Gentle Breath Release',
        titleHi: '[SAMPLE] सौम्य श्वास विश्राम',
        description: 'Non-hypnosis breathing guide.',
        descriptionHi: 'नॉन-हिप्नोसिस श्वास मार्गदर्शन।',
        sessionStyle: VideoSessionStyle.nonHypnosisRelaxation,
        durationSeconds: 320,
        transcriptEn: 'Inhale gently for four counts.',
        transcriptHi: 'चार गिनती तक धीरे सांस लें।',
        isSample: true,
      ),
      GuidedVideoRecord(
        id: 'vid-3',
        dayNumber: 16,
        slug: 'sample-premium',
        title: '[SAMPLE] Day 16 Quiet Lantern',
        titleHi: '[SAMPLE] दिन 16 शांत लालटेन',
        description: 'Premium guided session.',
        sessionStyle: VideoSessionStyle.hypnosisStyle,
        durationSeconds: 345,
        isPremium: true,
        isSample: true,
      ),
    ],
  );
}

void main() {
  test('WebVTT caption parser parses cues and matches timestamps', () {
    const vtt = '''WEBVTT

00:00:00.000 --> 00:00:12.500
Take a gentle breath in.

00:00:12.500 --> 00:00:25.000
Exhale slowly.
''';
    final cues = VideoCaptionCue.parseVtt(vtt);
    expect(cues.length, 2);
    expect(cues.first.text, 'Take a gentle breath in.');
    expect(cues.first.contains(const Duration(seconds: 5)), isTrue);
    expect(cues.first.contains(const Duration(seconds: 15)), isFalse);
    expect(cues.last.contains(const Duration(seconds: 18)), isTrue);
  });

  testWidgets('VideoScreen shows wellness disclaimer and non-hypnosis filter', (
    tester,
  ) async {
    final repo = _FakeVideoRepository(snapshot: _sampleSnapshot());

    await tester.pumpWidget(
      ProviderScope(
        overrides: [videoRepositoryProvider.overrideWithValue(repo)],
        child: const MaterialApp(home: VideoScreen()),
      ),
    );
    await tester.pumpAndSettle();

    expect(
      find.textContaining('wellness content, not medical treatment'),
      findsOneWidget,
    );
    expect(find.text('Target duration: 5–6 min'), findsOneWidget);
    expect(find.text('[SAMPLE] Evening Drift Hypnosis-Style'), findsOneWidget);
    expect(find.text('[SAMPLE] Gentle Breath Release'), findsOneWidget);

    await tester.tap(find.text('Non-Hypnosis'));
    await tester.pumpAndSettle();

    expect(find.text('[SAMPLE] Gentle Breath Release'), findsOneWidget);
    expect(find.text('[SAMPLE] Evening Drift Hypnosis-Style'), findsNothing);
  });

  testWidgets(
    'VideoPlayerDetailScreen locks premium video without entitlement',
    (tester) async {
      final repo = _FakeVideoRepository(
        snapshot: _sampleSnapshot(hasActiveSubscription: false),
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [videoRepositoryProvider.overrideWithValue(repo)],
          child: const MaterialApp(
            home: VideoPlayerDetailScreen(videoId: 'vid-3'),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Premium Video'), findsOneWidget);
      expect(find.text('Unlock Premium'), findsOneWidget);
    },
  );

  testWidgets(
    'VideoPlayerDetailScreen supports EN/HI switch, pending notice & complete sync',
    (tester) async {
      tester.view.physicalSize = const Size(412, 1200);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final repo = _FakeVideoRepository(snapshot: _sampleSnapshot());

      await tester.pumpWidget(
        ProviderScope(
          overrides: [videoRepositoryProvider.overrideWithValue(repo)],
          child: const MaterialApp(
            home: VideoPlayerDetailScreen(videoId: 'vid-1'),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.text('Video file pending licensed upload (metadata only)'),
        findsOneWidget,
      );
      // Shown in both the live WebVTT caption overlay and the Transcript card.
      expect(find.text('Welcome to tonight pause.'), findsNWidgets(2));

      // Toggling CC hides the caption overlay, leaving only the transcript.
      await tester.tap(find.byTooltip('Captions (CC)'));
      await tester.pumpAndSettle();
      expect(find.text('Welcome to tonight pause.'), findsOneWidget);

      await tester.tap(find.text('हिन्दी'));
      await tester.pumpAndSettle();

      expect(find.text('[SAMPLE] शाम विश्राम हिप्नोसिस-शैली'), findsWidgets);
      expect(
        find.text('आज रात के शांत विश्राम में स्वागत है।'),
        findsOneWidget,
      );

      await tester.tap(find.text('Mark Session Completed'));
      await tester.pumpAndSettle();

      expect(repo.savedCalls, isNotEmpty);
      expect(repo.savedCalls.last.videoId, 'vid-1');
      expect(repo.savedCalls.last.completed, isTrue);
      expect(repo.savedCalls.last.isHindi, isTrue);
    },
  );
}
