import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../auth/presentation/auth_controller.dart';
import '../data/home_dashboard_data.dart';
import '../data/home_dashboard_repository.dart';

/// Manages async loading, refreshing, and routine checklist persistence for
/// the Phase 5 Home Dashboard.
class HomeDashboardNotifier extends AsyncNotifier<HomeDashboardData> {
  @override
  Future<HomeDashboardData> build() {
    // Reload dashboard whenever auth user changes.
    ref.watch(authControllerProvider.select((s) => s.user?.id));
    return ref.watch(homeDashboardRepositoryProvider).fetchDashboard();
  }

  Future<void> refresh() async {
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(
      () => ref.read(homeDashboardRepositoryProvider).fetchDashboard(),
    );
  }

  /// Persists routine toggle for authenticated users and updates local state.
  /// Returns `false` if the user is not signed in or persistence fails.
  Future<bool> toggleRoutine(String routineId, bool completed) async {
    final current = state.value;
    if (current == null || !current.isAuthenticated) {
      return false;
    }

    final updatedRoutines = current.dailyRoutines
        .map(
          (r) => r.id == routineId ? r.copyWith(completedToday: completed) : r,
        )
        .toList(growable: false);
    final completedCount = updatedRoutines
        .where((r) => r.completedToday)
        .length;

    state = AsyncValue.data(
      current.copyWith(
        dailyRoutines: updatedRoutines,
        weeklySummary: WeeklyProgressSummary(
          diaryEntriesLast7Days: current.weeklySummary.diaryEntriesLast7Days,
          averageSleepQuality: current.weeklySummary.averageSleepQuality,
          completedRoutinesToday: completedCount,
          totalRoutinesToday: updatedRoutines.length,
        ),
      ),
    );

    try {
      await ref
          .read(homeDashboardRepositoryProvider)
          .setRoutineCompleted(routineId: routineId, completed: completed);
      return true;
    } catch (_) {
      // Revert optimistic toggle if backend save failed.
      state = AsyncValue.data(current);
      return false;
    }
  }
}

final homeDashboardProvider =
    AsyncNotifierProvider<HomeDashboardNotifier, HomeDashboardData>(
      HomeDashboardNotifier.new,
    );
