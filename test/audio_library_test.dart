import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:nidraquell/app/router/app_router.dart';
import 'package:nidraquell/app/router/app_routes.dart';
import 'package:nidraquell/app/nidraquell_app.dart';
import 'package:nidraquell/core/storage/preferences_provider.dart';
import 'package:nidraquell/features/audio/data/audio_models.dart';
import 'package:nidraquell/features/audio/data/audio_repository.dart';

/// Test-only in-memory [AudioRepository]. Production code never uses fake audio.
class _TestAudioRepository implements AudioRepository {
  _TestAudioRepository(this.snapshot);

  AudioLibrarySnapshot snapshot;
  final List<(String, bool)> favCalls = [];
  final List<String> playlistCalls = [];

  @override
  Future<AudioLibrarySnapshot> fetchLibrary() async => snapshot;

  @override
  Future<String> resolveSecurePlaybackUrl(AudioTrackRecord track) async =>
      track.audioUrl;

  @override
  Future<void> setFavourite({
    required String trackId,
    required bool favourite,
  }) async {
    favCalls.add((trackId, favourite));
  }

  @override
  Future<void> recordRecentlyPlayed({
    required String trackId,
    int positionSeconds = 0,
  }) async {}

  @override
  Future<AudioPlaylistRecord> createPlaylist({
    required String name,
    String description = '',
  }) async {
    playlistCalls.add(name);
    return AudioPlaylistRecord(id: 'pl_1', name: name);
  }

  @override
  Future<void> addTrackToPlaylist({
    required String playlistId,
    required String trackId,
  }) async {}
}

AudioLibrarySnapshot _sampleLibrary({
  bool isAuthenticated = true,
  bool hasActiveSubscription = false,
}) => AudioLibrarySnapshot(
  isConfigured: true,
  isAuthenticated: isAuthenticated,
  hasActiveSubscription: hasActiveSubscription,
  tracks: const [
    AudioTrackRecord(
      id: 'a1',
      slug: 'sample-audio-rain',
      title: '[SAMPLE] Gentle Rain Soundscape',
      titleHi: '[SAMPLE] हल्की बारिश की शांत ध्वनि',
      category: 'rain',
      description: '[SAMPLE] Metadata-only rain track.',
      licenseName: 'PENDING_LICENSED_AUDIO',
      audioUrl: '',
      durationSeconds: 900,
      isFullLength: false,
      isOfflineAllowed: true,
      isSample: true,
    ),
    AudioTrackRecord(
      id: 'a2',
      slug: 'ocean-full',
      title: '[SAMPLE] Night Ocean Metadata',
      titleHi: '[SAMPLE] रात्रि समुद्र मेटाडेटा',
      category: 'ocean',
      licenseName: 'PENDING_LICENSED_AUDIO',
      audioUrl: 'https://example.invalid/not-a-real-stream.mp3',
      durationSeconds: 3600,
      isFullLength: true,
      isOfflineAllowed: true,
      isSample: true,
    ),
  ],
);

Future<void> _pumpAudio(
  WidgetTester tester, {
  required AudioRepository repo,
  Map<String, Object> prefsValues = const {},
}) async {
  tester.view.physicalSize = const Size(412, 915);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);

  SharedPreferences.setMockInitialValues(prefsValues);
  final prefs = await SharedPreferences.getInstance();

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        audioRepositoryProvider.overrideWithValue(repo),
        appInitialLocationProvider.overrideWithValue(AppRoutes.audio),
        enforceAuthGuardProvider.overrideWithValue(false),
      ],
      child: const NidraquellApp(),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  test('Supports all 11 required sleep sound categories', () {
    expect(AudioCategory.values.length, 11);
    expect(
      AudioCategory.values.map((c) => c.labelEn).toList(),
      containsAll([
        'Rain',
        'Ocean',
        'Forest',
        'Wind',
        'Night ambience',
        'White noise',
        'Pink noise',
        'Brown noise',
        'Gentle instrumental ambience',
        'Singing-bowl-style ambience',
        'Nature sounds',
      ]),
    );
  });

  test(
    'Offline entitlement requires active subscription + allowed + HTTPS URL',
    () {
      final freeSnap = _sampleLibrary(hasActiveSubscription: false);
      final proSnap = _sampleLibrary(hasActiveSubscription: true);

      expect(freeSnap.canDownloadOffline(freeSnap.tracks[1]), isFalse);
      expect(proSnap.canDownloadOffline(proSnap.tracks[0]), isFalse); // no URL
      expect(proSnap.canDownloadOffline(proSnap.tracks[1]), isTrue);
    },
  );

  testWidgets('Filters tracks by category and toggles favourite', (
    tester,
  ) async {
    final repo = _TestAudioRepository(_sampleLibrary());
    await _pumpAudio(tester, repo: repo);

    expect(find.text('[SAMPLE] Gentle Rain Soundscape'), findsOneWidget);
    expect(find.text('[SAMPLE] Night Ocean Metadata'), findsOneWidget);

    await tester.tap(find.text('Ocean').first);
    await tester.pumpAndSettle();

    expect(find.text('[SAMPLE] Gentle Rain Soundscape'), findsNothing);
    expect(find.text('[SAMPLE] Night Ocean Metadata'), findsOneWidget);

    await tester.tap(find.byTooltip('Favourite'));
    await tester.pumpAndSettle();
    expect(repo.favCalls, [('a2', true)]);
  });

  testWidgets('Tapping track opens player dock with signed fallback URL', (
    tester,
  ) async {
    final repo = _TestAudioRepository(_sampleLibrary());
    await _pumpAudio(tester, repo: repo);

    expect(find.text('Audio asset pending licensed upload'), findsOneWidget);
    await tester.tap(find.text('[SAMPLE] Gentle Rain Soundscape'));
    await tester.pump();

    expect(find.byTooltip('Sleep Timer'), findsOneWidget);
    expect(find.byTooltip('Repeat'), findsOneWidget);
  });
}
