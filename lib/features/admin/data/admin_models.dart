/// Staff roles enforced server-side by `public.admin_role_members` and RLS.
enum AdminRole {
  owner('owner', 'Owner'),
  administrator('administrator', 'Administrator'),
  contentEditor('content_editor', 'Content Editor'),
  culturalReviewer('cultural_reviewer', 'Cultural Reviewer'),
  nutritionReviewer('nutrition_reviewer', 'Nutrition Reviewer'),
  supportStaff('support_staff', 'Support Staff');

  const AdminRole(this.dbValue, this.displayLabel);

  final String dbValue;
  final String displayLabel;

  static AdminRole? fromDb(String? value) {
    if (value == null || value.isEmpty) return null;
    for (final role in values) {
      if (role.dbValue == value) return role;
    }
    return null;
  }

  /// Mirrors backend `app_internal.can_manage_roles` / `is_admin`.
  bool get canManageUsersAndRoles => this == owner || this == administrator;

  /// Only Owners can delete role assignments.
  bool get canDeleteRoles => this == owner;

  /// Mirrors backend `app_internal.can_publish_content`.
  bool get canPublishContent => this == owner || this == administrator;

  /// Mirrors backend `app_internal.can_edit_content`.
  bool get canEditContent =>
      this == owner || this == administrator || this == contentEditor;

  /// Mirrors backend `app_internal.can_review_content`.
  bool get canReviewSafety =>
      this == owner ||
      this == administrator ||
      this == contentEditor ||
      this == culturalReviewer ||
      this == nutritionReviewer;

  bool get canReviewCultural =>
      this == owner || this == administrator || this == culturalReviewer;

  bool get canReviewNutrition =>
      this == owner || this == administrator || this == nutritionReviewer;

  /// Mirrors backend `app_internal.can_manage_support`.
  bool get canManageSupport =>
      this == owner || this == administrator || this == supportStaff;

  bool get canViewSubscriptions =>
      this == owner || this == administrator || this == supportStaff;

  bool get canViewAnalytics => true;
}

/// Sections available in the NIDRAQUELL Admin Console.
enum AdminSection {
  analytics('Analytics'),
  users('Users & Roles'),
  traditions('Traditions'),
  techniques('Techniques'),
  course('90-Day Course'),
  lessons('Lessons'),
  videos('Videos'),
  audio('Audio Tracks'),
  nutrition('Nutrition'),
  translations('EN/HI Translations'),
  evidence('Evidence Refs'),
  reviews('Safety Reviews'),
  subscriptions('Subscriptions'),
  feedback('User Feedback');

  const AdminSection(this.label);
  final String label;

  bool isVisibleFor(AdminRole role) {
    return switch (this) {
      AdminSection.analytics => role.canViewAnalytics,
      AdminSection.users => role.canManageUsersAndRoles,
      AdminSection.traditions ||
      AdminSection.techniques ||
      AdminSection.course ||
      AdminSection.lessons ||
      AdminSection.videos ||
      AdminSection.audio ||
      AdminSection.translations ||
      AdminSection.evidence => role.canEditContent || role.canReviewCultural,
      AdminSection.nutrition => role.canEditContent || role.canReviewNutrition,
      AdminSection.reviews => role.canReviewSafety,
      AdminSection.subscriptions => role.canViewSubscriptions,
      AdminSection.feedback => role.canManageSupport,
    };
  }
}

/// Aggregate, PII-free dashboard analytics returned by `get_admin_analytics`.
class AdminAnalytics {
  const AdminAnalytics({
    required this.totalUsers,
    required this.activeStandardSubscriptions,
    required this.activePremiumSubscriptions,
    required this.publishedTraditions,
    required this.totalTraditions,
    required this.publishedTechniques,
    required this.totalTechniques,
    required this.publishedTherapyDays,
    required this.totalTherapyDays,
    required this.publishedLessons,
    required this.totalLessons,
    required this.publishedVideos,
    required this.totalVideos,
    required this.publishedAudio,
    required this.totalAudio,
    required this.publishedMeals,
    required this.totalMeals,
    required this.pendingReviews,
    required this.openFeedback,
    required this.unreadNotifications,
  });

  final int totalUsers;
  final int activeStandardSubscriptions;
  final int activePremiumSubscriptions;
  final int publishedTraditions;
  final int totalTraditions;
  final int publishedTechniques;
  final int totalTechniques;
  final int publishedTherapyDays;
  final int totalTherapyDays;
  final int publishedLessons;
  final int totalLessons;
  final int publishedVideos;
  final int totalVideos;
  final int publishedAudio;
  final int totalAudio;
  final int publishedMeals;
  final int totalMeals;
  final int pendingReviews;
  final int openFeedback;
  final int unreadNotifications;

