import 'package:flutter/material.dart';

/// Immutable snapshot of user onboarding preferences persisted locally across
/// app restarts.
class OnboardingPreferences {
  const OnboardingPreferences({
    this.completed = false,
    this.sleepGoals = const [],
    this.bedtimeMinutes = 22 * 60 + 30,
    this.wakeTimeMinutes = 6 * 60 + 30,
    this.dietaryPreference,
    this.relaxationPreferences = const [],
    this.displayName = '',
    this.ageGroup,
  });

  final bool completed;
  final List<String> sleepGoals;
  final int bedtimeMinutes;
  final int wakeTimeMinutes;
  final String? dietaryPreference;
  final List<String> relaxationPreferences;
  final String displayName;
  final String? ageGroup;

  TimeOfDay get bedtime =>
      TimeOfDay(hour: bedtimeMinutes ~/ 60, minute: bedtimeMinutes % 60);

  TimeOfDay get wakeTime =>
      TimeOfDay(hour: wakeTimeMinutes ~/ 60, minute: wakeTimeMinutes % 60);

  /// Computes the duration between bedtime and wake-up time across midnight.
  Duration get estimatedSleepDuration {
    var diff = wakeTimeMinutes - bedtimeMinutes;
    if (diff <= 0) {
      diff += 24 * 60;
    }
    return Duration(minutes: diff);
  }

  OnboardingPreferences copyWith({
    bool? completed,
    List<String>? sleepGoals,
    int? bedtimeMinutes,
    int? wakeTimeMinutes,
    String? dietaryPreference,
    List<String>? relaxationPreferences,
    String? displayName,
    String? ageGroup,
    bool clearAgeGroup = false,
  }) {
    return OnboardingPreferences(
      completed: completed ?? this.completed,
      sleepGoals: sleepGoals ?? this.sleepGoals,
      bedtimeMinutes: bedtimeMinutes ?? this.bedtimeMinutes,
      wakeTimeMinutes: wakeTimeMinutes ?? this.wakeTimeMinutes,
      dietaryPreference: dietaryPreference ?? this.dietaryPreference,
      relaxationPreferences:
          relaxationPreferences ?? this.relaxationPreferences,
      displayName: displayName ?? this.displayName,
      ageGroup: clearAgeGroup ? null : (ageGroup ?? this.ageGroup),
    );
  }
}
