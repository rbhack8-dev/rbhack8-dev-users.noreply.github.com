import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/notification_models.dart';
import '../data/notification_repository.dart';

class NotificationState {
  const NotificationState({
    this.isLoading = false,
    this.isSaving = false,
    this.settings = const NotificationSettings(),
    this.items = const [],
    this.error,
    this.message,
  });

  final bool isLoading;
  final bool isSaving;
  final NotificationSettings settings;
  final List<AppNotification> items;
  final String? error;
  final String? message;

  int get unreadCount => items.where((n) => !n.isRead).length;

  List<ScheduledReminderPreview> get dailyPreview =>
      NotificationScheduler.buildDailyPreview(settings);

  NotificationState copyWith({
    bool? isLoading,
    bool? isSaving,
    NotificationSettings? settings,
    List<AppNotification>? items,
    String? error,
    String? message,
    bool clearError = false,
    bool clearMessage = false,
  }) {
    return NotificationState(
      isLoading: isLoading ?? this.isLoading,
      isSaving: isSaving ?? this.isSaving,
      settings: settings ?? this.settings,
      items: items ?? this.items,
      error: clearError ? null : (error ?? this.error),
      message: clearMessage ? null : (message ?? this.message),
    );
  }
}

final notificationControllerProvider =
    NotifierProvider<NotificationController, NotificationState>(
      NotificationController.new,
    );

class NotificationController extends Notifier<NotificationState> {
  NotificationRepository get _repo => ref.read(notificationRepositoryProvider);

  @override
  NotificationState build() => const NotificationState();

  Future<void> load() async {
    state = state.copyWith(
      isLoading: true,
      clearError: true,
      clearMessage: true,
    );
    try {
      final results = await Future.wait([
        _repo.fetchSettings(),
        _repo.fetchNotifications(),
      ]);
      state = state.copyWith(
        isLoading: false,
        settings: results[0] as NotificationSettings,
        items: results[1] as List<AppNotification>,
      );
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
    }
  }

  void updateLocalSettings(NotificationSettings updated) {
    state = state.copyWith(settings: updated, clearMessage: true);
  }

  Future<void> saveSettings() async {
    state = state.copyWith(
      isSaving: true,
      clearError: true,
      clearMessage: true,
    );
    try {
      await _repo.saveSettings(state.settings);
      state = state.copyWith(
        isSaving: false,
        message: 'Notification preferences saved.',
      );
    } catch (e) {
      state = state.copyWith(isSaving: false, error: e.toString());
    }
  }

  Future<void> markAsRead(String id) async {
    try {
      await _repo.markAsRead(id);
      state = state.copyWith(
        items: state.items
            .map(
              (n) => n.id == id
                  ? AppNotification(
                      id: n.id,
                      title: n.title,
                      body: n.body,
                      category: n.category,
                      isRead: true,
                      scheduledFor: n.scheduledFor,
                      actionRoute: n.actionRoute,
                      createdAt: n.createdAt,
                    )
                  : n,
            )
            .toList(),
      );
    } catch (e) {
      state = state.copyWith(error: e.toString());
    }
  }

  Future<void> markAllAsRead() async {
    try {
      await _repo.markAllAsRead();
      state = state.copyWith(
        items: state.items
            .map(
              (n) => AppNotification(
                id: n.id,
                title: n.title,
                body: n.body,
                category: n.category,
                isRead: true,
                scheduledFor: n.scheduledFor,
                actionRoute: n.actionRoute,
                createdAt: n.createdAt,
              ),
            )
            .toList(),
      );
    } catch (e) {
      state = state.copyWith(error: e.toString());
    }
  }

  Future<void> deleteItem(String id) async {
    try {
      await _repo.deleteNotification(id);
      state = state.copyWith(
        items: state.items.where((n) => n.id != id).toList(),
      );
    } catch (e) {
      state = state.copyWith(error: e.toString());
    }
  }
}