  factory AdminAnalytics.fromJson(Map<String, dynamic> json) {
    int readInt(String key) => (json[key] as num?)?.toInt() ?? 0;
    return AdminAnalytics(
      totalUsers: readInt('total_users'),
      activeStandardSubscriptions: readInt('active_subscriptions_standard'),
      activePremiumSubscriptions: readInt('active_subscriptions_premium'),
      publishedTraditions: readInt('published_traditions'),
      totalTraditions: readInt('total_traditions'),
      publishedTechniques: readInt('published_techniques'),
      totalTechniques: readInt('total_techniques'),
      publishedTherapyDays: readInt('published_therapy_days'),
      totalTherapyDays: readInt('total_therapy_days'),
      publishedLessons: readInt('published_lessons'),
      totalLessons: readInt('total_lessons'),
      publishedVideos: readInt('published_videos'),
      totalVideos: readInt('total_videos'),
      publishedAudio: readInt('published_audio'),
      totalAudio: readInt('total_audio'),
      publishedMeals: readInt('published_meals'),
      totalMeals: readInt('total_meals'),
      pendingReviews: readInt('pending_reviews'),
      openFeedback: readInt('open_feedback'),
      unreadNotifications: readInt('unread_notifications'),
    );
  }
}

/// Generic content row displayed in the Admin Console.
class AdminContentItem {
  const AdminContentItem({
    required this.id,
    required this.entityType,
    required this.title,
    required this.subtitle,
    required this.isPublished,
    this.locale,
    this.updatedAt,
    this.metadata = const {},
  });

  final String id;
  final String entityType;
  final String title;
  final String subtitle;
  final bool isPublished;
  final String? locale;
  final DateTime? updatedAt;
  final Map<String, dynamic> metadata;
}

class AdminRoleMember {
  const AdminRoleMember({
    required this.id,
    required this.userId,
    required this.role,
    required this.isActive,
    required this.notes,
    this.createdAt,
  });

  final String id;
  final String userId;
  final AdminRole role;
  final bool isActive;
  final String notes;
  final DateTime? createdAt;

  factory AdminRoleMember.fromJson(Map<String, dynamic> json) {
    return AdminRoleMember(
      id: json['id'] as String? ?? '',
      userId: json['user_id'] as String? ?? '',
      role: AdminRole.fromDb(json['role'] as String?) ?? AdminRole.supportStaff,
      isActive: json['is_active'] as bool? ?? true,
      notes: json['notes'] as String? ?? '',
      createdAt: DateTime.tryParse(json['created_at'] as String? ?? ''),
    );
  }
}

class AdminReviewItem {
  const AdminReviewItem({
    required this.id,
    required this.entityType,
    required this.entityId,
    required this.reviewDomain,
    required this.status,
    required this.reviewNotes,
    this.reviewedAt,
    this.updatedAt,
  });

  final String id;
  final String entityType;
  final String entityId;
  final String reviewDomain;
  final String status;
  final String reviewNotes;
  final DateTime? reviewedAt;
  final DateTime? updatedAt;

  factory AdminReviewItem.fromJson(Map<String, dynamic> json) {
    return AdminReviewItem(
      id: json['id'] as String? ?? '',
      entityType: json['entity_type'] as String? ?? '',
      entityId: json['entity_id'] as String? ?? '',
      reviewDomain: json['review_domain'] as String? ?? 'safety',
      status: json['status'] as String? ?? 'draft',
      reviewNotes: json['review_notes'] as String? ?? '',
      reviewedAt: DateTime.tryParse(json['reviewed_at'] as String? ?? ''),
      updatedAt: DateTime.tryParse(json['updated_at'] as String? ?? ''),
    );
  }
}

class AdminFeedbackItem {
  const AdminFeedbackItem({
    required this.id,
    required this.userId,
    required this.category,
    required this.message,
    required this.status,
    this.rating,
    this.createdAt,
  });

  final String id;
  final String userId;
  final String category;
  final String message;
  final String status;
  final int? rating;
  final DateTime? createdAt;

  factory AdminFeedbackItem.fromJson(Map<String, dynamic> json) {
    return AdminFeedbackItem(
      id: json['id'] as String? ?? '',
      userId: json['user_id'] as String? ?? '',
      category: json['category'] as String? ?? 'general',
      message: json['message'] as String? ?? '',
      status: json['status'] as String? ?? 'new',
      rating: (json['rating'] as num?)?.toInt(),
      createdAt: DateTime.tryParse(json['created_at'] as String? ?? ''),
    );
  }
}

class AdminSubscriptionSummary {
  const AdminSubscriptionSummary({
    required this.id,
    required this.userId,
    required this.planCode,
    required this.status,
    required this.provider,
    this.currentPeriodEnd,
  });

  final String id;
  final String userId;
  final String planCode;
  final String status;
  final String provider;
  final DateTime? currentPeriodEnd;

  factory AdminSubscriptionSummary.fromJson(Map<String, dynamic> json) {
    return AdminSubscriptionSummary(
      id: json['id'] as String? ?? '',
      userId: json['user_id'] as String? ?? '',
      planCode: json['plan_code'] as String? ?? 'free',
      status: json['status'] as String? ?? 'inactive',
      provider: json['provider'] as String? ?? 'razorpay',
      currentPeriodEnd: DateTime.tryParse(
        json['current_period_end'] as String? ?? '',
      ),
    );
  }
}
