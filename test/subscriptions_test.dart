import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:nidraquell/features/subscriptions/data/subscription_models.dart';
import 'package:nidraquell/features/subscriptions/data/subscription_repository.dart';
import 'package:nidraquell/features/subscriptions/presentation/subscriptions_screen.dart';

class _FakeSubscriptionRepository implements SubscriptionRepository {
  _FakeSubscriptionRepository(this.snapshot);

  final SubscriptionSnapshot snapshot;
  int syncCalls = 0;

  @override
  Future<SubscriptionSnapshot> fetchSnapshot() async => snapshot;

  @override
  Future<RazorpayCheckoutSession> createRazorpaySubscription(
    SubscriptionTier planCode,
  ) async {
    return const RazorpayCheckoutSession(
      configured: false,
      message: 'Razorpay server secrets (RAZORPAY_KEY_ID / RAZORPAY_KEY_SECRET) are not configured yet.',
    );
  }

  @override
  Future<RazorpayVerificationResult> verifyRazorpayPayment({
    required SubscriptionTier planCode,
    required String paymentId,
    required String subscriptionId,
    required String signature,
  }) async {
    return const RazorpayVerificationResult(
      verified: false,
      configured: false,
      message: 'Verification requires server secret.',
    );
  }

  @override
  Future<RazorpayVerificationResult> syncSubscriptionStatus() async {
    syncCalls++;
    return const RazorpayVerificationResult(
      verified: false,
      configured: false,
      message: 'Synced with Razorpay server.',
    );
  }
}

SubscriptionSnapshot _sampleSnapshot({
  UserSubscriptionRecord current = const UserSubscriptionRecord(),
}) {
  return SubscriptionSnapshot(
    isConfigured: true,
    isAuthenticated: true,
    userEmail: 'test@nidraquell.app',
    current: current,
    plans: const [
      SubscriptionPlanRecord(
        planCode: SubscriptionTier.free,
        displayName: 'Free',
        priceMinor: 0,
        billingPeriodDays: 0,
        features: ['First three programme days'],
      ),
      SubscriptionPlanRecord(
        planCode: SubscriptionTier.standard,
        displayName: 'Standard',
        priceMinor: 49900,
        billingPeriodDays: 90,
        razorpayPlanId: 'plan_NIDRAQUELL_STANDARD_90D',
        features: ['Full 90-day programme'],
      ),
      SubscriptionPlanRecord(
        planCode: SubscriptionTier.premium,
        displayName: 'Premium',
        priceMinor: 99900,
        billingPeriodDays: 90,
        razorpayPlanId: 'plan_NIDRAQUELL_PREMIUM_90D',
        features: ['Offline playback where licensed'],
      ),
    ],
  );
}

void main() {
  test('handles expiry, active entitlements, and grace periods accurately', () {
    final now = DateTime.utc(2026, 12, 29, 12, 0);

    final expired = UserSubscriptionRecord(
      planCode: SubscriptionTier.premium,
      status: 'active',
      provider: 'razorpay',
      currentPeriodEnd: now.subtract(const Duration(minutes: 1)),
    );
    expect(expired.isEntitledAt(now), isFalse);
    expect(expired.effectiveTierAt(now), SubscriptionTier.free);

    final active = UserSubscriptionRecord(
      planCode: SubscriptionTier.standard,
      status: 'active',
      provider: 'razorpay',
      currentPeriodEnd: now.add(const Duration(days: 30)),
    );
    expect(active.isEntitledAt(now), isTrue);
    expect(active.effectiveTierAt(now), SubscriptionTier.standard);

    final grace = UserSubscriptionRecord(
      planCode: SubscriptionTier.premium,
      status: 'past_due',
      provider: 'razorpay',
      currentPeriodEnd: now.subtract(const Duration(days: 1)),
      gracePeriodEndsAt: now.add(const Duration(days: 3)),
    );
    expect(grace.isEntitledAt(now), isTrue);
    expect(grace.effectiveTierAt(now), SubscriptionTier.premium);
  });

  testWidgets(
    'SubscriptionsScreen shows Razorpay plans, notice & sync action',
    (tester) async {
      tester.view.physicalSize = const Size(412, 1400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final repo = _FakeSubscriptionRepository(_sampleSnapshot());

      await tester.pumpWidget(
        ProviderScope(
          overrides: [subscriptionRepositoryProvider.overrideWithValue(repo)],
          child: const MaterialApp(home: SubscriptionsScreen()),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.textContaining('Experimental pricing proposal'),
        findsOneWidget,
      );
      expect(find.textContaining('Razorpay'), findsWidgets);
      expect(find.text('Free'), findsOneWidget);
      expect(find.text('Standard'), findsOneWidget);
      expect(find.text('Premium'), findsOneWidget);
      expect(find.text('₹499 / 90 days'), findsOneWidget);
      expect(find.text('₹999 / 90 days'), findsOneWidget);
      expect(find.text('Pricing Proposal Comparison'), findsOneWidget);

      await tester.tap(find.text('Sync Subscription Status'));
      await tester.pumpAndSettle();
      expect(repo.syncCalls, 1);
    },
  );
}
