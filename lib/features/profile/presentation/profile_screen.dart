import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';

import '../../../app/router/app_routes.dart';
import '../../../app/theme/app_theme_mode_provider.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/l10n/app_locale_provider.dart';
import '../../../core/l10n/app_strings.dart';
import '../../../core/motion/app_motion.dart';
import '../../../core/responsive/responsive_layout.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/validation/auth_validators.dart';
import '../../../shared/widgets/nidraquell_button.dart';
import '../../../shared/widgets/nidraquell_card.dart';
import '../../../shared/widgets/nidraquell_loading_indicator.dart';
import '../../../shared/widgets/nidraquell_section_header.dart';
import '../../auth/presentation/auth_controller.dart';
import '../../onboarding/presentation/onboarding_controller.dart';
import 'profile_controller.dart';

/// Minimal Profile screen strictly limited to the 7 required items in order:
/// 1. Profile Picture / Avatar
/// 2. Unique ID (NDQ-XXXXXX, read-only)
/// 3. Full Name (mandatory)
/// 4. Date of Birth (mandatory, verified 18+)
/// 5. Address (mandatory)
/// 6. Mobile Number (mandatory)
/// 7. Logout Button
class ProfileScreen extends ConsumerStatefulWidget {
  const ProfileScreen({super.key});

  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  final _fullNameController = TextEditingController();
  final _addressController = TextEditingController();
  final _mobileController = TextEditingController();
  DateTime? _dateOfBirth;
  String? _dobError;
  bool _seededFromProfile = false;

  @override
  void initState() {
    super.initState();
    Future.microtask(() async {
      await ref.read(profileControllerProvider.notifier).load();
      _syncControllers();
    });
  }

  void _syncControllers() {
    if (!mounted) return;
    final profile = ref.read(profileControllerProvider).profile;
    if (profile != null && !_seededFromProfile) {
      _fullNameController.text = profile.fullName;
      _addressController.text = profile.address;
      _mobileController.text = profile.mobileNumber;
      _dateOfBirth = profile.dateOfBirth;
      _seededFromProfile = true;
      setState(() {});
    }
  }

  @override
  void dispose() {
    _fullNameController.dispose();
    _addressController.dispose();
    _mobileController.dispose();
    super.dispose();
  }

  Future<void> _pickAndUploadAvatar() async {
    final picker = ImagePicker();
    final picked = await picker.pickImage(
      source: ImageSource.gallery,
      maxWidth: 1024,
      imageQuality: 85,
    );
    if (picked == null) return;
    final bytes = await picked.readAsBytes();
    final nameParts = picked.name.split('.');
    final ext = nameParts.length > 1 ? nameParts.last : 'jpg';
    await ref
        .read(profileControllerProvider.notifier)
        .uploadAvatar(bytes: bytes, fileExtension: ext);
  }

