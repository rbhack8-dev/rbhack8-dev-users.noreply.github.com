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

/// Step 4 — Mandatory Privacy Policy acceptance page (one-time only).
class PrivacyAcceptanceScreen extends ConsumerStatefulWidget {
  const PrivacyAcceptanceScreen({super.key});

  @override
  ConsumerState<PrivacyAcceptanceScreen> createState() =>
      _PrivacyAcceptanceScreenState();
}

class _PrivacyAcceptanceScreenState
    extends ConsumerState<PrivacyAcceptanceScreen> {
  bool _accepted = false;
  bool _saving = false;
  String? _error;

  Future<void> _submit() async {
    if (!_accepted) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    final ok = await ref
        .read(profileControllerProvider.notifier)
        .acceptPrivacy();
    if (!mounted) return;
    setState(() => _saving = false);
    if (ok) {
      context.go(AppRoutes.languageSelection);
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
      appBar: AppBar(title: const Text('Privacy Policy')),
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
                          'NidraQuell Privacy Policy',
                          style: textTheme.titleLarge,
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        Text(
                          '1. Data We Collect: We store only the account details you provide (email, full name, phone number, date of birth, optional address & avatar), your wellness onboarding preferences, and your self-reported sleep diary.\n\n'
                          '2. Strict Data Isolation: Every private table is protected by Supabase Row Level Security (RLS) so only you can view or edit your personal data.\n\n'
                          '3. Media & Storage: Your optional profile picture is stored securely in your dedicated folder inside the avatars bucket.\n\n'
                          '4. AI Sleep Coach Privacy: Requests minimize personal data and never expose secrets or API keys to your device.\n\n'
                          '5. Permanent Deletion: Selecting "Delete Profile Permanently" in your Profile removes your avatar, profile, linked app data, and authentication record immediately.',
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
                title: const Text('I accept all Privacy Policy terms'),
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
