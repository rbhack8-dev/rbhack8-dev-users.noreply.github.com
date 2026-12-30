import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/l10n/app_locale_provider.dart';
import '../../../core/l10n/app_strings.dart';
import '../../../core/responsive/responsive_layout.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../shared/widgets/nidraquell_button.dart';
import '../../../shared/widgets/nidraquell_card.dart';
import '../../../shared/widgets/nidraquell_empty_state.dart';
import '../../../shared/widgets/nidraquell_error_view.dart';
import '../../../shared/widgets/nidraquell_loading_indicator.dart';
import '../data/notification_models.dart';
import 'notification_controller.dart';

class NotificationsScreen extends ConsumerStatefulWidget {
  const NotificationsScreen({super.key});

  @override
  ConsumerState<NotificationsScreen> createState() =>
      _NotificationsScreenState();
}

class _NotificationsScreenState extends ConsumerState<NotificationsScreen> {
  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      ref.read(notificationControllerProvider.notifier).load();
    });
  }

  Future<void> _pickMinutes(
    BuildContext context, {
    required int initialMinutes,
    required ValueChanged<int> onPicked,
  }) async {
    final initial = TimeOfDay(
      hour: (initialMinutes ~/ 60) % 24,
      minute: initialMinutes % 60,
    );
    final picked = await showTimePicker(context: context, initialTime: initial);
    if (picked != null) {
      onPicked(picked.hour * 60 + picked.minute);
    }
  }

  @override
  Widget build(BuildContext context) {
    final locale = ref.watch(appLocaleProvider);
    final strings = AppStrings.of(locale);
    final state = ref.watch(notificationControllerProvider);
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: Text(strings.notificationsTitle),
          bottom: TabBar(
            tabs: [
              Tab(
                text: state.unreadCount > 0
                    ? '${strings.notificationsInboxTab} (${state.unreadCount})'
                    : strings.notificationsInboxTab,
              ),
              Tab(text: strings.notificationsScheduleTab),
            ],
          ),
        ),
        body: state.isLoading
            ? const Center(child: NidraquellLoadingIndicator())
            : TabBarView(
                children: [
                  _buildInboxTab(context, state, strings, scheme, textTheme),
                  _buildScheduleTab(context, state, strings, scheme, textTheme),
                ],
              ),
      ),
    );
  }

  Widget _buildInboxTab(
    BuildContext context,
    NotificationState state,
    AppStrings strings,
    ColorScheme scheme,
    TextTheme textTheme,
  ) {
    return ResponsiveContentContainer(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (state.unreadCount > 0)
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                onPressed: () => ref
                    .read(notificationControllerProvider.notifier)
                    .markAllAsRead(),
                child: const Text('Mark all read'),
              ),
            ),
          if (state.error != null) ...[
            NidraquellErrorView(
              title: 'Could not load notifications',
              message: state.error!,
              retryLabel: 'Retry',
              onRetry: () =>
                  ref.read(notificationControllerProvider.notifier).load(),
            ),
            const SizedBox(height: AppSpacing.md),
          ],
          Expanded(
            child: state.items.isEmpty
                ? const NidraquellEmptyState(
                    title: 'All caught up',
                    message: 'Course reminders, milestones, and subscription alerts will appear here.',
                    icon: Icons.notifications_none_rounded,
                  )
                : ListView.separated(
                    itemCount: state.items.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 8),
                    itemBuilder: (context, index) {
                      final n = state.items[index];
                      return NidraquellCard(
                        child: ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: Icon(
                            n.isRead
                                ? Icons.notifications_none_rounded
                                : Icons.notifications_active_rounded,
                            color: n.isRead ? scheme.outline : scheme.secondary,
                          ),
                          title: Text(n.title, style: textTheme.titleMedium),
                          subtitle: Text(n.body, style: textTheme.bodySmall),
                          trailing: IconButton(
                            icon: const Icon(Icons.delete_outline_rounded),
                            onPressed: () => ref
                                .read(notificationControllerProvider.notifier)
                                .deleteItem(n.id),
                          ),
                          onTap: () {
                            if (!n.isRead) {
                              ref
                                  .read(notificationControllerProvider.notifier)
                                  .markAsRead(n.id);
                            }
                            final route = n.actionRoute;
                            if (route != null && route.startsWith('/')) {
                              context.push(route);
                            }
                          },
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildScheduleTab(
    BuildContext context,
    NotificationState state,
    AppStrings strings,
    ColorScheme scheme,
    TextTheme textTheme,
  ) {
    final s = state.settings;
    final notifier = ref.read(notificationControllerProvider.notifier);
    final preview = state.dailyPreview;

    return SingleChildScrollView(
      child: ResponsiveContentContainer(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            NidraquellCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.shield_outlined, color: scheme.secondary),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: Text(
                          'Permission Status: ${s.permissionStatus.toUpperCase()}',
                          style: textTheme.titleMedium,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Notifications are optional and respect quiet hours and your daily cap. System push permission can be updated in device settings.',
                    style: textTheme.bodySmall,
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Wrap(
                    spacing: 8,
                    children: [
                      OutlinedButton(
                        onPressed: () => notifier.updateLocalSettings(
                          s.copyWith(permissionStatus: 'granted'),
                        ),
                        child: const Text('Allow Reminders'),
                      ),
                      TextButton(
                        onPressed: () => notifier.updateLocalSettings(
                          s.copyWith(permissionStatus: 'denied'),
                        ),
                        child: const Text('Keep Off'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            NidraquellCard(
              padding: EdgeInsets.zero,
              child: Column(
                children: [
                  SwitchListTile(
                    title: const Text('Enable Notifications'),
                    subtitle: const Text(
                      'Master switch for all NIDRAQUELL reminders',
                    ),
                    value: s.notificationsEnabled,
                    onChanged: (v) => notifier.updateLocalSettings(
                      s.copyWith(notificationsEnabled: v),
                    ),
                  ),
                  const Divider(),
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 8,
                    ),
                    child: DropdownButtonFormField<String>(
                      initialValue:
                          NotificationScheduler.timezoneOffsets.containsKey(
                            s.timezone,
                          )
                          ? s.timezone
                          : 'UTC',
                      decoration: const InputDecoration(
                        labelText: 'Time Zone',
                        border: OutlineInputBorder(),
                      ),
                      items: NotificationScheduler.timezoneOffsets.keys
                          .map(
                            (tz) =>
                                DropdownMenuItem(value: tz, child: Text(tz)),
                          )
                          .toList(),
                      onChanged: (val) {
                        if (val != null) {
                          notifier.updateLocalSettings(
                            s.copyWith(timezone: val),
                          );
                        }
                      },
                    ),
                  ),
                  const Divider(),
                  SwitchListTile(
                    title: const Text('Respect Quiet Hours'),
                    subtitle: Text(
                      '${NotificationScheduler.formatMinutes(s.quietHoursStartMinutes)} – ${NotificationScheduler.formatMinutes(s.quietHoursEndMinutes)}',
                    ),
                    value: s.quietHoursEnabled,
                    onChanged: (v) => notifier.updateLocalSettings(
                      s.copyWith(quietHoursEnabled: v),
                    ),
                  ),
                  if (s.quietHoursEnabled)
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 4,
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: OutlinedButton(
                              onPressed: () => _pickMinutes(
                                context,
                                initialMinutes: s.quietHoursStartMinutes,
                                onPicked: (m) => notifier.updateLocalSettings(
                                  s.copyWith(quietHoursStartMinutes: m),
                                ),
                              ),
                              child: Text(
                                'Start: ${NotificationScheduler.formatMinutes(s.quietHoursStartMinutes)}',
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: OutlinedButton(
                              onPressed: () => _pickMinutes(
                                context,
                                initialMinutes: s.quietHoursEndMinutes,
                                onPicked: (m) => notifier.updateLocalSettings(
                                  s.copyWith(quietHoursEndMinutes: m),
                                ),
                              ),
                              child: Text(
                                'End: ${NotificationScheduler.formatMinutes(s.quietHoursEndMinutes)}',
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  const Divider(),
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 8,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Max Daily Notifications: ${s.maxDailyNotifications}',
                          style: textTheme.titleSmall,
                        ),
                        Slider(
                          min: 1,
                          max: 10,
                          divisions: 9,
                          value: s.maxDailyNotifications.toDouble(),
                          label: '${s.maxDailyNotifications}',
                          onChanged: (v) => notifier.updateLocalSettings(
                            s.copyWith(maxDailyNotifications: v.round()),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            NidraquellCard(
              padding: EdgeInsets.zero,
              child: Column(
                children: [
                  SwitchListTile(
                    title: const Text('Daily Course Reminder'),
                    subtitle: Text(
                      NotificationScheduler.formatMinutes(
                        s.dailyCourseReminderMinutes,
                      ),
                    ),
                    value: s.dailyCourseReminderEnabled,
                    onChanged: (v) => notifier.updateLocalSettings(
                      s.copyWith(dailyCourseReminderEnabled: v),
                    ),
                    secondary: IconButton(
                      icon: const Icon(Icons.schedule_rounded),
                      onPressed: () => _pickMinutes(
                        context,
                        initialMinutes: s.dailyCourseReminderMinutes,
                        onPicked: (m) => notifier.updateLocalSettings(
                          s.copyWith(dailyCourseReminderMinutes: m),
                        ),
                      ),
                    ),
                  ),
                  const Divider(),
                  SwitchListTile(
                    title: const Text('Bedtime Reminder'),
                    subtitle: const Text('30 minutes before preferred bedtime'),
                    value: s.bedtimeReminderEnabled,
                    onChanged: (v) => notifier.updateLocalSettings(
                      s.copyWith(bedtimeReminderEnabled: v),
                    ),
                  ),
                  const Divider(),
                  SwitchListTile(
                    title: const Text('Evening Routine Reminder'),
                    subtitle: const Text('60 minutes before preferred bedtime'),
                    value: s.routineReminderEnabled,
                    onChanged: (v) => notifier.updateLocalSettings(
                      s.copyWith(routineReminderEnabled: v),
                    ),
                  ),
                  const Divider(),
                  SwitchListTile(
                    title: const Text('New Content Alerts'),
                    value: s.newContentEnabled,
                    onChanged: (v) => notifier.updateLocalSettings(
                      s.copyWith(newContentEnabled: v),
                    ),
                  ),
                  const Divider(),
                  SwitchListTile(
                    title: const Text('Subscription Alerts'),
                    value: s.subscriptionEnabled,
                    onChanged: (v) => notifier.updateLocalSettings(
                      s.copyWith(subscriptionEnabled: v),
                    ),
                  ),
                  const Divider(),
                  SwitchListTile(
                    title: const Text('Course Milestone Alerts'),
                    value: s.milestoneEnabled,
                    onChanged: (v) => notifier.updateLocalSettings(
                      s.copyWith(milestoneEnabled: v),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            NidraquellCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Daily Schedule Preview (${s.timezone})',
                    style: textTheme.titleMedium,
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  if (preview.isEmpty)
                    Text(
                      'No daily reminders scheduled.',
                      style: textTheme.bodySmall,
                    )
                  else
                    ...preview.map(
                      (p) => Padding(
                        padding: const EdgeInsets.only(bottom: 6),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(
                                '${p.category.label} · ${NotificationScheduler.formatMinutes(p.localMinutesOfDay)}',
                                style: textTheme.bodyMedium,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            Chip(
                              label: Text(
                                p.suppressedByQuietHours
                                    ? 'Quiet Hours'
                                    : p.suppressedByDailyCap
                                    ? 'Daily Cap'
                                    : 'Scheduled',
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ),
            if (state.message != null) ...[
              const SizedBox(height: AppSpacing.sm),
              Text(
                state.message!,
                style: textTheme.bodySmall?.copyWith(color: scheme.secondary),
              ),
            ],
            const SizedBox(height: AppSpacing.md),
            NidraquellButton(
              label: strings.save,
              variant: NidraquellButtonVariant.gold,
              fullWidth: true,
              isLoading: state.isSaving,
              onPressed: notifier.saveSettings,
            ),
            const SizedBox(height: AppSpacing.lg),
          ],
        ),
      ),
    );
  }
}
