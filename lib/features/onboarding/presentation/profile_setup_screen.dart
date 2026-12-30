import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/router/app_routes.dart';
import '../../../core/l10n/app_locale_provider.dart';
import '../../../core/l10n/app_strings.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/validation/auth_validators.dart';
import '../../../shared/widgets/nidraquell_text_field.dart';
import '../../auth/presentation/auth_controller.dart';
import 'onboarding_controller.dart';
import 'widgets/onboarding_step_scaffold.dart';

/// 13. Profile setup screen completing onboarding.
class ProfileSetupScreen extends ConsumerStatefulWidget {
  const ProfileSetupScreen({super.key});

  @override
  ConsumerState<ProfileSetupScreen> createState() => _ProfileSetupScreenState();
}

class _ProfileSetupScreenState extends ConsumerState<ProfileSetupScreen> {
  final _nameController = TextEditingController();
  String? _nameError;
  String? _selectedAgeGroup;

  static const _ageGroups = ['18–24', '25–34', '35–44', '45–54', '55+'];

  @override
  void initState() {
    super.initState();
    final existing = ref.read(onboardingControllerProvider);
    _nameController.text = existing.displayName;
    _selectedAgeGroup = existing.ageGroup;
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _complete() async {
    final strings = AppStrings.of(ref.read(appLocaleProvider));
    final err = AuthValidators.validateDisplayName(
      _nameController.text,
      strings,
    );
    setState(() => _nameError = err);
    if (err != null) return;

    await ref
        .read(onboardingControllerProvider.notifier)
        .saveProfile(
          displayName: _nameController.text,
          ageGroup: _selectedAgeGroup,
        );
    await ref.read(onboardingControllerProvider.notifier).completeOnboarding();
    await ref
        .read(authControllerProvider.notifier)
        .updateDisplayName(_nameController.text);

    if (mounted) {
      context.go(AppRoutes.home);
    }
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(ref.watch(appLocaleProvider));
    final textTheme = Theme.of(context).textTheme;

    return OnboardingStepScaffold(
      stepIndex: 8,
      totalSteps: 8,
      title: strings.profileSetupTitle,
      subtitle: strings.profileSetupSubtitle,
      primaryLabel: strings.finishSetupBtn,
      onPrimaryPressed: _complete,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          NidraquellTextField(
            label: strings.displayNameLabel,
            hintText: strings.displayNameHint,
            controller: _nameController,
            errorText: _nameError,
            textInputAction: TextInputAction.done,
            prefixIcon: Icons.person_outline_rounded,
            onChanged: (_) {
              if (_nameError != null) {
                setState(() => _nameError = null);
              }
            },
          ),
          const SizedBox(height: AppSpacing.lg),
          Text(strings.ageGroupLabel, style: textTheme.labelMedium),
          const SizedBox(height: AppSpacing.sm),
          Wrap(
            spacing: AppSpacing.xs,
            runSpacing: AppSpacing.xs,
            children: [
              for (final group in _ageGroups)
                ChoiceChip(
                  label: Text(group),
                  selected: _selectedAgeGroup == group,
                  onSelected: (selected) => setState(
                    () => _selectedAgeGroup = selected ? group : null,
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
