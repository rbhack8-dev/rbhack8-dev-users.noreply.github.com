import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/config/supabase_config.dart';
import '../../../core/supabase/supabase_tables.dart';
import '../../auth/data/auth_repository.dart';
import '../../auth/presentation/auth_controller.dart';
import 'sleep_diary_models.dart';

/// Contract for NIDRAQUELL's private self-reported sleep diary & progress analytics.
abstract class SleepDiaryRepository {
  Future<SleepProgressSnapshot> fetchSnapshot();

  Future<void> saveEntry(SleepDiaryEntry entry);

  Future<void> deleteEntry(DateTime entryDate);
}

/// Production [SleepDiaryRepository] backed by Supabase with strict owner RLS.
/// Users can only read, create, update, and delete their own records.
class SupabaseSleepDiaryRepository implements SleepDiaryRepository {
  SupabaseSleepDiaryRepository({this.client});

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
      throw const AuthException(
        'Sign in to save your private sleep diary entries.',
      );
    }
    return userId;
  }

  @override
  Future<SleepProgressSnapshot> fetchSnapshot() async {
    final active = client;
    if (active == null || !SupabaseConfig.isConfigured) {
      return const SleepProgressSnapshot(isConfigured: false);
    }

    final user = active.auth.currentUser;
    if (user == null) {
      return const SleepProgressSnapshot(
        isConfigured: true,
        isAuthenticated: false,
      );
    }

    final results = await Future.wait<List<Map<String, dynamic>>>([
      active
          .from(SupabaseTables.sleepDiaries)
          .select(
            'id, entry_date, bedtime, wake_time, sleep_duration_minutes, '
            'duration_is_calculated, sleep_quality, morning_energy, '
            'night_awakenings, relaxation_completed, routine_completed, '
            'course_completed, entry_timezone, notes',
          )
          .eq('user_id', user.id)
          .order('entry_date', ascending: false)
          .limit(120),
      active
          .from(SupabaseTables.therapyProgress)
          .select('id')
          .eq('user_id', user.id)
          .eq('status', 'completed'),
      active
          .from(SupabaseTables.routineProgress)
          .select('id')
          .eq('user_id', user.id)
          .eq('completed', true),
      active
          .from(SupabaseTables.userSavedItems)
          .select('id')
          .eq('user_id', user.id)
          .eq('save_kind', 'favourite'),
    ]);

    final entries = results[0]
        .map(SleepDiaryEntry.fromMap)
        .toList(growable: false);

    return SleepProgressSnapshot(
      isConfigured: true,
      isAuthenticated: true,
      entries: entries,
      completedCourseDays: results[1].length,
      completedRoutineChecks: results[2].length,
      savedFavouritesCount: results[3].length,
    );
  }

  @override
  Future<void> saveEntry(SleepDiaryEntry entry) async {
    final active = _requireClient();
    final userId = _requireUserId(active);

    await active
        .from(SupabaseTables.sleepDiaries)
        .upsert(entry.toUpsertMap(userId), onConflict: 'user_id,entry_date');
  }

  @override
  Future<void> deleteEntry(DateTime entryDate) async {
    final active = _requireClient();
    final userId = _requireUserId(active);

    await active
        .from(SupabaseTables.sleepDiaries)
        .delete()
        .eq('user_id', userId)
        .eq('entry_date', SleepDiaryEntry.formatDateKey(entryDate));
  }
}

final sleepDiaryRepositoryProvider = Provider<SleepDiaryRepository>((ref) {
  final client = ref.watch(supabaseClientProvider);
  return SupabaseSleepDiaryRepository(client: client);
});
