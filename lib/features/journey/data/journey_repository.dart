import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/config/supabase_config.dart';
import '../../auth/presentation/auth_controller.dart';
import '../../profile/presentation/profile_controller.dart';
import 'journey_models.dart';

class JourneyRepository {
  JourneyRepository({this.client});

  final SupabaseClient? client;

  Future<List<DailyRelaxationVideo>> fetchDailyRelaxationVideos() async {
    final active = client;
    if (active == null || !SupabaseConfig.isConfigured) {
      return const [];
    }
    final rows = await active
        .from('daily_relaxation_videos')
        .select(
          'id, video_order, title, description, video_url, duration_seconds, is_active',
        )
        .eq('is_active', true)
        .order('video_order', ascending: true);
    return rows.map(DailyRelaxationVideo.fromMap).toList(growable: false);
  }

  Future<List<SleepingSoundRecord>> fetchSleepingSounds() async {
    final active = client;
    if (active == null || !SupabaseConfig.isConfigured) {
      return const [];
    }
    final rows = await active
        .from('sleeping_sounds')
        .select(
          'id, slug, title, category, audio_url, duration_seconds, is_free_trial, sort_order',
        )
        .eq('is_active', true)
        .order('sort_order', ascending: true);
    return rows.map(SleepingSoundRecord.fromMap).toList(growable: false);
  }

  Future<JourneySnapshot> fetchJourneySnapshot() async {
    final active = client;
    if (active == null || !SupabaseConfig.isConfigured) {
      return const JourneySnapshot();
    }
    final user = active.auth.currentUser;
    final dayRows = await active
        .from('journey_days')
        .select(
          'id, day_number, tradition_category, tradition_title, tradition_video_url, '
          'relaxation_title, relaxation_video_url, hypnosis_title, hypnosis_video_url, '
          'is_free_trial, cultural_history, modern_adaptation, safety_information',
        )
        .order('day_number', ascending: true);
    final soundRows = await active
        .from('sleeping_sounds')
        .select(
          'id, slug, title, category, audio_url, duration_seconds, is_free_trial, sort_order',
        )
        .eq('is_active', true)
        .order('sort_order', ascending: true);

    final completed = <int, UserJourneyProgressRecord>{};
    if (user != null) {
      final progRows = await active
          .from('user_journey_progress')
          .select(
            'day_number, completed_at, tradition_done, relaxation_done, '
            'sound_done, hypnosis_done, nutrition_done',
          )
          .eq('user_id', user.id);
      for (final row in progRows) {
        final rec = UserJourneyProgressRecord.fromMap(row);
        completed[rec.dayNumber] = rec;
      }
    }

    return JourneySnapshot(
      days: dayRows.map(JourneyDayRecord.fromMap).toList(growable: false),
      completedDays: completed,
      sounds: soundRows
          .map(SleepingSoundRecord.fromMap)
          .toList(growable: false),
      isAuthenticated: user != null,
    );
  }

  Future<List<DailyNutritionPlanItem>> fetchNutritionForDay({
    required int dayNumber,
    required String? dietPreference,
  }) async {
    final active = client;
    if (active == null || !SupabaseConfig.isConfigured) {
      return const [];
    }
    final pref = _normalizeDietPref(dietPreference);
    final rows = await active
        .from('daily_nutrition_plans')
        .select(
          'id, day_number, meal_type, diet_preference, title, description, items',
        )
        .eq('day_number', dayNumber)
        .inFilter('diet_preference', ['both', pref]);
    final parsed = rows
        .map(DailyNutritionPlanItem.fromMap)
        .toList(growable: false);
    const order = {'breakfast': 0, 'lunch': 1, 'dinner': 2, 'supplement': 3};
    final sorted = List<DailyNutritionPlanItem>.from(parsed)
      ..sort(
        (a, b) => (order[a.mealType] ?? 9).compareTo(order[b.mealType] ?? 9),
      );
    return sorted;
  }

