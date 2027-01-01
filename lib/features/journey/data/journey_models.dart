import 'package:flutter/foundation.dart';

/// Standalone breathing/relaxation video row from `public.daily_relaxation_videos`.
@immutable
class DailyRelaxationVideo {
  const DailyRelaxationVideo({
    required this.id,
    required this.videoOrder,
    required this.title,
    required this.description,
    required this.videoUrl,
    required this.durationSeconds,
    this.isActive = true,
  });

  final String id;
  final int videoOrder;
  final String title;
  final String description;
  final String videoUrl;
  final int durationSeconds;
  final bool isActive;

  factory DailyRelaxationVideo.fromMap(Map<String, dynamic> map) {
    return DailyRelaxationVideo(
      id: map['id'] as String,
      videoOrder: (map['video_order'] as num?)?.toInt() ?? 1,
      title: (map['title'] as String?) ?? '',
      description: (map['description'] as String?) ?? '',
      videoUrl: (map['video_url'] as String?) ?? '',
      durationSeconds: (map['duration_seconds'] as num?)?.toInt() ?? 300,
      isActive: (map['is_active'] as bool?) ?? true,
    );
  }
}

/// One day (1–90) from `public.journey_days`.
@immutable
class JourneyDayRecord {
  const JourneyDayRecord({
    required this.id,
    required this.dayNumber,
    required this.traditionCategory,
    required this.traditionTitle,
    required this.traditionVideoUrl,
    required this.relaxationTitle,
    required this.relaxationVideoUrl,
    required this.hypnosisTitle,
    required this.hypnosisVideoUrl,
    required this.isFreeTrial,
    this.culturalHistory = '',
    this.modernAdaptation = '',
    this.safetyInformation = '',
  });

  final String id;
  final int dayNumber;
  final String traditionCategory;
  final String traditionTitle;
  final String traditionVideoUrl;
  final String relaxationTitle;
  final String relaxationVideoUrl;
  final String hypnosisTitle;
  final String hypnosisVideoUrl;
  final bool isFreeTrial;
  final String culturalHistory;
  final String modernAdaptation;
  final String safetyInformation;

  factory JourneyDayRecord.fromMap(Map<String, dynamic> map) {
    return JourneyDayRecord(
      id: map['id'] as String,
      dayNumber: (map['day_number'] as num?)?.toInt() ?? 1,
      traditionCategory: (map['tradition_category'] as String?) ?? 'Yoga Nidra',
      traditionTitle: (map['tradition_title'] as String?) ?? '',
      traditionVideoUrl: (map['tradition_video_url'] as String?) ?? '',
      relaxationTitle: (map['relaxation_title'] as String?) ?? '',
      relaxationVideoUrl: (map['relaxation_video_url'] as String?) ?? '',
      hypnosisTitle: (map['hypnosis_title'] as String?) ?? '',
      hypnosisVideoUrl: (map['hypnosis_video_url'] as String?) ?? '',
      isFreeTrial: (map['is_free_trial'] as bool?) ?? false,
      culturalHistory: (map['cultural_history'] as String?) ?? '',
      modernAdaptation: (map['modern_adaptation'] as String?) ?? '',
      safetyInformation: (map['safety_information'] as String?) ?? '',
    );
  }
}

/// Selectable sound row from `public.sleeping_sounds`.
@immutable
class SleepingSoundRecord {
  const SleepingSoundRecord({
    required this.id,
    required this.slug,
    required this.title,
    required this.category,
    required this.audioUrl,
    required this.durationSeconds,
    required this.isFreeTrial,
    required this.sortOrder,
  });

  final String id;
  final String slug;
  final String title;
  final String category;
  final String audioUrl;
  final int durationSeconds;
  final bool isFreeTrial;
  final int sortOrder;

