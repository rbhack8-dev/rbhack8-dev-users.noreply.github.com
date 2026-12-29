enum NotificationCategory {
  dailyCourse('daily_course', 'Daily Course'),
  bedtime('bedtime', 'Bedtime'),
  routine('routine', 'Routine'),
  newContent('new_content', 'New Content'),
  subscription('subscription', 'Subscription'),
  milestone('milestone', 'Milestones');

  const NotificationCategory(this.dbValue, this.label);

  final String dbValue;
  final String label;

  static NotificationCategory fromDb(String? value) {
    for (final c in values) {
      if (c.dbValue == value) return c;
    }
    return NotificationCategory.dailyCourse;
  }
}

class AppNotification {
  const AppNotification({
    required this.id,
    required this.title,
    required this.body,
    required this.category,
    required this.isRead,
    this.scheduledFor,
    this.actionRoute,
    this.createdAt,
  });

  final String id;
  final String title;
  final String body;
  final String category;
  final bool isRead;
  final DateTime? scheduledFor;
  final String? actionRoute;
  final DateTime? createdAt;

  factory AppNotification.fromJson(Map<String, dynamic> json) {
    return AppNotification(
      id: json['id'] as String? ?? '',
      title: json['title'] as String? ?? '',
      body: json['body'] as String? ?? '',
      category: json['category'] as String? ?? 'reminder',
      isRead: json['is_read'] as bool? ?? false,
      scheduledFor: DateTime.tryParse(json['scheduled_for'] as String? ?? ''),
      actionRoute: json['action_route'] as String?,
      createdAt: DateTime.tryParse(json['created_at'] as String? ?? ''),
    );
  }
}

class NotificationSettings {
  const NotificationSettings({
    this.notificationsEnabled = true,
    this.timezone = 'Asia/Kolkata',
    this.quietHoursEnabled = true,
    this.quietHoursStartMinutes = 1350, // 22:30
    this.quietHoursEndMinutes = 420, // 07:00
    this.dailyCourseReminderEnabled = true,
    this.dailyCourseReminderMinutes = 540, // 09:00
    this.bedtimeReminderEnabled = true,
    this.bedtimeMinutes = 1350, // 22:30
    this.routineReminderEnabled = true,
    this.newContentEnabled = true,
    this.subscriptionEnabled = true,
    this.milestoneEnabled = true,
    this.maxDailyNotifications = 4,
    this.permissionStatus = 'unknown',
  });

  final bool notificationsEnabled;
  final String timezone;
  final bool quietHoursEnabled;
  final int quietHoursStartMinutes;
  final int quietHoursEndMinutes;
  final bool dailyCourseReminderEnabled;
  final int dailyCourseReminderMinutes;
  final bool bedtimeReminderEnabled;
  final int bedtimeMinutes;
  final bool routineReminderEnabled;
  final bool newContentEnabled;
  final bool subscriptionEnabled;
  final bool milestoneEnabled;
  final int maxDailyNotifications;
  final String permissionStatus;

  NotificationSettings copyWith({
    bool? notificationsEnabled,
    String? timezone,
    bool? quietHoursEnabled,
    int? quietHoursStartMinutes,
    int? quietHoursEndMinutes,
    bool? dailyCourseReminderEnabled,
    int? dailyCourseReminderMinutes,
    bool? bedtimeReminderEnabled,
    int? bedtimeMinutes,
    bool? routineReminderEnabled,
    bool? newContentEnabled,
    bool? subscriptionEnabled,
    bool? milestoneEnabled,
    int? maxDailyNotifications,
    String? permissionStatus,
  }) {
    return NotificationSettings(
      notificationsEnabled: notificationsEnabled ?? this.notificationsEnabled,
      timezone: timezone ?? this.timezone,
      quietHoursEnabled: quietHoursEnabled ?? this.quietHoursEnabled,
      quietHoursStartMinutes:
          quietHoursStartMinutes ?? this.quietHoursStartMinutes,
      quietHoursEndMinutes: quietHoursEndMinutes ?? this.quietHoursEndMinutes,
      dailyCourseReminderEnabled:
          dailyCourseReminderEnabled ?? this.dailyCourseReminderEnabled,
      dailyCourseReminderMinutes:
          dailyCourseReminderMinutes ?? this.dailyCourseReminderMinutes,
      bedtimeReminderEnabled:
          bedtimeReminderEnabled ?? this.bedtimeReminderEnabled,
      bedtimeMinutes: bedtimeMinutes ?? this.bedtimeMinutes,
      routineReminderEnabled:
          routineReminderEnabled ?? this.routineReminderEnabled,
      newContentEnabled: newContentEnabled ?? this.newContentEnabled,
      subscriptionEnabled: subscriptionEnabled ?? this.subscriptionEnabled,
      milestoneEnabled: milestoneEnabled ?? this.milestoneEnabled,
      maxDailyNotifications:
          maxDailyNotifications ?? this.maxDailyNotifications,
      permissionStatus: permissionStatus ?? this.permissionStatus,
    );
  }

