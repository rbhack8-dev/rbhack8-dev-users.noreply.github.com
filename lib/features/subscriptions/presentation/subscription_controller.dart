import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/subscription_models.dart';
import '../data/subscription_repository.dart';

final subscriptionControllerProvider =
    AsyncNotifierProvider<SubscriptionController, SubscriptionSnapshot>(
      SubscriptionController.new,
    );

class SubscriptionController extends AsyncNotifier<SubscriptionSnapshot> {
  @override
  Future<SubscriptionSnapshot> build() async {
    return ref.watch(subscriptionRepositoryProvider).fetchSnapshot();
  }

  Future<void> refresh() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(
      () => ref.read(subscriptionRepositoryProvider).fetchSnapshot(),
    );
  }

  Future<RazorpayCheckoutSession> startRazorpayCheckout(
    SubscriptionPlanRecord plan,
  ) {
    return ref
        .read(subscriptionRepositoryProvider)
        .createRazorpaySubscription(plan.planCode);
  }

  Future<RazorpayVerificationResult> verifyPayment({
    required SubscriptionTier planCode,
    required String paymentId,
    required String subscriptionId,
    required String signature,
  }) async {
    final result = await ref
        .read(subscriptionRepositoryProvider)
        .verifyRazorpayPayment(
          planCode: planCode,
          paymentId: paymentId,
          subscriptionId: subscriptionId,
          signature: signature,
        );
    if (result.verified) {
      await refresh();
    }
    return result;
  }

  Future<RazorpayVerificationResult> syncStatus() async {
    final result = await ref
        .read(subscriptionRepositoryProvider)
        .syncSubscriptionStatus();
    await refresh();
    return result;
  }
}