  factory SleepingSoundRecord.fromMap(Map<String, dynamic> map) {
    return SleepingSoundRecord(
      id: map['id'] as String,
      slug: (map['slug'] as String?) ?? '',
      title: (map['title'] as String?) ?? '',
      category: (map['category'] as String?) ?? 'Ambient',
      audioUrl: (map['audio_url'] as String?) ?? '',
      durationSeconds: (map['duration_seconds'] as num?)?.toInt() ?? 900,
      isFreeTrial: (map['is_free_trial'] as bool?) ?? true,
      sortOrder: (map['sort_order'] as num?)?.toInt() ?? 1,
    );
  }
}

/// One meal/supplement row from `public.daily_nutrition_plans`.
@immutable
class DailyNutritionPlanItem {
  const DailyNutritionPlanItem({
    required this.id,
    required this.dayNumber,
    required this.mealType,
    required this.dietPreference,
    required this.title,
    required this.description,
    required this.items,
  });

  final String id;
  final int dayNumber;
  final String mealType; // breakfast, lunch, dinner, supplement
  final String dietPreference; // veg, non_veg, both
  final String title;
  final String description;
  final List<String> items;

  String get mealLabel => switch (mealType) {
    'breakfast' => 'Breakfast',
    'lunch' => 'Lunch',
    'dinner' => 'Dinner',
    'supplement' => 'Evening Supplement & Hydration',
    _ => mealType,
  };

  factory DailyNutritionPlanItem.fromMap(Map<String, dynamic> map) {
    final rawItems = map['items'];
    return DailyNutritionPlanItem(
      id: map['id'] as String,
      dayNumber: (map['day_number'] as num?)?.toInt() ?? 1,
      mealType: (map['meal_type'] as String?) ?? 'breakfast',
      dietPreference: (map['diet_preference'] as String?) ?? 'both',
      title: (map['title'] as String?) ?? '',
      description: (map['description'] as String?) ?? '',
      items: rawItems is List
          ? rawItems.map((e) => e.toString()).toList(growable: false)
          : const [],
    );
  }
}

/// User completion row from `public.user_journey_progress`.
@immutable
class UserJourneyProgressRecord {
  const UserJourneyProgressRecord({
    required this.dayNumber,
    required this.completedAt,
    this.traditionDone = true,
    this.relaxationDone = true,
    this.soundDone = true,
    this.hypnosisDone = true,
    this.nutritionDone = true,
  });

  final int dayNumber;
  final DateTime completedAt;
  final bool traditionDone;
  final bool relaxationDone;
  final bool soundDone;
  final bool hypnosisDone;
  final bool nutritionDone;

  factory UserJourneyProgressRecord.fromMap(Map<String, dynamic> map) {
    return UserJourneyProgressRecord(
      dayNumber: (map['day_number'] as num?)?.toInt() ?? 1,
      completedAt:
          DateTime.tryParse((map['completed_at'] as String?) ?? '') ??
          DateTime.now(),
      traditionDone: (map['tradition_done'] as bool?) ?? false,
      relaxationDone: (map['relaxation_done'] as bool?) ?? false,
      soundDone: (map['sound_done'] as bool?) ?? false,
      hypnosisDone: (map['hypnosis_done'] as bool?) ?? false,
      nutritionDone: (map['nutrition_done'] as bool?) ?? false,
    );
  }
}

/// Aggregated state for the 90-Day Journey.
@immutable
class JourneySnapshot {
  const JourneySnapshot({
    this.days = const [],
    this.completedDays = const {},
    this.sounds = const [],
    this.isAuthenticated = false,
  });

  final List<JourneyDayRecord> days;
  final Map<int, UserJourneyProgressRecord> completedDays;
  final List<SleepingSoundRecord> sounds;
  final bool isAuthenticated;

  bool isCompleted(int dayNumber) => completedDays.containsKey(dayNumber);

  /// Sequential unlock: Day 1 is always unlocked; Day X unlocks once Day X-1 is completed.
  bool isSequentiallyUnlocked(int dayNumber) {
    if (dayNumber <= 1) return true;
    return completedDays.containsKey(dayNumber - 1);
  }

  /// Next day number to focus (1..90).
  int get currentDayNumber {
    for (var d = 1; d <= 90; d++) {
      if (!completedDays.containsKey(d)) return d;
    }
    return 90;
  }

  int get completedCount => completedDays.length;
}
