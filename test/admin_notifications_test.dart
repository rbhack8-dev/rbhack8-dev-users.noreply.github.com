import 'package:flutter_test/flutter_test.dart';
import 'package:somniva_app/features/admin/data/admin_models.dart';
import 'package:somniva_app/features/notifications/data/notification_models.dart';

void main() {
  group('AdminRole permissions', () {
    test('owner has full permissions including role deletion and publish', () {
      expect(AdminRole.owner.canManageUsersAndRoles, isTrue);
      expect(AdminRole.owner.canDeleteRoles, isTrue);
      expect(AdminRole.owner.canPublishContent, isTrue);
      expect(AdminRole.owner.canEditContent, isTrue);
      expect(AdminRole.owner.canReviewCultural, isTrue);
      expect(AdminRole.owner.canReviewNutrition, isTrue);
      expect(AdminRole.owner.canManageSupport, isTrue);
    });

    test(
      'administrator can publish and manage roles but cannot delete roles',
      () {
        expect(AdminRole.administrator.canManageUsersAndRoles, isTrue);
        expect(AdminRole.administrator.canDeleteRoles, isFalse);
        expect(AdminRole.administrator.canPublishContent, isTrue);
        expect(AdminRole.administrator.canEditContent, isTrue);
        expect(AdminRole.administrator.canManageSupport, isTrue);
      },
    );

    test(
      'content editor can edit and review but cannot publish or manage users',
      () {
        expect(AdminRole.contentEditor.canEditContent, isTrue);
        expect(AdminRole.contentEditor.canReviewSafety, isTrue);
        expect(AdminRole.contentEditor.canPublishContent, isFalse);
        expect(AdminRole.contentEditor.canManageUsersAndRoles, isFalse);
        expect(AdminRole.contentEditor.canManageSupport, isFalse);
      },
    );

    test('cultural reviewer only reviews cultural/safety content', () {
      expect(AdminRole.culturalReviewer.canReviewCultural, isTrue);
      expect(AdminRole.culturalReviewer.canReviewSafety, isTrue);
      expect(AdminRole.culturalReviewer.canReviewNutrition, isFalse);
      expect(AdminRole.culturalReviewer.canPublishContent, isFalse);
      expect(AdminRole.culturalReviewer.canEditContent, isFalse);
      expect(
        AdminSection.nutrition.isVisibleFor(AdminRole.culturalReviewer),
        isFalse,
      );
      expect(
        AdminSection.traditions.isVisibleFor(AdminRole.culturalReviewer),
        isTrue,
      );
    });

    test('nutrition reviewer only reviews nutrition/safety content', () {
      expect(AdminRole.nutritionReviewer.canReviewNutrition, isTrue);
      expect(AdminRole.nutritionReviewer.canReviewSafety, isTrue);
      expect(AdminRole.nutritionReviewer.canReviewCultural, isFalse);
      expect(AdminRole.nutritionReviewer.canPublishContent, isFalse);
      expect(
        AdminSection.nutrition.isVisibleFor(AdminRole.nutritionReviewer),
        isTrue,
      );
      expect(
        AdminSection.traditions.isVisibleFor(AdminRole.nutritionReviewer),
        isFalse,
      );
    });

    test('support staff can triage feedback and view subscriptions only', () {
      expect(AdminRole.supportStaff.canManageSupport, isTrue);
      expect(AdminRole.supportStaff.canViewSubscriptions, isTrue);
      expect(AdminRole.supportStaff.canEditContent, isFalse);
      expect(AdminRole.supportStaff.canPublishContent, isFalse);
      expect(AdminRole.supportStaff.canReviewSafety, isFalse);
      expect(
        AdminSection.feedback.isVisibleFor(AdminRole.supportStaff),
        isTrue,
      );
      expect(
        AdminSection.subscriptions.isVisibleFor(AdminRole.supportStaff),
        isTrue,
      );
      expect(
        AdminSection.lessons.isVisibleFor(AdminRole.supportStaff),
        isFalse,
      );
    });

    test('AdminRole.fromDb maps all 6 roles and rejects unknown values', () {
      expect(AdminRole.fromDb('owner'), AdminRole.owner);
      expect(AdminRole.fromDb('administrator'), AdminRole.administrator);
      expect(AdminRole.fromDb('content_editor'), AdminRole.contentEditor);
      expect(AdminRole.fromDb('cultural_reviewer'), AdminRole.culturalReviewer);
      expect(
        AdminRole.fromDb('nutrition_reviewer'),
        AdminRole.nutritionReviewer,
      );
      expect(AdminRole.fromDb('support_staff'), AdminRole.supportStaff);
      expect(AdminRole.fromDb('superadmin'), isNull);
    });

    test('AdminAnalytics parses aggregate RPC response cleanly', () {
      final a = AdminAnalytics.fromJson({
        'total_users': 42,
        'active_subscriptions_standard': 10,
        'active_subscriptions_premium': 5,
        'published_traditions': 6,
        'total_traditions': 6,
        'published_techniques': 12,
        'total_techniques': 15,
        'pending_reviews': 3,
        'open_feedback': 2,
      });
      expect(a.totalUsers, 42);
      expect(a.activeStandardSubscriptions, 10);
      expect(a.activePremiumSubscriptions, 5);
      expect(a.publishedTechniques, 12);
      expect(a.totalTechniques, 15);
      expect(a.pendingReviews, 3);
      expect(a.openFeedback, 2);
    });
  });

  group('NotificationScheduler', () {
    test('detects overnight quiet hours (22:30 to 07:00)', () {
      expect(
        NotificationScheduler.isWithinQuietHours(
          minutesOfDay: 23 * 60,
          startMinutes: 22 * 60 + 30,
          endMinutes: 7 * 60,
          quietHoursEnabled: true,
        ),
        isTrue,
      );
      expect(
        NotificationScheduler.isWithinQuietHours(
          minutesOfDay: 6 * 60 + 59,
          startMinutes: 22 * 60 + 30,
          endMinutes: 7 * 60,
          quietHoursEnabled: true,
        ),
        isTrue,
      );
      expect(
        NotificationScheduler.isWithinQuietHours(
          minutesOfDay: 7 * 60,
          startMinutes: 22 * 60 + 30,
          endMinutes: 7 * 60,
          quietHoursEnabled: true,
        ),
        isFalse,
      );
      expect(
        NotificationScheduler.isWithinQuietHours(
          minutesOfDay: 23 * 60,
          startMinutes: 22 * 60 + 30,
          endMinutes: 7 * 60,
          quietHoursEnabled: false,
        ),
        isFalse,
      );
    });

    test('converts Asia/Kolkata local reminder time to UTC accurately', () {
      final utc = NotificationScheduler.toUtcScheduledTime(
        localDate: DateTime(2026, 12, 29),
        localMinutesOfDay: 9 * 60, // 09:00 IST
        timezone: 'Asia/Kolkata',
      );
      expect(utc.hour, 3);
      expect(utc.minute, 30);
    });

    test('enforces daily notification cap and quiet hours in preview', () {
      const settings = NotificationSettings(
        notificationsEnabled: true,
        quietHoursEnabled: true,
        quietHoursStartMinutes: 22 * 60 + 30,
        quietHoursEndMinutes: 7 * 60,
        dailyCourseReminderEnabled: true,
        dailyCourseReminderMinutes: 6 * 60, // Inside quiet hours
        bedtimeReminderEnabled: true,
        routineReminderEnabled: true,
        bedtimeMinutes: 22 * 60 + 30, // routine 21:30, bedtime cue 22:00
        maxDailyNotifications: 1,
      );

      final preview = NotificationScheduler.buildDailyPreview(settings);
      expect(preview.length, 3);
      // 06:00 course reminder suppressed by quiet hours
      expect(preview[0].suppressedByQuietHours, isTrue);
      // 21:30 routine reminder delivered
      expect(preview[1].willDeliver, isTrue);
      // 22:00 bedtime cue suppressed by daily cap (1)
      expect(preview[2].suppressedByDailyCap, isTrue);
    });

    test('master switch disables all daily previews', () {
      const settings = NotificationSettings(notificationsEnabled: false);
      expect(NotificationScheduler.buildDailyPreview(settings), isEmpty);
    });

    test('NotificationSettings round-trips through JSON', () {
      const original = NotificationSettings(
        timezone: 'Asia/Kolkata',
        quietHoursEnabled: true,
        quietHoursStartMinutes: 1380,
        quietHoursEndMinutes: 450,
        maxDailyNotifications: 3,
        permissionStatus: 'granted',
      );
      final json = original.toUpdateJson();
      final decoded = NotificationSettings.fromJson(json);
      expect(decoded.timezone, 'Asia/Kolkata');
      expect(decoded.quietHoursStartMinutes, 1380);
      expect(decoded.quietHoursEndMinutes, 450);
      expect(decoded.maxDailyNotifications, 3);
      expect(decoded.permissionStatus, 'granted');
    });
  });
}
