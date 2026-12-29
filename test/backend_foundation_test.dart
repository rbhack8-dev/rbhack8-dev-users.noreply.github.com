import 'package:flutter_test/flutter_test.dart';

import 'package:somniva_app/core/supabase/supabase_tables.dart';
import 'package:somniva_app/features/auth/data/auth_repository.dart';
import 'package:somniva_app/features/content/data/content_repository.dart';
import 'package:somniva_app/features/onboarding/data/onboarding_preferences.dart';
import 'package:somniva_app/features/profile/data/profile_repository.dart';

void main() {
  group('SupabaseTables', () {
    test('defines all 34 unique backend tables (Phases 4–14)', () {
      expect(SupabaseTables.all.length, 34);
      expect(SupabaseTables.all.toSet().length, 34);
      expect(
        SupabaseTables.all,
        containsAll([
          'profiles',
          'user_preferences',
          'traditions',
          'techniques',
          'technique_translations',
          'evidence_sources',
          'therapy_days',
          'lessons',
          'hypnosis_videos',
          'audio_tracks',
          'diet_plans',
          'meal_options',
          'daily_routines',
          'sleep_diaries',
          'therapy_progress',
          'routine_progress',
          'diet_progress',
          'subscriptions',
          'payment_events',
          'ai_conversations',
          'notifications',
          'user_feedback',
          'user_saved_items',
          'audio_playlists',
          'audio_playlist_items',
          'audio_recently_played',
          'video_progress',
          'meal_completions',
          'ai_rate_limits',
          'ai_audit_logs',
          'subscription_plans',
          'admin_role_members',
          'admin_audit_events',
          'content_reviews',
        ]),
      );
    });
  });

  group('Unconfigured repository guards', () {
    test('ProfileRepository throws SupabaseNotConfiguredException', () async {
      final repo = SupabaseProfileRepository();
      await expectLater(
        repo.fetchMyProfile(),
        throwsA(isA<SupabaseNotConfiguredException>()),
      );
      await expectLater(
        repo.upsertMyProfile(displayName: 'Test'),
        throwsA(isA<SupabaseNotConfiguredException>()),
      );
      await expectLater(
        repo.upsertMyPreferences(const OnboardingPreferences()),
        throwsA(isA<SupabaseNotConfiguredException>()),
      );
    });

    test('ContentRepository throws SupabaseNotConfiguredException', () async {
      final repo = SupabaseContentRepository();
      await expectLater(
        repo.fetchPublishedTraditions(),
        throwsA(isA<SupabaseNotConfiguredException>()),
      );
      await expectLater(
        repo.fetchPublishedTherapyDays(),
        throwsA(isA<SupabaseNotConfiguredException>()),
      );
    });
  });

  group('Model mapping', () {
    test('maps UserProfileRecord, TraditionSummary, and TherapyDaySummary', () {
      final profile = UserProfileRecord.fromMap({
        'id': '00000000-0000-0000-0000-000000000001',
        'display_name': 'Asha',
        'age_group': '25–34',
        'locale': 'hi',
        'timezone': 'Asia/Kolkata',
        'onboarding_completed': true,
      });
      expect(profile.displayName, 'Asha');
      expect(profile.locale, 'hi');
      expect(profile.onboardingCompleted, isTrue);

      final tradition = TraditionSummary.fromMap({
        'id': '10000000-0000-0000-0000-000000000001',
        'slug': 'sample-yogic-rest',
        'name': '[SAMPLE] Yogic Rest',
        'description': '[SAMPLE] Description',
        'is_sample': true,
      });
      expect(tradition.isSample, isTrue);

      final day = TherapyDaySummary.fromMap({
        'id': '40000000-0000-0000-0000-000000000001',
        'day_number': 1,
        'title': '[SAMPLE] Day 1',
        'title_hi': '[SAMPLE] दिन 1',
        'summary': '[SAMPLE] Summary',
        'is_sample': true,
      });
      expect(day.dayNumber, 1);
      expect(day.isSample, isTrue);
    });
  });
}
