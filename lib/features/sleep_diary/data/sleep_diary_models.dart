import 'package:flutter/foundation.dart';

/// Optional self-reported sleep diary entry mapped from `public.sleep_diaries`.
///
/// All sleep durations and ratings are explicitly labelled as self-reported
/// or calculated estimates — never clinical diagnoses.
@immutable
class SleepDiaryEntry {
  const SleepDiaryEntry({
    this.id,
    required this.entryDate,
    this.bedtime,
    this.wakeTime,
    this.sleepDurationMinutes,
    this.durationIsCalculated = false,
    this.sleepQuality,
    this.morningEnergy,
    this.nightAwakenings,
    this.relaxationCompleted = false,
    this.routineCompleted = false,
    this.courseCompleted = false,
    this.entryTimezone = 'UTC',
    this.notes = '',
  });

  final String? id;
  final DateTime entryDate; // Local calendar date (year, month, day)
  final DateTime? bedtime;
  final DateTime? wakeTime;
  final int? sleepDurationMinutes;
  final bool durationIsCalculated;
  final int? sleepQuality; // 1..5 optional
  final int? morningEnergy; // 1..5 optional
  final int? nightAwakenings; // >= 0 optional
  final bool relaxationCompleted;
  final bool routineCompleted;
  final bool courseCompleted;
  final String entryTimezone;
  final String notes;

  /// Calculates overnight sleep duration in minutes from bedtime and wake-up time.
  /// Handles midnight rollover and timezone offsets using UTC instants.
  static int? calculateDurationMinutes({
    required DateTime? bedtime,
    required DateTime? wakeTime,
  }) {
    if (bedtime == null || wakeTime == null) return null;
    var diff = wakeTime.toUtc().difference(bedtime.toUtc()).inMinutes;
    if (diff < 0) {
      diff += 24 * 60;
    }
    if (diff < 0 || diff > 24 * 60) return null;
    return diff;
  }

  /// Date key in `YYYY-MM-DD` format using the entry's calendar date.
  static String formatDateKey(DateTime date) {
    final y = date.year.toString().padLeft(4, '0');
    final m = date.month.toString().padLeft(2, '0');
    final d = date.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  String get dateKey => formatDateKey(entryDate);

  String get durationLabel {
    final mins = sleepDurationMinutes;
    if (mins == null) return '—';
    final h = mins ~/ 60;
    final m = mins % 60;
    return '${h}h ${m.toString().padLeft(2, '0')}m';
  }

  double? get durationHours =>
      sleepDurationMinutes == null ? null : sleepDurationMinutes! / 60.0;

  factory SleepDiaryEntry.fromMap(Map<String, dynamic> map) {
    final rawDate = map['entry_date'] as String? ?? '';
    final parsedDate = DateTime.tryParse(rawDate) ?? DateTime.now();
    final dateOnly = DateTime(
      parsedDate.year,
      parsedDate.month,
      parsedDate.day,
    );

    final bedtimeRaw = map['bedtime'] as String?;
    final wakeRaw = map['wake_time'] as String?;

    return SleepDiaryEntry(
      id: map['id'] as String?,
      entryDate: dateOnly,
      bedtime: bedtimeRaw != null
          ? DateTime.tryParse(bedtimeRaw)?.toLocal()
          : null,
      wakeTime: wakeRaw != null ? DateTime.tryParse(wakeRaw)?.toLocal() : null,
      sleepDurationMinutes: map['sleep_duration_minutes'] as int?,
      durationIsCalculated: map['duration_is_calculated'] as bool? ?? false,
      sleepQuality: map['sleep_quality'] as int?,
      morningEnergy: map['morning_energy'] as int?,
      nightAwakenings: map['night_awakenings'] as int?,
      relaxationCompleted: map['relaxation_completed'] as bool? ?? false,
      routineCompleted: map['routine_completed'] as bool? ?? false,
      courseCompleted: map['course_completed'] as bool? ?? false,
      entryTimezone: map['entry_timezone'] as String? ?? 'UTC',
      notes: map['notes'] as String? ?? '',
    );
  }

  Map<String, dynamic> toUpsertMap(String userId) {
    return {
      'user_id': userId,
      'entry_date': dateKey,
      'bedtime': bedtime?.toUtc().toIso8601String(),
      'wake_time': wakeTime?.toUtc().toIso8601String(),
      'sleep_duration_minutes': sleepDurationMinutes,
      'duration_is_calculated': durationIsCalculated,
      'sleep_quality': sleepQuality,
      'morning_energy': morningEnergy,
      'night_awakenings': nightAwakenings,
      'relaxation_completed': relaxationCompleted,
      'routine_completed': routineCompleted,
      'course_completed': courseCompleted,
      'entry_timezone': entryTimezone,
      'notes': notes,
    };
  }
}

/// Aggregated report statistics for Weekly, Monthly, or 90-Day End-of-Programme.
@immutable
class SleepProgressReport {
  const SleepProgressReport({
    required this.periodDays,
    required this.loggedDays,
    required this.missingDays,
    this.avgDurationMinutes,
    this.avgSleepQuality,
    this.avgMorningEnergy,
    this.avgNightAwakenings,
    required this.relaxationDays,
    required this.routineDays,
    required this.courseDaysLogged,
  });