  factory NotificationSettings.fromJson(Map<String, dynamic> json) {
    return NotificationSettings(
      notificationsEnabled: json['notifications_enabled'] as bool? ?? true,
      timezone: json['notification_timezone'] as String? ?? 'UTC',
      quietHoursEnabled: json['quiet_hours_enabled'] as bool? ?? true,
      quietHoursStartMinutes:
          (json['quiet_hours_start_minutes'] as num?)?.toInt() ?? 1350,
      quietHoursEndMinutes:
          (json['quiet_hours_end_minutes'] as num?)?.toInt() ?? 420,
      dailyCourseReminderEnabled:
          json['daily_course_reminder_enabled'] as bool? ?? true,
      dailyCourseReminderMinutes:
          (json['daily_course_reminder_minutes'] as num?)?.toInt() ?? 540,
      bedtimeReminderEnabled: json['bedtime_reminder_enabled'] as bool? ?? true,
      bedtimeMinutes: (json['bedtime_minutes'] as num?)?.toInt() ?? 1350,
      routineReminderEnabled: json['routine_reminder_enabled'] as bool? ?? true,
      newContentEnabled:
          json['new_content_notifications_enabled'] as bool? ?? true,
      subscriptionEnabled:
          json['subscription_notifications_enabled'] as bool? ?? true,
      milestoneEnabled:
          json['milestone_notifications_enabled'] as bool? ?? true,
      maxDailyNotifications:
          (json['max_daily_notifications'] as num?)?.toInt() ?? 4,
      permissionStatus:
          json['notification_permission_status'] as String? ?? 'unknown',
    );
  }

  Map<String, dynamic> toUpdateJson() {
    return {
      'notifications_enabled': notificationsEnabled,
      'notification_timezone': timezone,
      'quiet_hours_enabled': quietHoursEnabled,
      'quiet_hours_start_minutes': quietHoursStartMinutes,
      'quiet_hours_end_minutes': quietHoursEndMinutes,
      'daily_course_reminder_enabled': dailyCourseReminderEnabled,
      'daily_course_reminder_minutes': dailyCourseReminderMinutes,
      'bedtime_reminder_enabled': bedtimeReminderEnabled,
      'routine_reminder_enabled': routineReminderEnabled,
      'new_content_notifications_enabled': newContentEnabled,
      'subscription_notifications_enabled': subscriptionEnabled,
      'milestone_notifications_enabled': milestoneEnabled,
      'max_daily_notifications': maxDailyNotifications.clamp(1, 10),
      'notification_permission_status': permissionStatus,
    };
  }
}

/// Preview entry produced by [NotificationScheduler].
class ScheduledReminderPreview {
  const ScheduledReminderPreview({
    required this.category,
    required this.localMinutesOfDay,
    required this.timezone,
    required this.suppressedByQuietHours,
    required this.suppressedByDailyCap,
  });

  final NotificationCategory category;
  final int localMinutesOfDay;
  final String timezone;
  final bool suppressedByQuietHours;
  final bool suppressedByDailyCap;

  bool get willDeliver => !suppressedByQuietHours && !suppressedByDailyCap;
}

