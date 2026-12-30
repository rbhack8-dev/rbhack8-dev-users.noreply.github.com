import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/storage/preferences_provider.dart';
import '../data/onboarding_preferences.dart';

abstract final class _Keys {
  static const completed = 'nidraquell_onboarding_completed';
  static const goals = 'nidraquell_sleep_goals';
  static const bedtime = 'nidraquell_bedtime_minutes';
  static const wakeTime = 'nidraquell_wake_minutes';
  static const diet = 'nidraquell_dietary_preference';
  static const relaxation = 'nidraquell_relaxation_preferences';
  static const displayName = 'nidraquell_display_name';
  static const ageGroup = 'nidraquell_age_group';
}

/// Manages onboarding selections and persists them via `SharedPreferences`.
class OnboardingController extends Notifier<OnboardingPreferences> {
  @override
  OnboardingPreferences build() {
    final prefs = ref.watch(sharedPreferencesProvider);
    if (prefs == null) return const OnboardingPreferences();

    return OnboardingPreferences(
      completed: prefs.getBool(_Keys.completed) ?? false,
      sleepGoals: prefs.getStringList(_Keys.goals) ?? const [],
      bedtimeMinutes: prefs.getInt(_Keys.bedtime) ?? (22 * 60 + 30),
      wakeTimeMinutes: prefs.getInt(_Keys.wakeTime) ?? (6 * 60 + 30),
      dietaryPreference: prefs.getString(_Keys.diet),
      relaxationPreferences: prefs.getStringList(_Keys.relaxation) ?? const [],
      displayName: prefs.getString(_Keys.displayName) ?? '',
      ageGroup: prefs.getString(_Keys.ageGroup),
    );
  }

  Future<void> toggleSleepGoal(String goalId) async {
    final next = List<String>.from(state.sleepGoals);
    if (next.contains(goalId)) {
      next.remove(goalId);
    } else {
      next.add(goalId);
    }
    state = state.copyWith(sleepGoals: next);
    await ref.read(sharedPreferencesProvider)?.setStringList(_Keys.goals, next);
  }

  Future<void> setBedtime(TimeOfDay time) async {
    final minutes = time.hour * 60 + time.minute;
    state = state.copyWith(bedtimeMinutes: minutes);
    await ref.read(sharedPreferencesProvider)?.setInt(_Keys.bedtime, minutes);
  }

  Future<void> setWakeTime(TimeOfDay time) async {
    final minutes = time.hour * 60 + time.minute;
    state = state.copyWith(wakeTimeMinutes: minutes);
    await ref.read(sharedPreferencesProvider)?.setInt(_Keys.wakeTime, minutes);
  }

  Future<void> setDietaryPreference(String dietId) async {
    state = state.copyWith(dietaryPreference: dietId);
    await ref.read(sharedPreferencesProvider)?.setString(_Keys.diet, dietId);
  }

  Future<void> toggleRelaxationPreference(String prefId) async {
    final next = List<String>.from(state.relaxationPreferences);
    if (next.contains(prefId)) {
      next.remove(prefId);
    } else {
      next.add(prefId);
    }
    state = state.copyWith(relaxationPreferences: next);
    await ref
        .read(sharedPreferencesProvider)
        ?.setStringList(_Keys.relaxation, next);
  }

  Future<void> saveProfile({
    required String displayName,
    String? ageGroup,
  }) async {
    final trimmed = displayName.trim();
    state = state.copyWith(
      displayName: trimmed,
      ageGroup: ageGroup,
      clearAgeGroup: ageGroup == null,
    );
    final prefs = ref.read(sharedPreferencesProvider);
    await prefs?.setString(_Keys.displayName, trimmed);
    if (ageGroup != null) {
      await prefs?.setString(_Keys.ageGroup, ageGroup);
    } else {
      await prefs?.remove(_Keys.ageGroup);
    }
  }

  Future<void> completeOnboarding() async {
    state = state.copyWith(completed: true);
    await ref.read(sharedPreferencesProvider)?.setBool(_Keys.completed, true);
  }

  Future<void> resetOnboarding() async {
    state = const OnboardingPreferences();
    final prefs = ref.read(sharedPreferencesProvider);
    if (prefs == null) return;
    await Future.wait([
      prefs.setBool(_Keys.completed, false),
      prefs.remove(_Keys.goals),
      prefs.remove(_Keys.bedtime),
      prefs.remove(_Keys.wakeTime),
      prefs.remove(_Keys.diet),
      prefs.remove(_Keys.relaxation),
      prefs.remove(_Keys.displayName),
      prefs.remove(_Keys.ageGroup),
    ]);
  }
}

final onboardingControllerProvider =
    NotifierProvider<OnboardingController, OnboardingPreferences>(
      OnboardingController.new,
    );
