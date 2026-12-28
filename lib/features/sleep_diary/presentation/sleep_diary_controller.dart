import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/sleep_diary_models.dart';
import '../data/sleep_diary_repository.dart';

final sleepDiaryControllerProvider =
    AsyncNotifierProvider<SleepDiaryController, SleepProgressSnapshot>(
      SleepDiaryController.new,
    );

class SleepDiaryController extends AsyncNotifier<SleepProgressSnapshot> {
  @override
  Future<SleepProgressSnapshot> build() async {
    return ref.watch(sleepDiaryRepositoryProvider).fetchSnapshot();
  }

  Future<void> refresh() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(
      () => ref.read(sleepDiaryRepositoryProvider).fetchSnapshot(),
    );
  }

  Future<bool> saveEntry(SleepDiaryEntry entry) async {
    final snapshot = state.value;
    if (snapshot == null || !snapshot.isAuthenticated) {
      return false;
    }

    await ref.read(sleepDiaryRepositoryProvider).saveEntry(entry);

    final updated = snapshot.entries
        .where((e) => e.dateKey != entry.dateKey)
        .toList();
    updated.add(entry);
    updated.sort((a, b) => b.entryDate.compareTo(a.entryDate));

    state = AsyncData(
      SleepProgressSnapshot(
        isConfigured: snapshot.isConfigured,
        isAuthenticated: snapshot.isAuthenticated,
        entries: updated,
        completedCourseDays: snapshot.completedCourseDays,
        totalCourseDays: snapshot.totalCourseDays,
        completedRoutineChecks: snapshot.completedRoutineChecks,
        savedFavouritesCount: snapshot.savedFavouritesCount,
      ),
    );
    return true;
  }

  Future<bool> deleteEntry(DateTime entryDate) async {
    final snapshot = state.value;
    if (snapshot == null || !snapshot.isAuthenticated) {
      return false;
    }

    final key = SleepDiaryEntry.formatDateKey(entryDate);
    await ref.read(sleepDiaryRepositoryProvider).deleteEntry(entryDate);

    final updated = snapshot.entries
        .where((e) => e.dateKey != key)
        .toList(growable: false);

    state = AsyncData(
      SleepProgressSnapshot(
        isConfigured: snapshot.isConfigured,
        isAuthenticated: snapshot.isAuthenticated,
        entries: updated,
        completedCourseDays: snapshot.completedCourseDays,
        totalCourseDays: snapshot.totalCourseDays,
        completedRoutineChecks: snapshot.completedRoutineChecks,
        savedFavouritesCount: snapshot.savedFavouritesCount,
      ),
    );
    return true;
  }
}
