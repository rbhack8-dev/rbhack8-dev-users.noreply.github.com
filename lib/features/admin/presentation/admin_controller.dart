import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/admin_models.dart';
import '../data/admin_repository.dart';

class AdminState {
  const AdminState({
    this.isLoading = false,
    this.isSubmitting = false,
    this.staffRole,
    this.selectedSection = AdminSection.analytics,
    this.analytics,
    this.contentItems = const [],
    this.roleMembers = const [],
    this.reviews = const [],
    this.feedback = const [],
    this.subscriptions = const [],
    this.error,
    this.message,
  });

  final bool isLoading;
  final bool isSubmitting;
  final AdminRole? staffRole;
  final AdminSection selectedSection;
  final AdminAnalytics? analytics;
  final List<AdminContentItem> contentItems;
  final List<AdminRoleMember> roleMembers;
  final List<AdminReviewItem> reviews;
  final List<AdminFeedbackItem> feedback;
  final List<AdminSubscriptionSummary> subscriptions;
  final String? error;
  final String? message;

  bool get isAuthorized => staffRole != null;

  List<AdminSection> get visibleSections {
    final role = staffRole;
    if (role == null) return const [];
    return AdminSection.values.where((s) => s.isVisibleFor(role)).toList();
  }

  AdminState copyWith({
    bool? isLoading,
    bool? isSubmitting,
    AdminRole? staffRole,
    AdminSection? selectedSection,
    AdminAnalytics? analytics,
    List<AdminContentItem>? contentItems,
    List<AdminRoleMember>? roleMembers,
    List<AdminReviewItem>? reviews,
    List<AdminFeedbackItem>? feedback,
    List<AdminSubscriptionSummary>? subscriptions,
    String? error,
    String? message,
    bool clearError = false,
    bool clearMessage = false,
  }) {
    return AdminState(
      isLoading: isLoading ?? this.isLoading,
      isSubmitting: isSubmitting ?? this.isSubmitting,
      staffRole: staffRole ?? this.staffRole,
      selectedSection: selectedSection ?? this.selectedSection,
      analytics: analytics ?? this.analytics,
      contentItems: contentItems ?? this.contentItems,
      roleMembers: roleMembers ?? this.roleMembers,
      reviews: reviews ?? this.reviews,
      feedback: feedback ?? this.feedback,
      subscriptions: subscriptions ?? this.subscriptions,
      error: clearError ? null : (error ?? this.error),
      message: clearMessage ? null : (message ?? this.message),
    );
  }
}

final adminControllerProvider = NotifierProvider<AdminController, AdminState>(
  AdminController.new,
);

class AdminController extends Notifier<AdminState> {
  AdminRepository get _repo => ref.read(adminRepositoryProvider);

  @override
  AdminState build() => const AdminState();

  Future<void> initialize() async {
    state = state.copyWith(
      isLoading: true,
      clearError: true,
      clearMessage: true,
    );
    try {
      final role = await _repo.fetchCurrentStaffRole();
      if (role == null) {
        state = state.copyWith(isLoading: false, staffRole: null);
        return;
      }
      final analytics = await _repo.fetchAnalytics();
      state = state.copyWith(
        isLoading: false,
        staffRole: role,
        analytics: analytics,
        selectedSection: AdminSection.analytics,
      );
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
    }
  }

  Future<void> selectSection(AdminSection section) async {
    final role = state.staffRole;
    if (role == null || !section.isVisibleFor(role)) return;

    state = state.copyWith(
      selectedSection: section,
      isLoading: true,
      clearError: true,
      clearMessage: true,
    );

    try {
      switch (section) {
        case AdminSection.analytics:
          final analytics = await _repo.fetchAnalytics();
          state = state.copyWith(isLoading: false, analytics: analytics);
        case AdminSection.users:
          final members = await _repo.fetchRoleMembers();
          state = state.copyWith(isLoading: false, roleMembers: members);
        case AdminSection.reviews:
          final reviews = await _repo.fetchContentReviews();
          state = state.copyWith(isLoading: false, reviews: reviews);
        case AdminSection.feedback:
          final feedback = await _repo.fetchFeedback();
          state = state.copyWith(isLoading: false, feedback: feedback);
        case AdminSection.subscriptions:
          final subs = await _repo.fetchSubscriptions();
          state = state.copyWith(isLoading: false, subscriptions: subs);
        default:
          final items = await _repo.fetchContentSection(section);
          state = state.copyWith(isLoading: false, contentItems: items);
      }
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
    }
  }

  Future<void> togglePublish(AdminContentItem item) async {
    final role = state.staffRole;
    if (role == null || !role.canPublishContent) {
      state = state.copyWith(
        error: 'Only Owners and Administrators can publish or unpublish.',
      );
      return;
    }

    state = state.copyWith(
      isSubmitting: true,
      clearError: true,
      clearMessage: true,
    );
    try {
      final target = !item.isPublished;
      final ok = await _repo.setContentPublished(
        entityType: item.entityType,
        entityId: item.id,
        isPublished: target,
      );
      if (ok) {
        final items = await _repo.fetchContentSection(state.selectedSection);
        final analytics = await _repo.fetchAnalytics();
        state = state.copyWith(
          isSubmitting: false,
          contentItems: items,
          analytics: analytics,
          message: target ? 'Content published.' : 'Content unpublished.',
        );
      } else {
        state = state.copyWith(
          isSubmitting: false,
          error: 'No record was updated.',
        );
      }
    } catch (e) {
      state = state.copyWith(isSubmitting: false, error: e.toString());
    }
  }

  Future<void> updateReview({
    required String reviewId,
    required String status,
    required String notes,
  }) async {
    state = state.copyWith(
      isSubmitting: true,
      clearError: true,
      clearMessage: true,
    );
    try {
      await _repo.updateReviewStatus(
        reviewId: reviewId,
        status: status,
        notes: notes,
      );
      final reviews = await _repo.fetchContentReviews();
      state = state.copyWith(
        isSubmitting: false,
        reviews: reviews,
        message: 'Review updated to $status.',
      );
    } catch (e) {
      state = state.copyWith(isSubmitting: false, error: e.toString());
    }
  }

  Future<void> updateFeedback({
    required String feedbackId,
    required String status,
  }) async {
    state = state.copyWith(
      isSubmitting: true,
      clearError: true,
      clearMessage: true,
    );
    try {
      await _repo.updateFeedbackStatus(feedbackId: feedbackId, status: status);
      final feedback = await _repo.fetchFeedback();
      state = state.copyWith(
        isSubmitting: false,
        feedback: feedback,
        message: 'Feedback marked as $status.',
      );
    } catch (e) {
      state = state.copyWith(isSubmitting: false, error: e.toString());
    }
  }

  Future<void> assignRole({
    required String userId,
    required AdminRole role,
    String notes = '',
  }) async {
    state = state.copyWith(
      isSubmitting: true,
      clearError: true,
      clearMessage: true,
    );
    try {
      await _repo.upsertRoleMember(userId: userId, role: role, notes: notes);
      final members = await _repo.fetchRoleMembers();
      state = state.copyWith(
        isSubmitting: false,
        roleMembers: members,
        message: 'Assigned ${role.displayLabel} role.',
      );
    } catch (e) {
      state = state.copyWith(isSubmitting: false, error: e.toString());
    }
  }
}
