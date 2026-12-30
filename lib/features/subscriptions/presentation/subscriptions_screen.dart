import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:razorpay_flutter/razorpay_flutter.dart';

import '../../../app/router/app_routes.dart';
import '../../../core/l10n/app_locale_provider.dart';
import '../../../core/l10n/app_strings.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../shared/widgets/nidraquell_button.dart';
import '../../../shared/widgets/nidraquell_card.dart';
import '../../../shared/widgets/nidraquell_error_view.dart';
import '../../../shared/widgets/nidraquell_loading_indicator.dart';
import '../../profile/presentation/profile_controller.dart';
import '../data/subscription_models.dart';
import 'subscription_controller.dart';

/// Phase 13: Razorpay Subscription & Payment Management Screen.
///
/// Integrates `razorpay_flutter` Checkout SDK backed strictly by server-side
/// subscription creation (`razorpay-billing`) and HMAC-SHA256 verification.
/// Never trusts a client-only payment success callback.
class SubscriptionsScreen extends ConsumerStatefulWidget {
  const SubscriptionsScreen({super.key});

  @override
  ConsumerState<SubscriptionsScreen> createState() =>
      _SubscriptionsScreenState();
}

class _SubscriptionsScreenState extends ConsumerState<SubscriptionsScreen> {
  Razorpay? _razorpay;
  SubscriptionTier? _pendingPlanCode;
  String? _pendingSubscriptionId;
  bool _isBusy = false;

  @override
  void initState() {
    super.initState();
    _initRazorpay();
  }

  void _initRazorpay() {
    try {
      final rzp = Razorpay();
      rzp.on(Razorpay.EVENT_PAYMENT_SUCCESS, _handlePaymentSuccess);
      rzp.on(Razorpay.EVENT_PAYMENT_ERROR, _handlePaymentError);
      rzp.on(Razorpay.EVENT_EXTERNAL_WALLET, _handleExternalWallet);
      _razorpay = rzp;
    } catch (_) {
      // Safe no-op in headless widget tests / unsupported desktop targets.
      _razorpay = null;
    }
  }

  @override
  void dispose() {
    _razorpay?.clear();
    super.dispose();
  }

  Future<void> _handlePaymentSuccess(PaymentSuccessResponse response) async {
    final planCode = _pendingPlanCode;
    final subscriptionId = _pendingSubscriptionId ?? response.orderId ?? '';
    final paymentId = response.paymentId ?? '';
    final signature = response.signature ?? '';

    if (planCode == null ||
        paymentId.isEmpty ||
        subscriptionId.isEmpty ||
        signature.isEmpty) {
      _showMessage(
        'Missing Razorpay payment confirmation fields. Contact support if charged.',
      );
      return;
    }

    setState(() => _isBusy = true);
    try {
      final result = await ref
          .read(subscriptionControllerProvider.notifier)
          .verifyPayment(
            planCode: planCode,
            paymentId: paymentId,
            subscriptionId: subscriptionId,
            signature: signature,
          );
      _showMessage(result.message);
      if (result.verified) {
        await ref
            .read(profileControllerProvider.notifier)
            .completeSubscriptionStep(tier: planCode.dbValue, status: 'active');
        if (mounted) context.go(AppRoutes.home);
      }
    } catch (_) {
      _showMessage('Server verification failed. Entitlement was not granted.');
    } finally {
      if (mounted) {
        setState(() {
          _isBusy = false;
          _pendingPlanCode = null;
          _pendingSubscriptionId = null;
        });
      }
    }
  }

  void _handlePaymentError(PaymentFailureResponse response) {
    final msg = response.message?.isNotEmpty == true
        ? response.message!
        : 'Payment was cancelled or failed.';
    _showMessage(msg);
    if (mounted) {
      setState(() {
        _pendingPlanCode = null;
        _pendingSubscriptionId = null;
      });
    }
  }

  Future<void> _continueWithFreePlan() async {
    setState(() => _isBusy = true);
    try {
      await ref
          .read(profileControllerProvider.notifier)
          .completeSubscriptionStep(tier: 'free', status: 'active');
      if (mounted) context.go(AppRoutes.home);
    } finally {
      if (mounted) setState(() => _isBusy = false);
    }
  }

  void _handleExternalWallet(ExternalWalletResponse response) {
    _showMessage('Selected wallet: ${response.walletName ?? 'External'}');
  }

