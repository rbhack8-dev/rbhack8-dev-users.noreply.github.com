/// Immutable data models backing the Phase 5 NIDRAQUELL Home Dashboard.
///
/// Every record is populated from Supabase tables — no hardcoded production
/// content is embedded in the app.
class HomeLessonItem {
  const HomeLessonItem({
    required this.id,
    required this.dayNumber,
    required this.title,
    required this.titleHi,
    required this.summary,
    required this.summaryHi,
    this.durationMinutes,
    this.isSample = false,
  });

  final String id;
  final int dayNumber;
  final String title;
  final String titleHi;
  final String summary;
  final String summaryHi;
  final int? durationMinutes;
  final bool isSample;

  String localizedTitle(bool isHindi) =>
      isHindi && titleHi.isNotEmpty ? titleHi : title;

  String localizedSummary(bool isHindi) =>
      isHindi && summaryHi.isNotEmpty ? summaryHi : summary;
}

class HomeTechniqueItem {
  const HomeTechniqueItem({
    required this.id,
    required this.category,
    required this.title,
    required this.titleHi,
    required this.summary,
    required this.summaryHi,
    this.durationMinutes,
    this.isSample = false,
  });

  final String id;
  final String category;
  final String title;
  final String titleHi;
  final String summary;
  final String summaryHi;
  final int? durationMinutes;
  final bool isSample;

  String localizedTitle(bool isHindi) =>
      isHindi && titleHi.isNotEmpty ? titleHi : title;

  String localizedSummary(bool isHindi) =>
      isHindi && summaryHi.isNotEmpty ? summaryHi : summary;
}

class HomeVideoItem {
  const HomeVideoItem({
    required this.id,
    required this.title,
    required this.titleHi,
    required this.description,
    this.durationSeconds,
    this.isSample = false,
  });

  final String id;
  final String title;
  final String titleHi;
  final String description;
  final int? durationSeconds;
  final bool isSample;

  String localizedTitle(bool isHindi) =>
      isHindi && titleHi.isNotEmpty ? titleHi : title;
}

class HomeAudioItem {
  const HomeAudioItem({
    required this.id,
    required this.title,
    required this.titleHi,
    required this.category,
    this.durationSeconds,
    this.isSample = false,
  });

  final String id;
  final String title;
  final String titleHi;
  final String category;
  final int? durationSeconds;
  final bool isSample;

  String localizedTitle(bool isHindi) =>
      isHindi && titleHi.isNotEmpty ? titleHi : title;
}

class HomeNutritionSummary {
  const HomeNutritionSummary({
    required this.planId,
    required this.name,
    required this.nameHi,
    required this.description,
    required this.descriptionHi,
    this.featuredMealTitle,
    this.featuredMealTitleHi,
    this.isSample = false,
  });

  final String planId;
  final String name;
  final String nameHi;
  final String description;
  final String descriptionHi;
  final String? featuredMealTitle;
  final String? featuredMealTitleHi;
  final bool isSample;

  String localizedName(bool isHindi) =>
      isHindi && nameHi.isNotEmpty ? nameHi : name;

  String localizedDescription(bool isHindi) =>
      isHindi && descriptionHi.isNotEmpty ? descriptionHi : description;

  String? localizedMeal(bool isHindi) {
    if (isHindi &&
        featuredMealTitleHi != null &&
        featuredMealTitleHi!.isNotEmpty) {
      return featuredMealTitleHi;
    }
    return featuredMealTitle;
  }
}

class HomeRoutineItem {
  const HomeRoutineItem({
    required this.id,
    required this.title,
    required this.titleHi,
    required this.timeWindow,
    this.durationMinutes,
    this.completedToday = false,
    this.isSample = false,
  });

  final String id;
  final String title;
  final String titleHi;
  final String timeWindow;
  final int? durationMinutes;
  final bool completedToday;
  final bool isSample;

  String localizedTitle(bool isHindi) =>
      isHindi && titleHi.isNotEmpty ? titleHi : title;

  HomeRoutineItem copyWith({bool? completedToday}) {
    return HomeRoutineItem(
      id: id,
      title: title,
      titleHi: titleHi,
      timeWindow: timeWindow,
      durationMinutes: durationMinutes,
      completedToday: completedToday ?? this.completedToday,
      isSample: isSample,
    );
  }
}

class WeeklyProgressSummary {
  const WeeklyProgressSummary({
    this.diaryEntriesLast7Days = 0,
    this.averageSleepQuality,
    this.completedRoutinesToday = 0,
    this.totalRoutinesToday = 0,
  });

  final int diaryEntriesLast7Days;
  final double? averageSleepQuality;
  final int completedRoutinesToday;
  final int totalRoutinesToday;
}

class HomeDashboardData {
  const HomeDashboardData({
    this.isConfigured = true,
    this.isAuthenticated = false,
    this.displayName = '',
    this.currentCourseDay = 1,
    this.totalCourseDays = 90,
    this.completedLessonsCount = 0,
    this.totalLessonsCount = 0,
    this.todayLesson,
    this.dailyTechnique,
    this.todayVideo,
    this.recommendedSounds = const [],
    this.nutritionSummary,
    this.dailyRoutines = const [],
    this.weeklySummary = const WeeklyProgressSummary(),
  });

  final bool isConfigured;
  final bool isAuthenticated;
  final String displayName;
  final int currentCourseDay;
  final int totalCourseDays;
  final int completedLessonsCount;
  final int totalLessonsCount;
  final HomeLessonItem? todayLesson;
  final HomeTechniqueItem? dailyTechnique;
  final HomeVideoItem? todayVideo;
  final List<HomeAudioItem> recommendedSounds;
  final HomeNutritionSummary? nutritionSummary;
  final List<HomeRoutineItem> dailyRoutines;
  final WeeklyProgressSummary weeklySummary;

  double get overallProgress {
    if (totalLessonsCount > 0) {
      return (completedLessonsCount / totalLessonsCount).clamp(0.0, 1.0);
    }
    return 0.0;
  }

  int get overallProgressPercent => (overallProgress * 100).round();

  bool get isEmpty =>
      todayLesson == null &&
      dailyTechnique == null &&
      todayVideo == null &&
      recommendedSounds.isEmpty &&
      nutritionSummary == null &&
      dailyRoutines.isEmpty;

  HomeDashboardData copyWith({
    List<HomeRoutineItem>? dailyRoutines,
    WeeklyProgressSummary? weeklySummary,
  }) {
    return HomeDashboardData(
      isConfigured: isConfigured,
      isAuthenticated: isAuthenticated,
      displayName: displayName,
      currentCourseDay: currentCourseDay,
      totalCourseDays: totalCourseDays,
      completedLessonsCount: completedLessonsCount,
      totalLessonsCount: totalLessonsCount,
      todayLesson: todayLesson,
      dailyTechnique: dailyTechnique,
      todayVideo: todayVideo,
      recommendedSounds: recommendedSounds,
      nutritionSummary: nutritionSummary,
      dailyRoutines: dailyRoutines ?? this.dailyRoutines,
      weeklySummary: weeklySummary ?? this.weeklySummary,
    );
  }
}
