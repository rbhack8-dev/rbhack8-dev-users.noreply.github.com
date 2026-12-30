import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../auth/presentation/auth_controller.dart';
import '../../home/presentation/home_dashboard_controller.dart';
import '../../sleep_diary/presentation/sleep_diary_controller.dart';
import '../data/course_models.dart';
import '../data/course_repository.dart';

/// Manages async loading, refreshing, and lesson completion for the 90-day
/// Sleep Wellness Course.
class CourseController extends AsyncNotifier<CourseOverviewData> {
  @override
  Future<CourseOverviewData> build() {
    ref.watch(authControllerProvider.select((s) => s.user?.id));
    return ref.watch(courseRepositoryProvider).fetchCourseOverview();
  }

  Future<void> refresh() async {
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(
      () => ref.read(courseRepositoryProvider).fetchCourseOverview(),
    );
  }

  /// Marks an unlocked lesson as completed for authenticated users.
  /// Returns `false` if unauthenticated, locked, or persistence fails.
  Future<bool> markLessonComplete(CourseLesson lesson) async {
    final current = state.value;
    if (current == null || !current.isAuthenticated) return false;
    if (current.accessStateFor(lesson.id) == LessonAccessState.locked) {
      return false;
    }

    final nextCompleted = Set<String>.from(current.completedLessonIds)
      ..add(lesson.id);
    state = AsyncValue.data(
      current.copyWith(completedLessonIds: nextCompleted),
    );

    try {
      await ref
          .read(courseRepositoryProvider)
          .markLessonCompleted(
            therapyDayId: lesson.therapyDayId,
            lessonId: lesson.id,
          );
      // Keep Weekly Progress Report and Home Dashboard counts in sync immediately.
      ref.invalidate(sleepDiaryControllerProvider);
      ref.invalidate(homeDashboardProvider);
      return true;
    } catch (_) {
      state = AsyncValue.data(current);
      return false;
    }
  }
}

final courseControllerProvider =
    AsyncNotifierProvider<CourseController, CourseOverviewData>(
      CourseController.new,
    );