  final int periodDays;
  final int loggedDays;
  final int missingDays;
  final double? avgDurationMinutes;
  final double? avgSleepQuality;
  final double? avgMorningEnergy;
  final double? avgNightAwakenings;
  final int relaxationDays;
  final int routineDays;
  final int courseDaysLogged;

  double get loggingConsistency =>
      periodDays <= 0 ? 0.0 : (loggedDays / periodDays).clamp(0.0, 1.0);

  double get routineConsistency =>
      loggedDays <= 0 ? 0.0 : (routineDays / loggedDays).clamp(0.0, 1.0);

  String get formattedAvgDuration {
    final mins = avgDurationMinutes?.round();
    if (mins == null) return '—';
    return '${mins ~/ 60}h ${(mins % 60).toString().padLeft(2, '0')}m';
  }

  /// Builds an accurate report over the trailing [periodDays] ending on [anchorDate].
  /// Missing entries are counted honestly and excluded from averages.
  static SleepProgressReport build({
    required List<SleepDiaryEntry> entries,
    required int periodDays,
    DateTime? anchorDate,
  }) {
    final end = anchorDate ?? DateTime.now();
    final endDate = DateTime(end.year, end.month, end.day);
    final startDate = endDate.subtract(Duration(days: periodDays - 1));

    final inRange = entries.where((e) {
      final d = DateTime(e.entryDate.year, e.entryDate.month, e.entryDate.day);
      return !d.isBefore(startDate) && !d.isAfter(endDate);
    }).toList();

    double? averageOf(Iterable<int> values) {
      var sum = 0;
      var count = 0;
      for (final v in values) {
        sum += v;
        count++;
      }
      if (count == 0) return null;
      return sum / count;
    }

    final durations = inRange
        .map((e) => e.sleepDurationMinutes)
        .whereType<int>();
    final qualities = inRange.map((e) => e.sleepQuality).whereType<int>();
    final energies = inRange.map((e) => e.morningEnergy).whereType<int>();
    final awakenings = inRange.map((e) => e.nightAwakenings).whereType<int>();

    final loggedDays = inRange.length;
    final missingDays = (periodDays - loggedDays).clamp(0, periodDays);

    return SleepProgressReport(
      periodDays: periodDays,
      loggedDays: loggedDays,
      missingDays: missingDays,
      avgDurationMinutes: averageOf(durations),
      avgSleepQuality: averageOf(qualities),
      avgMorningEnergy: averageOf(energies),
      avgNightAwakenings: averageOf(awakenings),
      relaxationDays: inRange.where((e) => e.relaxationCompleted).length,
      routineDays: inRange.where((e) => e.routineCompleted).length,
      courseDaysLogged: inRange.where((e) => e.courseCompleted).length,
    );
  }
}

/// Complete snapshot powering Sleep Diary and Progress Dashboard.
@immutable
class SleepProgressSnapshot {
  const SleepProgressSnapshot({
    this.isConfigured = true,
    this.isAuthenticated = false,
    this.entries = const [],
    this.completedCourseDays = 0,
    this.totalCourseDays = 90,
    this.completedRoutineChecks = 0,
    this.savedFavouritesCount = 0,
  });

  final bool isConfigured;
  final bool isAuthenticated;
  final List<SleepDiaryEntry> entries;
  final int completedCourseDays;
  final int totalCourseDays;
  final int completedRoutineChecks;
  final int savedFavouritesCount;

  double get courseCompletionFraction => totalCourseDays <= 0
      ? 0.0
      : (completedCourseDays / totalCourseDays).clamp(0.0, 1.0);

  SleepDiaryEntry? entryForDate(DateTime date) {
    final key = SleepDiaryEntry.formatDateKey(date);
    for (final e in entries) {
      if (e.dateKey == key) return e;
    }
    return null;
  }

  SleepProgressReport weeklyReport({DateTime? anchorDate}) =>
      SleepProgressReport.build(
        entries: entries,
        periodDays: 7,
        anchorDate: anchorDate,
      );

  SleepProgressReport monthlyReport({DateTime? anchorDate}) =>
      SleepProgressReport.build(
        entries: entries,
        periodDays: 30,
        anchorDate: anchorDate,
      );

  SleepProgressReport endOfProgrammeReport({DateTime? anchorDate}) =>
      SleepProgressReport.build(
        entries: entries,
        periodDays: 90,
        anchorDate: anchorDate,
      );
}
