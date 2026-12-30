import 'package:flutter/foundation.dart';

/// Supported NIDRAQUELL membership tiers.
enum SubscriptionTier {
  free('free'),
  standard('standard'),
  premium('premium');

  const SubscriptionTier(this.dbValue);
  final String dbValue;

  static SubscriptionTier fromDb(String? raw) {
    for (final value in SubscriptionTier.values) {
      if (value.dbValue == raw) return value;
    }
    return SubscriptionTier.free;
  }
}

/// Server-configurable plan metadata from `public.subscription_plans`.
@immutable
class SubscriptionPlanRecord {
  const SubscriptionPlanRecord({
    required this.planCode,
    required this.displayName,
    this.displayNameHi = '',
    this.description = '',
    this.descriptionHi = '',
    this.priceMinor = 0,
    this.currency = 'INR',
    this.billingPeriodDays = 90,
    this.isExperimentalPricing = true,
    this.razorpayPlanId,
    this.aiHourlyLimit = 5,
    this.features = const [],
    this.featuresHi = const [],
  });

  final SubscriptionTier planCode;
  final String displayName;
  final String displayNameHi;
  final String description;
  final String descriptionHi;
  final int priceMinor;
  final String currency;
  final int billingPeriodDays;
  final bool isExperimentalPricing;
  final String? razorpayPlanId;
  final int aiHourlyLimit;
  final List<String> features;
  final List<String> featuresHi;

  String localizedName({required bool isHindi}) =>
      isHindi && displayNameHi.trim().isNotEmpty ? displayNameHi : displayName;

  String localizedDescription({required bool isHindi}) =>
      isHindi && descriptionHi.trim().isNotEmpty ? descriptionHi : description;

  List<String> localizedFeatures({required bool isHindi}) =>
      isHindi && featuresHi.isNotEmpty ? featuresHi : features;

  String get formattedPrice {
    if (priceMinor <= 0) return '₹0';
    return '₹${priceMinor ~/ 100}';
  }

  static List<String> _stringList(dynamic raw) {
    if (raw is List) return raw.map((e) => e.toString()).toList();
    return const [];
  }

  factory SubscriptionPlanRecord.fromMap(Map<String, dynamic> map) {
    return SubscriptionPlanRecord(
      planCode: SubscriptionTier.fromDb(map['plan_code'] as String?),
      displayName: map['display_name'] as String? ?? '',
      displayNameHi: map['display_name_hi'] as String? ?? '',
      description: map['description'] as String? ?? '',
      descriptionHi: map['description_hi'] as String? ?? '',
      priceMinor: map['price_minor'] as int? ?? 0,
      currency: map['currency'] as String? ?? 'INR',
      billingPeriodDays: map['billing_period_days'] as int? ?? 90,
      isExperimentalPricing: map['is_experimental_pricing'] as bool? ?? true,
      razorpayPlanId: map['razorpay_plan_id'] as String?,
      aiHourlyLimit: map['ai_hourly_limit'] as int? ?? 5,
      features: _stringList(map['features']),
      featuresHi: _stringList(map['features_hi']),
    );
  }
}

/// Active entitlement record read strictly from server-verified `public.subscriptions`.
@immutable
class UserSubscriptionRecord {
  const UserSubscriptionRecord({
    this.planCode = SubscriptionTier.free,
    this.status = 'free',
    this.provider = 'none',
    this.providerSubscriptionId,
    this.currentPeriodEnd,
    this.gracePeriodEndsAt,
    this.cancelAtPeriodEnd = false,
    this.autoRenewing = false,
  });

  final SubscriptionTier planCode;
  final String status;
  final String provider;
  final String? providerSubscriptionId;
  final DateTime? currentPeriodEnd;
  final DateTime? gracePeriodEndsAt;
  final bool cancelAtPeriodEnd;
  final bool autoRenewing;

  bool isEntitledAt(DateTime now) {
    if (planCode == SubscriptionTier.free) return false;
    final inGrace =
        gracePeriodEndsAt != null && gracePeriodEndsAt!.isAfter(now);
    if (inGrace) return true;
    final activeStatus =
        status == 'active' || status == 'trialing' || status == 'grace_period';
    if (!activeStatus) return false;
    if (currentPeriodEnd == null) return true;
    return currentPeriodEnd!.isAfter(now);
  }

  bool get isInGracePeriod =>
      gracePeriodEndsAt != null && gracePeriodEndsAt!.isAfter(DateTime.now());

  SubscriptionTier effectiveTierAt(DateTime now) =>
      isEntitledAt(now) ? planCode : SubscriptionTier.free;

  factory UserSubscriptionRecord.fromMap(Map<String, dynamic> map) {
    final endRaw = map['current_period_end'] as String?;
    final graceRaw = map['grace_period_ends_at'] as String?;
    return UserSubscriptionRecord(
      planCode: SubscriptionTier.fromDb(map['plan_code'] as String?),
      status: map['status'] as String? ?? 'free',
      provider: map['provider'] as String? ?? 'none',
      providerSubscriptionId: map['provider_subscription_id'] as String?,
      currentPeriodEnd: endRaw != null ? DateTime.tryParse(endRaw) : null,
      gracePeriodEndsAt: graceRaw != null ? DateTime.tryParse(graceRaw) : null,
      cancelAtPeriodEnd: map['cancel_at_period_end'] as bool? ?? false,
      autoRenewing: map['auto_renewing'] as bool? ?? false,
    );
  }
}

/// Checkout session parameters returned by `razorpay-billing` (`create_subscription`).
@immutable
class RazorpayCheckoutSession {
  const RazorpayCheckoutSession({
    required this.configured,
    this.keyId,
    this.subscriptionId,
    this.planCode,
    this.amountMinor = 0,
    this.currency = 'INR',
    this.message = '',
  });

  final bool configured;
  final String? keyId;
  final String? subscriptionId;
  final SubscriptionTier? planCode;
  final int amountMinor;
  final String currency;
  final String message;

  bool get readyForCheckout =>
      configured &&
      (keyId?.isNotEmpty ?? false) &&
      (subscriptionId?.isNotEmpty ?? false) &&
      planCode != null;
}

/// Result returned from server-side `razorpay-billing` verification/sync.
@immutable
class RazorpayVerificationResult {
  const RazorpayVerificationResult({
    required this.verified,
    required this.configured,
    required this.message,
  });

  final bool verified;
  final bool configured;
  final String message;
}

/// Combined state for the Razorpay Subscription & Payment screen.
@immutable
class SubscriptionSnapshot {
  const SubscriptionSnapshot({
    this.isConfigured = true,
    this.isAuthenticated = false,
    this.userEmail,
    this.plans = const [],
    this.current = const UserSubscriptionRecord(),
  });

  final bool isConfigured;
  final bool isAuthenticated;
  final String? userEmail;
  final List<SubscriptionPlanRecord> plans;
  final UserSubscriptionRecord current;

  SubscriptionTier effectiveTier([DateTime? now]) =>
      current.effectiveTierAt(now ?? DateTime.now());

  bool hasCourseAccess([DateTime? now]) =>
      effectiveTier(now) != SubscriptionTier.free;

  bool hasPremiumSoundsAccess([DateTime? now]) =>
      effectiveTier(now) == SubscriptionTier.premium;

  bool hasOfflinePlaybackAccess([DateTime? now]) =>
      effectiveTier(now) == SubscriptionTier.premium;
}
