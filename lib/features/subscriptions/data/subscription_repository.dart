import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/config/supabase_config.dart';
import '../../../core/supabase/supabase_tables.dart';
import '../../auth/data/auth_repository.dart';
import '../../auth/presentation/auth_controller.dart';
import 'subscription_models.dart';

/// Contract for NIDRAQUELL's server-verified Razorpay subscription system.
abstract class SubscriptionRepository {
  Future<SubscriptionSnapshot> fetchSnapshot();

  Future<RazorpayCheckoutSession> createRazorpaySubscription(
    SubscriptionTier planCode,
  );

  Future<RazorpayVerificationResult> verifyRazorpayPayment({
    required SubscriptionTier planCode,
    required String paymentId,
    required String subscriptionId,
    required String signature,
  });

  Future<RazorpayVerificationResult> syncSubscriptionStatus();
}

/// Production [SubscriptionRepository] powered exclusively by Razorpay via
/// the `razorpay-billing` Supabase Edge Function.
///
/// SECURITY:
/// - Client has READ-ONLY access to `subscription_plans` and `subscriptions`.
/// - `RAZORPAY_KEY_SECRET` never touches Flutter.
/// - Client-only payment success callbacks are never trusted without server
///   HMAC-SHA256 verification.
class SupabaseSubscriptionRepository implements SubscriptionRepository {
  SupabaseSubscriptionRepository({this.client});

  final SupabaseClient? client;

  SupabaseClient _requireClient() {
    final active = client;
    if (active == null || !SupabaseConfig.isConfigured) {
      throw const SupabaseNotConfiguredException();
    }
    return active;
  }

  @override
  Future<SubscriptionSnapshot> fetchSnapshot() async {
    final active = client;
    if (active == null || !SupabaseConfig.isConfigured) {
      return const SubscriptionSnapshot(isConfigured: false);
    }

    final user = active.auth.currentUser;
    final planRows = await active
        .from(SupabaseTables.subscriptionPlans)
        .select(
          'plan_code, display_name, display_name_hi, description, '
          'description_hi, price_minor, currency, billing_period_days, '
          'is_experimental_pricing, razorpay_plan_id, ai_hourly_limit, '
          'features, features_hi',
        )
        .eq('is_active', true)
        .order('sort_order', ascending: true);

    final plans = planRows
        .map(SubscriptionPlanRecord.fromMap)
        .toList(growable: false);

    var current = const UserSubscriptionRecord();
    if (user != null) {
      final subRows = await active
          .from(SupabaseTables.subscriptions)
          .select(
            'plan_code, status, provider, provider_subscription_id, '
            'current_period_end, grace_period_ends_at, cancel_at_period_end, '
            'auto_renewing',
          )
          .eq('user_id', user.id)
          .order('updated_at', ascending: false)
          .limit(1);

      if (subRows.isNotEmpty) {
        current = UserSubscriptionRecord.fromMap(subRows.first);
      }
    }

    return SubscriptionSnapshot(
      isConfigured: true,
      isAuthenticated: user != null,
      userEmail: user?.email,
      plans: plans,
      current: current,
    );
  }

  @override
  Future<RazorpayCheckoutSession> createRazorpaySubscription(
    SubscriptionTier planCode,
  ) async {
    final active = _requireClient();
    final res = await active.functions.invoke(
      'razorpay-billing',
      body: {'action': 'create_subscription', 'planCode': planCode.dbValue},
    );
    final data = res.data;
    if (data is Map) {
      return RazorpayCheckoutSession(
        configured: data['configured'] as bool? ?? false,
        keyId: data['keyId'] as String?,
        subscriptionId: data['subscriptionId'] as String?,
        planCode: SubscriptionTier.fromDb(data['planCode'] as String?),
        amountMinor: data['amountMinor'] as int? ?? 0,
        currency: data['currency'] as String? ?? 'INR',
        message: (data['message'] ?? data['error'] ?? '').toString(),
      );
    }
    return const RazorpayCheckoutSession(
      configured: false,
      message: 'Unexpected response from Razorpay server.',
    );
  }

  @override
  Future<RazorpayVerificationResult> verifyRazorpayPayment({
    required SubscriptionTier planCode,
    required String paymentId,
    required String subscriptionId,
    required String signature,
  }) async {
    final active = _requireClient();
    final res = await active.functions.invoke(
      'razorpay-billing',
      body: {
        'action': 'verify_payment',
        'planCode': planCode.dbValue,
        'razorpayPaymentId': paymentId,
        'razorpaySubscriptionId': subscriptionId,
        'razorpaySignature': signature,
      },
    );
    final data = res.data;
    if (data is Map) {
      return RazorpayVerificationResult(
        verified: data['verified'] as bool? ?? false,
        configured: data['configured'] as bool? ?? false,
        message: (data['message'] ?? data['error'] ?? '').toString(),
      );
    }
    return const RazorpayVerificationResult(
      verified: false,
      configured: false,
      message: 'Unexpected response from Razorpay verification server.',
    );
  }

  @override
  Future<RazorpayVerificationResult> syncSubscriptionStatus() async {
    final active = _requireClient();
    final res = await active.functions.invoke(
      'razorpay-billing',
      body: {'action': 'sync_status'},
    );
    final data = res.data;
    if (data is Map) {
      return RazorpayVerificationResult(
        verified: data['verified'] as bool? ?? false,
        configured: data['configured'] as bool? ?? false,
        message: (data['message'] ?? data['error'] ?? '').toString(),
      );
    }
    return const RazorpayVerificationResult(
      verified: false,
      configured: false,
      message: 'Could not sync subscription status.',
    );
  }
}

final subscriptionRepositoryProvider = Provider<SubscriptionRepository>((ref) {
  final client = ref.watch(supabaseClientProvider);
  return SupabaseSubscriptionRepository(client: client);
});