  Future<List<DailyNutritionPlanItem>> fetchNutritionForDays({
    required List<int> dayNumbers,
    required String? dietPreference,
  }) async {
    final active = client;
    if (active == null || !SupabaseConfig.isConfigured || dayNumbers.isEmpty) {
      return const [];
    }
    final pref = _normalizeDietPref(dietPreference);
    final rows = await active
        .from('daily_nutrition_plans')
        .select(
          'id, day_number, meal_type, diet_preference, title, description, items',
        )
        .inFilter('day_number', dayNumbers)
        .inFilter('diet_preference', ['both', pref])
        .order('day_number', ascending: false);
    final parsed = rows
        .map(DailyNutritionPlanItem.fromMap)
        .toList(growable: false);
    const order = {'breakfast': 0, 'lunch': 1, 'dinner': 2, 'supplement': 3};
    final sorted = List<DailyNutritionPlanItem>.from(parsed)
      ..sort((a, b) {
        final dayCmp = b.dayNumber.compareTo(a.dayNumber);
        if (dayCmp != 0) return dayCmp;
        return (order[a.mealType] ?? 9).compareTo(order[b.mealType] ?? 9);
      });
    return sorted;
  }

  Future<void> completeDay({required int dayNumber}) async {
    final active = client;
    if (active == null || !SupabaseConfig.isConfigured) {
      throw const AuthException('Supabase is not configured.');
    }
    final user = active.auth.currentUser;
    if (user == null) {
      throw const AuthException('Sign in to save your journey progress.');
    }

    final existing = await active
        .from('user_journey_progress')
        .select('id')
        .eq('user_id', user.id)
        .eq('day_number', dayNumber)
        .maybeSingle();

    final nowIso = DateTime.now().toUtc().toIso8601String();
    if (existing != null && existing['id'] != null) {
      await active
          .from('user_journey_progress')
          .update({
            'completed_at': nowIso,
            'tradition_done': true,
            'relaxation_done': true,
            'sound_done': true,
            'hypnosis_done': true,
            'nutrition_done': true,
          })
          .eq('id', existing['id'] as String);
    } else {
      await active.from('user_journey_progress').insert({
        'user_id': user.id,
        'day_number': dayNumber,
        'completed_at': nowIso,
        'tradition_done': true,
        'relaxation_done': true,
        'sound_done': true,
        'hypnosis_done': true,
        'nutrition_done': true,
      });
    }
  }

  static String _normalizeDietPref(String? raw) {
    final lower = (raw ?? '').toLowerCase();
    if (lower.contains('non')) return 'non_veg';
    return 'veg';
  }
}

final journeyRepositoryProvider = Provider<JourneyRepository>((ref) {
  return JourneyRepository(client: ref.watch(supabaseClientProvider));
});

final journeySnapshotProvider = FutureProvider<JourneySnapshot>((ref) async {
  ref.watch(authControllerProvider.select((s) => s.user?.id));
  return ref.watch(journeyRepositoryProvider).fetchJourneySnapshot();
});

final dailyRelaxationVideosProvider =
    FutureProvider<List<DailyRelaxationVideo>>((ref) async {
      return ref.watch(journeyRepositoryProvider).fetchDailyRelaxationVideos();
    });

final sleepingSoundsProvider = FutureProvider<List<SleepingSoundRecord>>((
  ref,
) async {
  return ref.watch(journeyRepositoryProvider).fetchSleepingSounds();
});

final dayNutritionProvider =
    FutureProvider.family<List<DailyNutritionPlanItem>, int>((ref, day) async {
      final dietPref = ref.watch(
        profileControllerProvider.select((s) => s.profile?.dietaryPreference),
      );
      return ref
          .watch(journeyRepositoryProvider)
          .fetchNutritionForDay(dayNumber: day, dietPreference: dietPref);
    });