  Future<void> _pickDob() async {
    final now = DateTime.now();
    final initial = _dateOfBirth ?? DateTime(now.year - 25, now.month, now.day);
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(1900, 1, 1),
      lastDate: now,
      helpText: 'Select Date of Birth (18+ required)',
    );
    if (picked != null && mounted) {
      setState(() {
        _dateOfBirth = picked;
        _dobError = AuthValidators.validateAdultDob(picked);
      });
    }
  }

  Future<void> _saveProfile() async {
    final formValid = _formKey.currentState?.validate() ?? false;
    final dobErr = AuthValidators.validateAdultDob(_dateOfBirth);
    setState(() => _dobError = dobErr);
    if (!formValid || dobErr != null) return;

    final ok = await ref
        .read(profileControllerProvider.notifier)
        .saveProfile(
          fullName: _fullNameController.text,
          dateOfBirth: _dateOfBirth!,
          address: _addressController.text,
          mobileNumber: _mobileController.text,
        );
    if (ok && mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Profile saved.')));
    }
  }

  Future<void> _logout() async {
    ref.read(profileControllerProvider.notifier).clear();
    await ref.read(authControllerProvider.notifier).signOut();
    if (mounted) {
      context.go(AppRoutes.login);
    }
  }

  Future<void> _confirmDeleteAccount() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Profile Permanently?'),
        content: const Text(
          'This will permanently delete your account, profile details, saved '
          'onboarding answers, avatar photo, and app data. This action cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(ctx).colorScheme.error,
              foregroundColor: Theme.of(ctx).colorScheme.onError,
            ),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Delete Permanently'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    final deleted = await ref
        .read(profileControllerProvider.notifier)
        .deleteAccount();
    if (deleted && mounted) {
      context.go(AppRoutes.welcome);
    }
  }

  String _formatMinutes(int minutes) {
    final normalized = ((minutes % 1440) + 1440) % 1440;
    final h = normalized ~/ 60;
    final m = normalized % 60;
    final period = h >= 12 ? 'PM' : 'AM';
    final h12 = h == 0 ? 12 : (h > 12 ? h - 12 : h);
    return '$h12:${m.toString().padLeft(2, '0')} $period';
  }

  Future<void> _saveInlinePrefs({
    String? languageCode,
    List<String>? sleepGoals,
    int? bedtimeMinutes,
    int? wakeTimeMinutes,
    String? dietaryPreference,
    List<String>? relaxationPreferences,
    String? ageGroup,
  }) async {
    final profile = ref.read(profileControllerProvider).profile;
    final onboarding = ref.read(onboardingControllerProvider);
    final locale = ref.read(appLocaleProvider);

    final nextLang =
        languageCode ?? profile?.languageCode ?? locale.languageCode;
    final nextGoals =
        sleepGoals ?? profile?.sleepGoals ?? onboarding.sleepGoals;
    final nextBed =
        bedtimeMinutes ?? profile?.bedtimeMinutes ?? onboarding.bedtimeMinutes;
    final nextWake =
        wakeTimeMinutes ??
        profile?.wakeTimeMinutes ??
        onboarding.wakeTimeMinutes;
    final nextDiet =
        dietaryPreference ??
        profile?.dietaryPreference ??
        onboarding.dietaryPreference;
    final nextRelax =
        relaxationPreferences ??
        profile?.relaxationPreferences ??
        onboarding.relaxationPreferences;
    final nextAgeGroup = ageGroup ?? profile?.ageGroup ?? onboarding.ageGroup;

    final ok = await ref
        .read(profileControllerProvider.notifier)
        .saveOnboardingPreferences(
          languageCode: nextLang,
          sleepGoals: nextGoals,
          bedtimeMinutes: nextBed,
          wakeTimeMinutes: nextWake,
          dietaryPreference: nextDiet,
          relaxationPreferences: nextRelax,
          ageGroup: nextAgeGroup,
        );
    if (ok && mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Preference updated.')));
    }
  }

  Future<void> _editSingleChoice({
    required String title,
    required List<(String, String)> options,
    required String? currentValue,
    required ValueChanged<String> onSelected,
  }) async {
    final chosen = await showModalBottomSheet<String>(
      context: context,
      builder: (ctx) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          padding: const EdgeInsets.all(AppSpacing.md),
          children: [
            Text(title, style: Theme.of(ctx).textTheme.titleMedium),
            const SizedBox(height: AppSpacing.sm),
            for (final (id, label) in options)
              ListTile(
                title: Text(label),
                trailing: currentValue == id
                    ? Icon(
                        Icons.check_circle_rounded,
                        color: Theme.of(ctx).colorScheme.secondary,
                      )
                    : null,
                onTap: () => Navigator.of(ctx).pop(id),
              ),
          ],
        ),
      ),
    );
    if (chosen != null) onSelected(chosen);
  }

  Future<void> _editMultiChoice({
    required String title,
    required List<(String, String)> options,
    required List<String> currentValues,
    required ValueChanged<List<String>> onSaved,
  }) async {
    final selected = List<String>.from(currentValues);
    final result = await showModalBottomSheet<List<String>>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(title, style: Theme.of(ctx).textTheme.titleMedium),
                const SizedBox(height: AppSpacing.sm),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final (id, label) in options)
                      FilterChip(
                        label: Text(label),
                        selected: selected.contains(id),
                        onSelected: (v) {
                          setModalState(() {
                            if (v) {
                              selected.add(id);
                            } else {
                              selected.remove(id);
                            }
                          });
                        },
                      ),
                  ],
                ),
                const SizedBox(height: AppSpacing.md),
                NidraquellButton(
                  label: 'Save',
                  variant: NidraquellButtonVariant.gold,
                  onPressed: () => Navigator.of(ctx).pop(selected),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    if (result != null) onSaved(result);
  }

  Future<void> _editTime({
    required int initialMinutes,
    required ValueChanged<int> onPicked,
  }) async {
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(
        hour: (initialMinutes ~/ 60) % 24,
        minute: initialMinutes % 60,
      ),
    );
    if (picked != null) {
      onPicked(picked.hour * 60 + picked.minute);
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(profileControllerProvider);
    final onboarding = ref.watch(onboardingControllerProvider);
    final locale = ref.watch(appLocaleProvider);
    final strings = AppStrings.of(locale);
    final themeMode = ref.watch(appThemeModeProvider);
    final isDark = themeMode == ThemeMode.dark;
    final reducedMotion = AppMotion.isReducedMotion(context);
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final profile = state.profile;
    final avatarUrl = profile?.avatarUrl;
    final uniqueId = (profile?.uniqueId.isNotEmpty ?? false)
        ? profile!.uniqueId
        : 'Generating...';
    final displayLang =
        (profile?.languageCode ?? ref.read(appLocaleProvider).languageCode) ==
            'hi'
        ? 'हिन्दी (Hindi)'
        : 'English';
    final displayDiet =
        profile?.dietaryPreference ?? onboarding.dietaryPreference ?? 'Not set';
    final displayAgeGroup =
        profile?.ageGroup ?? onboarding.ageGroup ?? 'Not set';
    final displayGoals = (profile?.sleepGoals.isNotEmpty ?? false)
        ? profile!.sleepGoals
        : onboarding.sleepGoals;
    final displayRelax = (profile?.relaxationPreferences.isNotEmpty ?? false)
        ? profile!.relaxationPreferences
        : onboarding.relaxationPreferences;
    final displayBedtime = profile?.bedtimeMinutes ?? onboarding.bedtimeMinutes;
    final displayWake = profile?.wakeTimeMinutes ?? onboarding.wakeTimeMinutes;

    return Scaffold(
      appBar: AppBar(title: const Text('Profile')),
      body: SafeArea(
        child: state.isLoading && profile == null
            ? const Center(child: NidraquellLoadingIndicator())
            : SingleChildScrollView(
                child: ResponsiveContentContainer(
                  maxWidth: AppConstants.maxFormWidth,
                  child: Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // 1. Profile Picture / Avatar
                        Center(
                          child: InkWell(
                            borderRadius: BorderRadius.circular(56),
                            onTap: state.isUploadingAvatar
                                ? null
                                : _pickAndUploadAvatar,
                            child: Stack(
                              alignment: Alignment.bottomRight,
                              children: [
                                CircleAvatar(
                                  radius: 52,
                                  backgroundColor: scheme.surfaceContainerHigh,
                                  backgroundImage:
                                      (avatarUrl != null &&
                                          avatarUrl.isNotEmpty)
                                      ? NetworkImage(avatarUrl)
                                      : null,
                                  child:
                                      (avatarUrl == null || avatarUrl.isEmpty)
                                      ? Icon(
                                          Icons.person_rounded,
                                          size: 52,
                                          color: scheme.secondary,
                                        )
                                      : null,
                                ),
                                CircleAvatar(
                                  radius: 16,
                                  backgroundColor: scheme.secondary,
                                  child: state.isUploadingAvatar
                                      ? const SizedBox(
                                          width: 14,
                                          height: 14,
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2,
                                          ),
                                        )
                                      : Icon(
                                          Icons.camera_alt_outlined,
                                          size: 16,
                                          color: scheme.onSecondary,
                                        ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: AppSpacing.sm),

                        // 2. Unique ID (NDQ-XXXXXX, read-only) & Email (read-only)
                        Center(
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: scheme.surfaceContainer,
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(color: scheme.outlineVariant),
                            ),
                            child: Text(
                              uniqueId,
                              style: textTheme.labelLarge?.copyWith(
                                letterSpacing: 1.5,
                                color: scheme.secondary,
                              ),
                            ),
                          ),
                        ),
                        if ((profile?.email.isNotEmpty ?? false) ||
                            (ref
                                    .watch(authControllerProvider)
                                    .user
                                    ?.email
                                    .isNotEmpty ??
                                false)) ...[
                          const SizedBox(height: 6),
                          Center(
                            child: Text(
                              (profile?.email.isNotEmpty ?? false)
                                  ? profile!.email
                                  : ref
                                        .watch(authControllerProvider)
                                        .user!
                                        .email,
                              style: textTheme.bodySmall,
                            ),
                          ),
                        ],
                        const SizedBox(height: AppSpacing.lg),

                        // 3. Full Name (Mandatory)
                        TextFormField(
                          controller: _fullNameController,
                          textInputAction: TextInputAction.next,
                          decoration: const InputDecoration(
                            labelText: 'Full Name *',
                            border: OutlineInputBorder(),
                          ),
                          validator: (value) {
                            if (value == null || value.trim().length < 2) {
                              return 'Full name is required.';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: AppSpacing.md),

                        // 4. Date of Birth (Mandatory, verified 18+)
                        InkWell(
                          onTap: _pickDob,
                          borderRadius: BorderRadius.circular(8),
                          child: InputDecorator(
                            decoration: InputDecoration(
                              labelText: 'Date of Birth (18+) *',
                              border: const OutlineInputBorder(),
                              errorText: _dobError,
                              suffixIcon: const Icon(Icons.calendar_today),
                            ),
                            child: Text(
                              _dateOfBirth == null
                                  ? 'Select Date of Birth'
                                  : '${AuthValidators.formatIsoDate(_dateOfBirth!)} (Age ${AuthValidators.calculateAge(_dateOfBirth!)})',
                              style: textTheme.bodyLarge,
                            ),
                          ),
                        ),
                        const SizedBox(height: AppSpacing.md),

                        // 5. Address (Mandatory)
                        TextFormField(
                          controller: _addressController,
                          maxLines: 2,
                          textInputAction: TextInputAction.next,
                          decoration: const InputDecoration(
                            labelText: 'Address *',
                            border: OutlineInputBorder(),
                          ),
                          validator: (value) {
                            if (value == null || value.trim().length < 4) {
                              return 'Address is required.';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: AppSpacing.md),

                        // 6. Mobile Number (Mandatory)
                        TextFormField(
                          controller: _mobileController,
                          keyboardType: TextInputType.phone,
                          textInputAction: TextInputAction.done,
                          decoration: const InputDecoration(
                            labelText: 'Mobile Number *',
                            border: OutlineInputBorder(),
                          ),
                          validator: (value) {
                            if (value == null || value.trim().length < 7) {
                              return 'Valid mobile number is required.';
                            }
                            return null;
                          },
                        ),
                        if (state.error != null) ...[
                          const SizedBox(height: AppSpacing.sm),
                          Text(
                            state.error!,
                            style: textTheme.bodySmall?.copyWith(
                              color: scheme.error,
                            ),
                          ),
                        ],
                        const SizedBox(height: AppSpacing.lg),

                        // 7. Saved Onboarding Questionnaire Answers (direct in-place editing)
                        NidraquellCard(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Saved Onboarding Preferences',
                                style: textTheme.titleMedium,
                              ),
                              const SizedBox(height: AppSpacing.xs),
                              _SummaryRow(
                                label: 'Language',
                                value: displayLang,
                                onEdit: () => _editSingleChoice(
                                  title: 'Language',
                                  options: const [
                                    ('en', 'English'),
                                    ('hi', 'हिन्दी (Hindi)'),
                                  ],
                                  currentValue:
                                      profile?.languageCode ??
                                      locale.languageCode,
                                  onSelected: (v) =>
                                      _saveInlinePrefs(languageCode: v),
                                ),
                              ),
                              _SummaryRow(
                                label: 'Meal Type / Diet',
                                value: displayDiet,
                                onEdit: () => _editSingleChoice(
                                  title: 'Meal Type / Diet',
                                  options: strings.dietaryOptions,
                                  currentValue:
                                      profile?.dietaryPreference ??
                                      onboarding.dietaryPreference,
                                  onSelected: (v) =>
                                      _saveInlinePrefs(dietaryPreference: v),
                                ),
                              ),
                              _SummaryRow(
                                label: 'Age Group',
                                value: displayAgeGroup,
                                onEdit: () => _editSingleChoice(
                                  title: 'Age Group',
                                  options: const [
                                    ('18–24', '18–24'),
                                    ('25–34', '25–34'),
                                    ('35–44', '35–44'),
                                    ('45–54', '45–54'),
                                    ('55+', '55+'),
                                  ],
                                  currentValue:
                                      profile?.ageGroup ?? onboarding.ageGroup,
                                  onSelected: (v) =>
                                      _saveInlinePrefs(ageGroup: v),
                                ),
                              ),
                              _SummaryRow(
                                label: 'Bedtime',
                                value: _formatMinutes(displayBedtime),
                                onEdit: () => _editTime(
                                  initialMinutes: displayBedtime,
                                  onPicked: (m) =>
                                      _saveInlinePrefs(bedtimeMinutes: m),
                                ),
                              ),
                              _SummaryRow(
                                label: 'Wake-up Time',
                                value: _formatMinutes(displayWake),
                                onEdit: () => _editTime(
                                  initialMinutes: displayWake,
                                  onPicked: (m) =>
                                      _saveInlinePrefs(wakeTimeMinutes: m),
                                ),
                              ),
                              _SummaryRow(
                                label: 'Sleep Goals',
                                value: displayGoals.isEmpty
                                    ? 'None selected'
                                    : displayGoals.join(', '),
                                onEdit: () => _editMultiChoice(
                                  title: 'Sleep Goals',
                                  options: strings.sleepGoalOptions,
                                  currentValues: displayGoals,
                                  onSaved: (vals) =>
                                      _saveInlinePrefs(sleepGoals: vals),
                                ),
                              ),
                              _SummaryRow(
                                label: 'Relaxation Preferences',
                                value: displayRelax.isEmpty
                                    ? 'None selected'
                                    : displayRelax.join(', '),
                                onEdit: () => _editMultiChoice(
                                  title: 'Relaxation Preferences',
                                  options: strings.relaxationOptions,
                                  currentValues: displayRelax,
                                  onSaved: (vals) => _saveInlinePrefs(
                                    relaxationPreferences: vals,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: AppSpacing.lg),

                        NidraquellButton(
                          label: 'Save Profile',
                          variant: NidraquellButtonVariant.gold,
                          fullWidth: true,
                          isLoading: state.isSaving,
                          onPressed: _saveProfile,
                        ),
                        const SizedBox(height: AppSpacing.lg),

                        // 8. Existing Settings & Subscriptions (preserved in full)
                        const NidraquellSectionHeader(
                          title: 'Appearance & Language',
                          subtitle: 'Premium dark mode is enabled by default.',
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        NidraquellCard(
                          padding: EdgeInsets.zero,
                          child: Column(
                            children: [
                              SwitchListTile(
                                title: Text(
                                  'Dark Mode',
                                  style: textTheme.titleMedium,
                                ),
                                subtitle: Text(
                                  isDark
                                      ? 'Deep Navy & Champagne Gold'
                                      : 'Soft Off-White light foundation',
                                  style: textTheme.bodySmall,
                                ),
                                secondary: ExcludeSemantics(
                                  child: Icon(
                                    isDark
                                        ? Icons.dark_mode_rounded
                                        : Icons.light_mode_rounded,
                                    color: scheme.secondary,
                                  ),
                                ),
                                value: isDark,
                                onChanged: (value) {
                                  ref
                                      .read(appThemeModeProvider.notifier)
                                      .setThemeMode(
                                        value
                                            ? ThemeMode.dark
                                            : ThemeMode.light,
                                      );
                                },
                              ),
                              const Divider(),
                              ListTile(
                                leading: ExcludeSemantics(
                                  child: Icon(
                                    Icons.translate_rounded,
                                    color: scheme.primary,
                                  ),
                                ),
                                title: Text(
                                  'Language',
                                  style: textTheme.titleMedium,
                                ),
                                subtitle: Text(
                                  locale.languageCode == 'hi'
                                      ? 'हिन्दी (Hindi)'
                                      : 'English',
                                  style: textTheme.bodySmall,
                                ),
                                trailing: const ExcludeSemantics(
                                  child: Icon(Icons.chevron_right_rounded),
                                ),
                                onTap: () =>
                                    context.push(AppRoutes.languageSelection),
                              ),
                              const Divider(),
                              ListTile(
                                leading: ExcludeSemantics(
                                  child: Icon(
                                    Icons.accessibility_new_rounded,
                                    color: scheme.primary,
                                  ),
                                ),
                                title: Text(
                                  'Reduced Motion',
                                  style: textTheme.titleMedium,
                                ),
                                subtitle: Text(
                                  reducedMotion
                                      ? 'Active (following system setting)'
                                      : 'Standard calm transitions active',
                                  style: textTheme.bodySmall,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: AppSpacing.lg),
                        const NidraquellSectionHeader(
                          title: 'Subscriptions & App Settings',
                          subtitle:
                              'Manage membership, reminders, and app tools.',
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        NidraquellCard(
                          padding: EdgeInsets.zero,
                          child: Column(
                            children: [
                              _SettingsNavRow(
                                icon: Icons.workspace_premium_outlined,
                                label:
                                    profile != null &&
                                        !profile.hasPaidPlan &&
                                        !profile.isAdmin
                                    ? 'Subscriptions (${profile.isTrialExpired ? 'Trial ended' : '${profile.trialDaysRemaining}d trial left'})'
                                    : 'Subscriptions',
                                onTap: () =>
                                    context.push(AppRoutes.subscriptions),
                              ),
                              const Divider(),
                              _SettingsNavRow(
                                icon: Icons.notifications_outlined,
                                label: strings.notificationsTitle,
                                onTap: () =>
                                    context.push(AppRoutes.notifications),
                              ),
                              const Divider(),
                              _SettingsNavRow(
                                icon: Icons.person_outline_rounded,
                                label: 'Profile Setup',
                                onTap: () =>
                                    context.push(AppRoutes.profileSetup),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: AppSpacing.lg),

                        // Admin Dashboard (strictly visible to role == 'admin')
                        if (profile?.isAdmin == true) ...[
                          NidraquellCard(
                            padding: EdgeInsets.zero,
                            child: _SettingsNavRow(
                              icon: Icons.admin_panel_settings_outlined,
                              label: strings.adminDashboardTitle,
                              onTap: () => context.push(AppRoutes.admin),
                            ),
                          ),
                          const SizedBox(height: AppSpacing.lg),
                        ],

                        // 9. Logout Button
                        NidraquellButton(
                          label: 'Logout',
                          variant: NidraquellButtonVariant.secondary,
                          icon: Icons.logout_rounded,
                          fullWidth: true,
                          onPressed: _logout,
                        ),
                        const SizedBox(height: AppSpacing.sm),

                        // 9. Delete Profile Permanently Button (destructive)
                        OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                            foregroundColor: scheme.error,
                            side: BorderSide(color: scheme.error),
                            minimumSize: const Size.fromHeight(48),
                          ),
                          icon: state.isDeleting
                              ? SizedBox(
                                  width: 16,
                                  height: 16,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: scheme.error,
                                  ),
                                )
                              : const Icon(Icons.delete_forever_rounded),
                          label: const Text('Delete Profile Permanently'),
                          onPressed: state.isDeleting
                              ? null
                              : _confirmDeleteAccount,
                        ),
                        const SizedBox(height: AppSpacing.xl),

                        // 10. Footer Credit
                        Center(
                          child: Text(
                            'Designed by Rupesh Bhardwaj',
                            textAlign: TextAlign.center,
                            style: textTheme.bodySmall?.copyWith(
                              color: scheme.onSurfaceVariant,
                              letterSpacing: 0.4,
                            ),
                          ),
                        ),
                        const SizedBox(height: AppSpacing.md),
                      ],
                    ),
                  ),
                ),
              ),
      ),
    );
  }
}

class _SummaryRow extends StatelessWidget {
  const _SummaryRow({required this.label, required this.value, this.onEdit});

  final String label;
  final String value;
  final VoidCallback? onEdit;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          SizedBox(
            width: 120,
            child: Text(
              label,
              style: textTheme.bodySmall?.copyWith(fontWeight: FontWeight.w600),
            ),
          ),
          Expanded(child: Text(value, style: textTheme.bodySmall)),
          if (onEdit != null)
            IconButton(
              icon: const Icon(Icons.edit_outlined, size: 18),
              tooltip: 'Edit $label',
              onPressed: onEdit,
            ),
        ],
      ),
    );
  }
}

class _SettingsNavRow extends StatelessWidget {
  const _SettingsNavRow({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return ListTile(
      leading: ExcludeSemantics(child: Icon(icon, color: scheme.primary)),
      title: Text(label, style: Theme.of(context).textTheme.titleMedium),
      trailing: const ExcludeSemantics(
        child: Icon(Icons.chevron_right_rounded),
      ),
      onTap: onTap,
    );
  }
}
