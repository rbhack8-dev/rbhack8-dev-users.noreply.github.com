import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';

import '../../../app/router/app_routes.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/l10n/app_locale_provider.dart';
import '../../../core/responsive/responsive_layout.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../shared/widgets/nidraquell_button.dart';
import '../../../shared/widgets/nidraquell_card.dart';
import '../../profile/presentation/profile_controller.dart';
import 'onboarding_controller.dart';

/// Step 5 (end) — Optional Profile Picture / Avatar Upload step.
/// Has Submit / Upload and Skip buttons; both save collected onboarding answers,
/// mark `onboarding_completed = true` in Supabase, and advance to Step 6 (Subscriptions).
class AvatarUploadStepScreen extends ConsumerStatefulWidget {
  const AvatarUploadStepScreen({super.key});

  @override
  ConsumerState<AvatarUploadStepScreen> createState() =>
      _AvatarUploadStepScreenState();
}

class _AvatarUploadStepScreenState
    extends ConsumerState<AvatarUploadStepScreen> {
  bool _busy = false;
  String? _error;

  Future<void> _finishOnboarding() async {
    final onboarding = ref.read(onboardingControllerProvider);
    final locale = ref.read(appLocaleProvider);
    final saved = await ref
        .read(profileControllerProvider.notifier)
        .saveOnboardingPreferences(
          languageCode: locale.languageCode,
          sleepGoals: onboarding.sleepGoals,
          bedtimeMinutes: onboarding.bedtimeMinutes,
          wakeTimeMinutes: onboarding.wakeTimeMinutes,
          dietaryPreference: onboarding.dietaryPreference,
          relaxationPreferences: onboarding.relaxationPreferences,
          ageGroup: onboarding.ageGroup,
          markCompleted: true,
        );
    if (!saved) {
      if (mounted) {
        setState(() {
          _error =
              ref.read(profileControllerProvider).error ??
              'Could not save onboarding preferences. Please try again.';
          _busy = false;
        });
      }
      return;
    }
    await ref.read(onboardingControllerProvider.notifier).completeOnboarding();
    if (mounted) {
      context.go(AppRoutes.subscriptions);
    }
  }

  Future<void> _pickAndUpload() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final picker = ImagePicker();
      final picked = await picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 1024,
        imageQuality: 85,
      );
      if (picked == null) {
        if (mounted) setState(() => _busy = false);
        return;
      }
      final bytes = await picked.readAsBytes();
      final parts = picked.name.split('.');
      final ext = parts.length > 1 ? parts.last : 'jpg';
      final uploaded = await ref
          .read(profileControllerProvider.notifier)
          .uploadAvatar(bytes: bytes, fileExtension: ext);
      if (!uploaded) {
        if (mounted) {
          setState(() {
            _error =
                ref.read(profileControllerProvider).error ??
                'Could not upload profile picture. Please try again.';
            _busy = false;
          });
        }
        return;
      }
      await _finishOnboarding();
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = e.toString();
          _busy = false;
        });
      }
    }
  }

  Future<void> _skip() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await _finishOnboarding();
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = e.toString();
          _busy = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final avatarUrl = ref.watch(profileControllerProvider).profile?.avatarUrl;

    return Scaffold(
      appBar: AppBar(title: const Text('Profile Picture')),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            child: ResponsiveContentContainer(
              maxWidth: AppConstants.maxFormWidth,
              child: NidraquellCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Center(
                      child: CircleAvatar(
                        radius: 56,
                        backgroundColor: scheme.surfaceContainerHigh,
                        backgroundImage:
                            (avatarUrl != null && avatarUrl.isNotEmpty)
                            ? NetworkImage(avatarUrl)
                            : null,
                        child: (avatarUrl == null || avatarUrl.isEmpty)
                            ? Icon(
                                Icons.person_outline_rounded,
                                size: 52,
                                color: scheme.secondary,
                              )
                            : null,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    Text(
                      'Add a Profile Picture (Optional)',
                      style: textTheme.headlineSmall,
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      'Your photo is stored securely in your private avatars folder. You can change or skip this anytime.',
                      style: textTheme.bodyMedium,
                      textAlign: TextAlign.center,
                    ),
                    if (_error != null) ...[
                      const SizedBox(height: AppSpacing.sm),
                      Text(
                        _error!,
                        style: textTheme.bodySmall?.copyWith(
                          color: scheme.error,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ],
                    const SizedBox(height: AppSpacing.lg),
                    NidraquellButton(
                      label: 'Submit / Upload Photo',
                      variant: NidraquellButtonVariant.gold,
                      icon: Icons.upload_rounded,
                      fullWidth: true,
                      isLoading: _busy,
                      onPressed: _busy ? null : _pickAndUpload,
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    NidraquellButton(
                      label: 'Skip',
                      variant: NidraquellButtonVariant.ghost,
                      fullWidth: true,
                      onPressed: _busy ? null : _skip,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
