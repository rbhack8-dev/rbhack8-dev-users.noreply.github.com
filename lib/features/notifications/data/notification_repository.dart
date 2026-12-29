import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/config/supabase_config.dart';
import '../../../core/supabase/supabase_tables.dart';
import 'notification_models.dart';

final notificationRepositoryProvider = Provider<NotificationRepository>((ref) {
  final client = SupabaseConfig.isConfigured ? Supabase.instance.client : null;
  return NotificationRepository(client: client);
});

class NotificationRepository {
  NotificationRepository({this.client});

  final SupabaseClient? client;

  String? get _userId => client?.auth.currentUser?.id;

  Future<NotificationSettings> fetchSettings() async {
    final c = client;
    final uid = _userId;
    if (c == null || uid == null) {
      return const NotificationSettings();
    }

    final row = await c
        .from(SupabaseTables.userPreferences)
        .select(
          'notifications_enabled, notification_timezone, quiet_hours_enabled, '
          'quiet_hours_start_minutes, quiet_hours_end_minutes, '
          'daily_course_reminder_enabled, daily_course_reminder_minutes, '
          'bedtime_reminder_enabled, bedtime_minutes, routine_reminder_enabled, '
          'new_content_notifications_enabled, subscription_notifications_enabled, '
          'milestone_notifications_enabled, max_daily_notifications, '
          'notification_permission_status',
        )
        .eq('user_id', uid)
        .maybeSingle();

    if (row == null) return const NotificationSettings();
    return NotificationSettings.fromJson(Map<String, dynamic>.from(row));
  }

  Future<void> saveSettings(NotificationSettings settings) async {
    final c = client;
    final uid = _userId;
    if (c == null || uid == null) return;

    await c
        .from(SupabaseTables.userPreferences)
        .update(settings.toUpdateJson())
        .eq('user_id', uid);
  }

  Future<List<AppNotification>> fetchNotifications() async {
    final c = client;
    final uid = _userId;
    if (c == null || uid == null) return const [];

    final rows = await c
        .from(SupabaseTables.notifications)
        .select(
          'id, title, body, category, is_read, scheduled_for, action_route, created_at',
        )
        .eq('user_id', uid)
        .order('created_at', ascending: false)
        .limit(100);

    return rows
        .map((r) => AppNotification.fromJson(Map<String, dynamic>.from(r)))
        .toList();
  }

  Future<void> markAsRead(String notificationId) async {
    final c = client;
    final uid = _userId;
    if (c == null || uid == null) return;

    await c
        .from(SupabaseTables.notifications)
        .update({
          'is_read': true,
          'read_at': DateTime.now().toUtc().toIso8601String(),
        })
        .eq('id', notificationId)
        .eq('user_id', uid);
  }

  Future<void> markAllAsRead() async {
    final c = client;
    final uid = _userId;
    if (c == null || uid == null) return;

    await c
        .from(SupabaseTables.notifications)
        .update({
          'is_read': true,
          'read_at': DateTime.now().toUtc().toIso8601String(),
        })
        .eq('user_id', uid)
        .eq('is_read', false);
  }

  Future<void> deleteNotification(String notificationId) async {
    final c = client;
    final uid = _userId;
    if (c == null || uid == null) return;

    await c
        .from(SupabaseTables.notifications)
        .delete()
        .eq('id', notificationId)
        .eq('user_id', uid);
  }
}