  void _showMessage(String message) {
    if (!mounted || message.isEmpty) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _startCheckout(
    SubscriptionSnapshot snapshot,
    SubscriptionPlanRecord plan,
    AppStrings strings,
  ) async {
    if (!snapshot.isAuthenticated) {
      _showMessage(strings.signInForBilling);
      return;
    }

    setState(() => _isBusy = true);
    try {
      final session = await ref
          .read(subscriptionControllerProvider.notifier)
          .startRazorpayCheckout(plan);

      if (!session.readyForCheckout) {
        _showMessage(
          session.message.isNotEmpty
              ? session.message
              : 'Razorpay is not configured on the server yet.',
        );
        return;
      }

      if (_razorpay == null) {
        _showMessage('Razorpay checkout is only available on mobile devices.');
        return;
      }

      _pendingPlanCode = session.planCode;
      _pendingSubscriptionId = session.subscriptionId;

      _razorpay!.open({
        'key': session.keyId,
        'subscription_id': session.subscriptionId,
        'name': 'NidraQuell',
        'description': plan.localizedName(isHindi: strings.isHindi),
        'currency': session.currency,
        'prefill': {
          if (snapshot.userEmail != null) 'email': snapshot.userEmail,
        },
        'theme': {'color': '#4F46E5'},
      });
    } catch (_) {
      _showMessage('Could not start Razorpay checkout. Please try again.');
    } finally {
      if (mounted) setState(() => _isBusy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(ref.watch(appLocaleProvider));
    final isHindi = strings.isHindi;
    final subAsync = ref.watch(subscriptionControllerProvider);
    final profile = ref.watch(profileControllerProvider).profile;
    final isTrialExpired = profile?.isTrialExpired ?? false;
    final trialDaysLeft = profile?.trialDaysRemaining ?? 7;
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(title: Text(strings.subscriptionsTitle)),
      body: SafeArea(
        child: subAsync.when(
          loading: () => Center(
            child: NidraquellLoadingIndicator(label: strings.dashboardLoading),
          ),
          error: (_, _) => Center(
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: NidraquellErrorView(
                title: strings.subscriptionsTitle,
                message: strings.dashboardErrorMessage,
                onRetry: () =>
                    ref.read(subscriptionControllerProvider.notifier).refresh(),
              ),
            ),
          ),
          data: (snapshot) {
            final activeTier = snapshot.effectiveTier();
            final current = snapshot.current;

            return RefreshIndicator(
              onRefresh: () =>
                  ref.read(subscriptionControllerProvider.notifier).refresh(),
              child: ListView(
                padding: const EdgeInsets.all(AppSpacing.md),
                children: [
                  // Experimental pricing disclosure
                  Container(
                    padding: const EdgeInsets.all(AppSpacing.sm),
                    decoration: BoxDecoration(
                      color: scheme.surfaceContainerHigh,
                      borderRadius: AppRadius.button,
                      border: Border.all(
                        color: scheme.outlineVariant.withValues(alpha: 0.6),
                      ),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(
                          Icons.info_outline_rounded,
                          color: scheme.primary,
                          size: 18,
                        ),
                        const SizedBox(width: AppSpacing.xs),
                        Expanded(
                          child: Text(
                            strings.experimentalPricingNotice,
                            style: textTheme.bodySmall,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),

                  // Current Entitlement Status Card
                  NidraquellCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                '${strings.currentPlanLabel}: '
                                '${activeTier.dbValue.toUpperCase()}',
                                style: textTheme.titleMedium?.copyWith(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                            Chip(
                              label: Text(strings.activePlanBadge),
                              backgroundColor: scheme.secondaryContainer,
                              visualDensity: VisualDensity.compact,
                            ),
                          ],
                        ),
                        if (activeTier == SubscriptionTier.free &&
                            !(profile?.isAdmin ?? false)) ...[
                          const SizedBox(height: 6),
                          Text(
                            isTrialExpired
                                ? 'Your 7-day free trial has ended. Subscribe to continue using NidraQuell (your account and data are safely preserved).'
                                : '$trialDaysLeft of 7 free trial days remaining. A paid plan is required after Day 7.',
                            style: textTheme.bodySmall?.copyWith(
                              color: isTrialExpired
                                  ? scheme.error
                                  : scheme.secondary,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                        if (current.isInGracePeriod) ...[
                          const SizedBox(height: 6),
                          Text(
                            strings.gracePeriodNotice,
                            style: textTheme.bodySmall?.copyWith(
                              color: scheme.error,
                            ),
                          ),
                        ],
                        if (current.cancelAtPeriodEnd) ...[
                          const SizedBox(height: 4),
                          Text(
                            strings.cancelAtPeriodEndNotice,
                            style: textTheme.bodySmall?.copyWith(
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),

                  // Plan Cards (Free, Standard, Premium)
                  ...snapshot.plans.map((plan) {
                    final isCurrent = plan.planCode == activeTier;
                    return Padding(
                      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                      child: NidraquellCard(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    plan.localizedName(isHindi: isHindi),
                                    style: textTheme.titleLarge?.copyWith(
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                                Text(
                                  plan.planCode == SubscriptionTier.free
                                      ? '${plan.formattedPrice} • 7-Day Trial'
                                      : plan.billingPeriodDays > 0
                                      ? '${plan.formattedPrice} ${strings.per90Days}'
                                      : plan.formattedPrice,
                                  style: textTheme.titleMedium?.copyWith(
                                    color: scheme.primary,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 4),
                            Text(
                              plan.localizedDescription(isHindi: isHindi),
                              style: textTheme.bodySmall?.copyWith(
                                color: scheme.onSurfaceVariant,
                              ),
                            ),
                            const SizedBox(height: AppSpacing.sm),
                            ...plan
                                .localizedFeatures(isHindi: isHindi)
                                .map(
                                  (feat) => Padding(
                                    padding: const EdgeInsets.only(bottom: 4),
                                    child: Row(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Icon(
                                          Icons.check_circle_outline_rounded,
                                          size: 16,
                                          color: scheme.primary,
                                        ),
                                        const SizedBox(width: 6),
                                        Expanded(
                                          child: Text(
                                            feat,
                                            style: textTheme.bodySmall,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                            const SizedBox(height: AppSpacing.sm),
                            if (!isCurrent &&
                                plan.planCode != SubscriptionTier.free)
                              NidraquellButton(
                                label: strings.selectPlanBtn,
                                onPressed: _isBusy
                                    ? null
                                    : () => unawaited(
                                        _startCheckout(snapshot, plan, strings),
                                      ),
                              ),
                          ],
                        ),
                      ),
                    );
                  }),

                  // Sync / Restore Razorpay Subscription Status
                  OutlinedButton.icon(
                    icon: const Icon(Icons.sync_rounded),
                    label: Text(strings.restorePurchasesBtn),
                    onPressed: _isBusy
                        ? null
                        : () async {
                            if (!snapshot.isAuthenticated) {
                              _showMessage(strings.signInForBilling);
                              return;
                            }
                            final res = await ref
                                .read(subscriptionControllerProvider.notifier)
                                .syncStatus();
                            _showMessage(res.message);
                          },
                  ),
                  const SizedBox(height: AppSpacing.md),

                  // Pricing Comparison Card
                  NidraquellCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          strings.pricingComparisonTitle,
                          style: textTheme.titleSmall,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          strings.pricingComparisonBody,
                          style: textTheme.bodySmall?.copyWith(
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),

                  // Razorpay Security Notice
                  Text(
                    strings.billingComplianceNotice,
                    style: textTheme.labelSmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: AppSpacing.md),

                  // Skip button only while within the 7-day free trial window
                  if (!isTrialExpired)
                    NidraquellButton(
                      label: 'Skip (Continue with 7-Day Free Trial)',
                      variant: NidraquellButtonVariant.secondary,
                      fullWidth: true,
                      isLoading: _isBusy,
                      onPressed: _isBusy ? null : _continueWithFreePlan,
                    )
                  else
                    Container(
                      padding: const EdgeInsets.all(AppSpacing.sm),
                      decoration: BoxDecoration(
                        color: scheme.errorContainer.withValues(alpha: 0.4),
                        borderRadius: AppRadius.button,
                        border: Border.all(
                          color: scheme.error.withValues(alpha: 0.5),
                        ),
                      ),
                      child: Text(
                        'Your 7-day free trial has expired. Please choose a Standard or Premium plan above to continue. Your profile, diary, and progress data remain safely saved.',
                        style: textTheme.bodySmall?.copyWith(
                          color: scheme.onSurface,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}
