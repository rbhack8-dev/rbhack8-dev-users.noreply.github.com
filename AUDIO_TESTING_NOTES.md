# NIDRAQUELL Phase 8 — Audio Lifecycle Testing Notes (Android & iOS)

## 1. Media Integrity Rule
- Full-length published tracks enforce `duration_seconds >= 3600` (60+ minutes) in PostgreSQL (`audio_tracks_full_length_duration_check`).
- Only licensed or original HTTPS/signed-URL audio files may be published.
- Sample metadata rows (`is_sample = true`) carry empty `audio_url` and **never** simulate fake playable streams.

## 2. Android Testing Checklist
Prerequisites: Android device/emulator with a licensed HTTPS test stream uploaded to Supabase Storage (signed URL).

1. **Background playback:** Start a track, press Home or switch apps — verify audio continues and the persistent media notification stays visible.
2. **Lock-screen media controls:** Lock the screen — verify Play/Pause, Seek, and Stop controls work from the lock screen notification.
3. **Audio interruptions:** Trigger an incoming call / alarm / another media app — verify playback pauses/ducks cleanly via `audio_session` and resumes appropriately.
4. **Headphones disconnect:** Unplug wired headphones or disconnect Bluetooth — verify playback pauses automatically (no sudden speaker output).
5. **Sleep timer & fade-out:** Set a 15-minute (or short debug) sleep timer — verify volume fades down smoothly during the final window and playback pauses cleanly at zero.
6. **App lifecycle:** Background → restore → terminate from recents — verify `AudioHandler.stop()` releases foreground service cleanly with no memory leak or stuck notification.

## 3. iOS-Specific Testing Requirements (macOS + Xcode Required)
Cannot be executed on Windows; run on a physical iPhone/iPad via Xcode:

1. **`Info.plist` background mode:** Verified `UIBackgroundModes` includes `audio`.
2. **`AVAudioSession` category:** Ensure `AudioSessionConfiguration.music()` configures playback category with Bluetooth/AirPlay routing.
3. **Lock Screen & Control Center (`MPNowPlayingInfoCenter`):** Verify title, artist/category, artwork, scrubbing, and Play/Pause respond while locked.
4. **Headphones / AirPods disconnect & route change:** Verify `AVAudioSessionRouteChangeNotification` triggers automatic pause.
5. **Phone calls, Siri & alarms:** Verify interruption `began` pauses playback and `ended` handles resume flag cleanly.
6. **Offline downloads (entitled subscribers only):** Verify files are stored inside app Documents/Application Support with `isExcludedFromBackup` set as needed and gated by active server subscription status.
