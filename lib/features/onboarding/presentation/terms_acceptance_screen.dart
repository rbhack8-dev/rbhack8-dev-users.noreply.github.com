import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/router/app_routes.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/responsive/responsive_layout.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../shared/widgets/nidraquell_button.dart';
import '../../../shared/widgets/nidraquell_card.dart';
import '../../profile/presentation/profile_controller.dart';

/// Step 3 — Mandatory Terms & Conditions acceptance page (one-time only).
class TermsAcceptanceScreen extends ConsumerStatefulWidget {
  const TermsAcceptanceScreen({super.key});

  @override
  ConsumerState<TermsAcceptanceScreen> createState() =>
      _TermsAcceptanceScreenState();
}

class _TermsAcceptanceScreenState extends ConsumerState<TermsAcceptanceScreen> {
  bool _accepted = false;
  bool _saving = false;
  String? _error;

  Future<void> _submit() async {
    if (!_accepted) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    final ok = await ref.read(profileControllerProvider.notifier).acceptTerms();
    if (!mounted) return;
    setState(() => _saving = false);
    if (ok) {
      context.go(AppRoutes.privacyAcceptance);
    } else {
      setState(() {
        _error =
            ref.read(profileControllerProvider).error ??
            'Could not save acceptance. Please try again.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Terms & Conditions')),
      body: SafeArea(
        child: ResponsiveContentContainer(
          maxWidth: AppConstants.maxFormWidth,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: NidraquellCard(
                  child: SingleChildScrollView(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'NidraQuell Terms & Conditions',
                          style: textTheme.titleLarge,
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        Text(
                          '1. Eligibility (18+): NidraQuell is strictly intended for adults aged 18 years and older.\n\n'
                          '2. Wellness Content Only: Guided relaxation, hypnosis-style audio/video, traditional techniques, nutrition guidance, and AI Sleep Coach responses are educational wellness content and are NOT medical diagnosis, treatment, or prescriptions.\n\n'
                          '3. Account Responsibility: You are responsible for keeping your account credentials secure and providing accurate profile details.\n\n'
                          '4. Subscriptions & Billing: Paid memberships are billed securely via Razorpay and verified server-side. Features unlocked depend on your active plan tier.\n\n'
                          '5. Acceptable Use: Do not misuse the platform, attempt to bypass security controls, or share harmful content.\n\n'
                          '6. Account Deletion: You may permanently delete your account, profile data, and uploaded avatar anytime from your Profile screen.',
                          style: textTheme.bodyMedium,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                controlAffinity: ListTileControlAffinity.leading,
                value: _accepted,
                onChanged: (v) => setState(() => _accepted = v ?? false),
                title: const Text('I accept all Terms & Conditions'),
              ),
              if (_error != null) ...[
                Text(
                  _error!,
                  style: textTheme.bodySmall?.copyWith(color: scheme.error),
                ),
                const SizedBox(height: AppSpacing.xs),
              ],
              NidraquellButton(
                label: 'Submit & Continue',
                variant: NidraquellButtonVariant.gold,
                fullWidth: true,
                isLoading: _saving,
                onPressed: _accepted ? _submit : null,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