/// Pure, testable scheduling logic enforcing quiet hours, timezone formatting,
/// and anti-spam daily notification caps.
abstract final class NotificationScheduler {
  static const Map<String, Duration> timezoneOffsets = {
    'Asia/Kolkata': Duration(hours: 5, minutes: 30),
    'UTC': Duration.zero,
    'Europe/London': Duration.zero,
    'America/New_York': Duration(hours: -5),
    'America/Los_Angeles': Duration(hours: -8),
    'Asia/Dubai': Duration(hours: 4),
    'Asia/Singapore': Duration(hours: 8),
    'Australia/Sydney': Duration(hours: 10),
  };

  static String formatMinutes(int minutesOfDay) {
    final normalized = ((minutesOfDay % 1440) + 1440) % 1440;
    final h = normalized ~/ 60;
    final m = normalized % 60;
    final period = h >= 12 ? 'PM' : 'AM';
    final hour12 = h == 0 ? 12 : (h > 12 ? h - 12 : h);
    final mm = m.toString().padLeft(2, '0');
    return '$hour12:$mm $period';
  }

  /// Returns true when [minutesOfDay] falls inside [startMinutes, endMinutes).
  /// Properly handles overnight ranges such as 22:30 (1350) -> 07:00 (420).
  static bool isWithinQuietHours({
    required int minutesOfDay,
    required int startMinutes,
    required int endMinutes,
    required bool quietHoursEnabled,
  }) {
    if (!quietHoursEnabled) return false;
    final t = ((minutesOfDay % 1440) + 1440) % 1440;
    final s = ((startMinutes % 1440) + 1440) % 1440;
    final e = ((endMinutes % 1440) + 1440) % 1440;
    if (s == e) return false;
    if (s < e) {
      return t >= s && t < e;
    }
    // Overnight window: e.g. 22:30..23:59 or 00:00..06:59
    return t >= s || t < e;
  }

  /// Converts a local time-of-day in [timezone] to a UTC [DateTime] for [date].
  static DateTime toUtcScheduledTime({
    required DateTime localDate,
    required int localMinutesOfDay,
    required String timezone,
  }) {
    final offset = timezoneOffsets[timezone] ?? Duration.zero;
    final h = localMinutesOfDay ~/ 60;
    final m = localMinutesOfDay % 60;
    final wallUtc = DateTime.utc(
      localDate.year,
      localDate.month,
      localDate.day,
      h,
      m,
    );
    return wallUtc.subtract(offset);
  }

  /// Computes today's reminder schedule while applying quiet hours and daily cap.
  static List<ScheduledReminderPreview> buildDailyPreview(
    NotificationSettings settings,
  ) {
    if (!settings.notificationsEnabled) return const [];

    final candidates = <(NotificationCategory, int)>[];
    if (settings.dailyCourseReminderEnabled) {
      candidates.add((
        NotificationCategory.dailyCourse,
        settings.dailyCourseReminderMinutes,
      ));
    }
    if (settings.routineReminderEnabled) {
      // Evening wind-down routine reminder 60 min before bedtime.
      final routineMinutes = (settings.bedtimeMinutes - 60 + 1440) % 1440;
      candidates.add((NotificationCategory.routine, routineMinutes));
    }
    if (settings.bedtimeReminderEnabled) {
      // Gentle bedtime cue 30 min before preferred bedtime (outside default quiet hours).
      final bedtimeCue = (settings.bedtimeMinutes - 30 + 1440) % 1440;
      candidates.add((NotificationCategory.bedtime, bedtimeCue));
    }

    candidates.sort((a, b) => a.$2.compareTo(b.$2));

    var deliveredCount = 0;
    final results = <ScheduledReminderPreview>[];
    for (final (category, minutes) in candidates) {
      final quiet = isWithinQuietHours(
        minutesOfDay: minutes,
        startMinutes: settings.quietHoursStartMinutes,
        endMinutes: settings.quietHoursEndMinutes,
        quietHoursEnabled: settings.quietHoursEnabled,
      );
      final capped = !quiet && deliveredCount >= settings.maxDailyNotifications;
      if (!quiet && !capped) {
        deliveredCount++;
      }
      results.add(
        ScheduledReminderPreview(
          category: category,
          localMinutesOfDay: minutes,
          timezone: settings.timezone,
          suppressedByQuietHours: quiet,
          suppressedByDailyCap: capped,
        ),
      );
    }
    return results;
  }
}
