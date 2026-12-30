import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/router/app_routes.dart';
import '../../../app/theme/app_theme_mode_provider.dart';
import '../../../core/l10n/app_locale_provider.dart';
import '../../../core/l10n/app_strings.dart';
import '../../../core/motion/app_motion.dart';
import '../../../core/responsive/responsive_layout.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../shared/widgets/nidraquell_button.dart';
import '../../../shared/widgets/nidraquell_card.dart';
import '../../../shared/widgets/nidraquell_section_header.dart';
import '../../auth/presentation/auth_controller.dart';
import '../../onboarding/presentation/onboarding_controller.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final themeMode = ref.watch(appThemeModeProvider);
    final isDark = themeMode == ThemeMode.dark;
    final locale = ref.watch(appLocaleProvider);
    final strings = AppStrings.of(locale);
    final authState = ref.watch(authControllerProvider);
    final onboarding = ref.watch(onboardingControllerProvider);
    final reducedMotion = AppMotion.isReducedMotion(context);
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: SafeArea(
        child: SingleChildScrollView(
          child: ResponsiveContentContainer(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const NidraquellSectionHeader(
                  title: 'Account',
                  subtitle: 'Session managed securely by Supabase Auth.',
                ),
                const SizedBox(height: AppSpacing.sm),
                NidraquellCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          ExcludeSemantics(
                            child: Icon(
                              authState.isAuthenticated
                                  ? Icons.verified_user_rounded
                                  : Icons.person_outline_rounded,
                              color: authState.isAuthenticated
                                  ? scheme.secondary
                                  : scheme.primary,
                            ),
                          ),
                          const SizedBox(width: AppSpacing.sm),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  authState.isAuthenticated
                                      ? (onboarding.displayName.isNotEmpty
                                            ? onboarding.displayName
                                            : authState.user?.displayName ??
                                                  'Signed-in Member')
                                      : 'Not signed in',
                                  style: textTheme.titleMedium,
                                ),
                                Text(
                                  authState.isAuthenticated
                                      ? authState.user?.email ?? ''
                                      : authState.isConfigured
                                      ? 'Sign in to sync your profile securely.'
                                      : 'Supabase env vars not configured.',
                                  style: textTheme.bodySmall,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.md),
                      if (authState.isAuthenticated)
                        NidraquellButton(
                          label: strings.logoutBtn,
                          variant: NidraquellButtonVariant.secondary,
                          icon: Icons.logout_rounded,
                          isLoading: authState.isLoading,
                          fullWidth: true,
                          onPressed: () async {
                            await ref
                                .read(authControllerProvider.notifier)
                                .signOut();
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(strings.signedOutMessage),
                                ),
                              );
                              context.go(AppRoutes.welcome);
                            }
                          },
                        )
                      else
                        NidraquellButton(
                          label: strings.loginBtn,
                          variant: NidraquellButtonVariant.gold,
                          icon: Icons.login_rounded,
                          fullWidth: true,
                          onPressed: () => context.push(AppRoutes.login),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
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
                        title: Text('Dark Mode', style: textTheme.titleMedium),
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
                                value ? ThemeMode.dark : ThemeMode.light,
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
                        title: Text('Language', style: textTheme.titleMedium),
                        subtitle: Text(
                          locale.languageCode == 'hi'
                              ? 'हिन्दी (Hindi)'
                              : 'English',
                          style: textTheme.bodySmall,
                        ),
                        trailing: const ExcludeSemantics(
                          child: Icon(Icons.chevron_right_rounded),
                        ),
                        onTap: () => context.push(AppRoutes.languageSelection),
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
                  title: 'Onboarding & Navigation',
                  subtitle: 'Verify onboarding, auth, and placeholder routes.',
                ),
                const SizedBox(height: AppSpacing.sm),
                NidraquellCard(
                  padding: EdgeInsets.zero,
                  child: Column(
                    children: [
                      _NavRow(
                        icon: Icons.auto_awesome_rounded,
                        label: 'Onboarding Welcome',
                        onTap: () => context.push(AppRoutes.welcome),
                      ),
                      const Divider(),
                      _NavRow(
                        icon: Icons.person_outline_rounded,
                        label: 'Profile Setup',
                        onTap: () => context.push(AppRoutes.profileSetup),
                      ),
                      const Divider(),
                      _NavRow(
                        icon: Icons.lock_outline_rounded,
                        label: 'Sign Up',
                        onTap: () => context.push(AppRoutes.signUp),
                      ),
                      const Divider(),
                      _NavRow(
                        icon: Icons.workspace_premium_outlined,
                        label: 'Subscriptions',
                        onTap: () => context.push(AppRoutes.subscriptions),
                      ),
                      const Divider(),
                      _NavRow(
                        icon: Icons.notifications_outlined,
                        label: strings.notificationsTitle,
                        onTap: () => context.push(AppRoutes.notifications),
                      ),
                      const Divider(),
                      _NavRow(
                        icon: Icons.admin_panel_settings_outlined,
                        label: strings.adminDashboardTitle,
                        onTap: () => context.push(AppRoutes.admin),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _NavRow extends StatelessWidget {
  const _NavRow({required this.icon, required this.label, required this.onTap});

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return ListTile(
      leading: ExcludeSemantics(child: Icon(icon, color: scheme.primary)),
      title: Text(label, style: textTheme.bodyLarge),
      trailing: const ExcludeSemantics(
        child: Icon(Icons.chevron_right_rounded),
      ),
      onTap: onTap,
    );
  }
}
