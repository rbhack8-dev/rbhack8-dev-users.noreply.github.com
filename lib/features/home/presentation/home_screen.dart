import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/router/app_routes.dart';
import '../../../core/responsive/responsive_layout.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../shared/widgets/nidraquell_button.dart';
import '../../auth/presentation/auth_controller.dart';
import '../../journey/presentation/widgets/golden_card.dart';
import '../../onboarding/presentation/onboarding_controller.dart';
import '../../profile/presentation/profile_controller.dart';

/// Luxury Golden-Border Home Screen containing ONLY the 8 approved elements
/// in exact top-to-bottom order.
class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  /// Working sample guided intro video URL (can be replaced anytime).
  static const String _introVideoUrl =
      'https://yrhkmiwprgveztxosfss.supabase.co/storage/v1/object/sign/somniva-videos/Day%20001/205921.mp4?token=eyJraWQiOiI0YmZhZDUxMC1iNGM1LTQ0YWYtODljOS0zN2Y0ZjdhODRiODAiLCJhbGciOiJFUzI1NiJ9.eyJ1cmwiOiJzb21uaXZhLXZpZGVvcy9EYXkgMDAxLzIwNTkyMS5tcDQiLCJzY29wZSI6ImRvd25sb2FkIiwiaWF0IjoxNzk4MzkzNzE5LCJleHAiOjE4Mjk5Mjk3MTl9.cDlyerwky7QoOPY42SKN-s2pl19PxvTDlwdr1UTEC5XCXnZZrEl33P03zFJlVHTZCuBs2WR7ZDf9zAKZhvIWmg';

  String _greetingPrefix() {
    final hour = DateTime.now().hour;
    if (hour < 12) return 'Good Morning';
    if (hour < 17) return 'Good Afternoon';
    return 'Good Evening';
  }

  void _showComingSoon(BuildContext context, String title) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text('$title — Coming Soon!')));
  }

  String _firstName(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return '';
    return trimmed.split(RegExp(r'\s+')).first;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authState = ref.watch(authControllerProvider);
    final profileState = ref.watch(profileControllerProvider);
    final onboarding = ref.watch(onboardingControllerProvider);
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    if (authState.isAuthenticated &&
        profileState.profile == null &&
        !profileState.isLoading &&
        profileState.error == null) {
      Future.microtask(
        () => ref.read(profileControllerProvider.notifier).load(),
      );
    }

    final profile = profileState.profile;
    final rawName = (profile?.fullName.isNotEmpty ?? false)
        ? profile!.fullName
        : (authState.user?.displayName ?? onboarding.displayName);
    final firstName = _firstName(rawName);
    final greeting = firstName.isNotEmpty
        ? '${_greetingPrefix()}, $firstName'
        : _greetingPrefix();

    final isAdmin = profile?.isAdmin ?? false;
    final hasPaidPlan = profile?.hasPaidPlan ?? false;
    final showTrialBadge = !isAdmin && !hasPaidPlan;
    final trialDaysLeft = profile?.trialDaysRemaining ?? 7;
    final showIntroVideo = !(profile?.introVideoCompleted ?? false);
    final avatarUrl = profile?.avatarUrl;

    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          child: ResponsiveContentContainer(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // 1. Top Header Row: NidraQuell (left) + Profile icon/avatar (right)
                Row(
                  children: [
                    const Icon(
                      Icons.bedtime_rounded,
                      color: NidraGold.primary,
                      size: 24,
                    ),
                    const SizedBox(width: AppSpacing.xs),
                    Expanded(
                      child: Semantics(
                        header: true,
                        child: Text(
                          'NidraQuell',
                          style: textTheme.headlineSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                            letterSpacing: 1.2,
                          ),
                        ),
                      ),
                    ),
                    InkWell(
                      borderRadius: BorderRadius.circular(24),
                      onTap: () => context.go(AppRoutes.profile),
                      child: CircleAvatar(
                        radius: 20,
                        backgroundColor: scheme.surfaceContainerHigh,
                        backgroundImage:
                            (avatarUrl != null && avatarUrl.isNotEmpty)
                            ? NetworkImage(avatarUrl)
                            : null,
                        child: (avatarUrl == null || avatarUrl.isEmpty)
                            ? const Icon(
                                Icons.person_outline_rounded,
                                color: NidraGold.primary,
                              )
                            : null,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.lg),

                // 2. Greeting Section
                Text(
                  greeting,
                  style: textTheme.headlineMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Restorative Sleep Wellness',
                  style: textTheme.bodyMedium?.copyWith(
                    color: scheme.onSurfaceVariant,
                    letterSpacing: 0.3,
                  ),
                ),

                // 3. Conditional Trial Status Badge
                if (showTrialBadge) ...[
                  const SizedBox(height: AppSpacing.md),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: InkWell(
                      borderRadius: BorderRadius.circular(24),
                      onTap: () => context.push(AppRoutes.subscriptions),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 7,
                        ),
                        decoration: BoxDecoration(
                          color: NidraGold.primary.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(24),
                          border: Border.all(
                            color: NidraGold.primary.withValues(alpha: 0.7),
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.hourglass_bottom_rounded,
                              size: 16,
                              color: NidraGold.primary,
                            ),
                            const SizedBox(width: 6),
                            Text(
                              'Trial Period: $trialDaysLeft ${trialDaysLeft == 1 ? 'Day' : 'Days'} Left',
                              style: textTheme.labelMedium?.copyWith(
                                color: NidraGold.primary,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: AppSpacing.lg),

                // 4. One-Time Guided Intro Video Card
                if (showIntroVideo) ...[
                  GoldenBorderCard(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          'Guided Intro Video',
                          style: textTheme.titleSmall?.copyWith(
                            color: NidraGold.primary,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 10),
                        const EmbeddedWellnessVideoPlayer(
                          videoUrl: _introVideoUrl,
                          title: 'Welcome to NidraQuell',
                        ),
                        const SizedBox(height: 12),
                        NidraquellButton(
                          label: 'Complete',
                          variant: NidraquellButtonVariant.gold,
                          icon: Icons.check_circle_outline_rounded,
                          fullWidth: true,
                          onPressed: () async {
                            await ref
                                .read(profileControllerProvider.notifier)
                                .completeIntroVideo();
                          },
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                ],

                // 5. Primary Rectangular Card: Start Your Journey
                GoldenBorderCard(
                  onTap: () => context.go(AppRoutes.course),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 22,
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 48,
                        height: 48,
                        decoration: BoxDecoration(
                          color: NidraGold.primary.withValues(alpha: 0.16),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: const Icon(
                          Icons.route_rounded,
                          color: NidraGold.primary,
                          size: 26,
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Text(
                          'Start Your Journey',
                          style: textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      const Icon(
                        Icons.arrow_forward_ios_rounded,
                        size: 18,
                        color: NidraGold.primary,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.md),

                // 6. Two Equal Side-by-Side Square Cards: Sleep Diary & Nutrition Summary
                Row(
                  children: [
                    Expanded(
                      child: AspectRatio(
                        aspectRatio: 1.0,
                        child: GoldenBorderCard(
                          onTap: () => context.push(AppRoutes.sleepDiary),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Container(
                                width: 52,
                                height: 52,
                                decoration: BoxDecoration(
                                  color: NidraGold.primary.withValues(
                                    alpha: 0.14,
                                  ),
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(
                                  Icons.edit_calendar_rounded,
                                  color: NidraGold.primary,
                                  size: 28,
                                ),
                              ),
                              const SizedBox(height: 12),
                              Text(
                                'Sleep Diary',
                                textAlign: TextAlign.center,
                                style: textTheme.titleMedium?.copyWith(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: AspectRatio(
                        aspectRatio: 1.0,
                        child: GoldenBorderCard(
                          onTap: () => context.push(AppRoutes.nutritionSummary),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Container(
                                width: 52,
                                height: 52,
                                decoration: BoxDecoration(
                                  color: NidraGold.primary.withValues(
                                    alpha: 0.14,
                                  ),
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(
                                  Icons.restaurant_menu_rounded,
                                  color: NidraGold.primary,
                                  size: 28,
                                ),
                              ),
                              const SizedBox(height: 12),
                              Text(
                                'Nutrition Summary',
                                textAlign: TextAlign.center,
                                style: textTheme.titleMedium?.copyWith(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.md),

                // 7. Full-Width Rectangular Card: Sleeping Sounds
                GoldenBorderCard(
                  onTap: () => context.push(AppRoutes.sleepingSounds),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 20,
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.graphic_eq_rounded,
                        color: NidraGold.primary,
                        size: 26,
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Text(
                          'Sleeping Sounds',
                          style: textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      const Icon(
                        Icons.arrow_forward_ios_rounded,
                        size: 16,
                        color: NidraGold.primary,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.md),

                // 8. Full-Width Rectangular Card: Daily Relaxation Video (5 standalone videos)
                GoldenBorderCard(
                  onTap: () => context.push(AppRoutes.dailyRelaxationVideos),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 20,
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.self_improvement_rounded,
                        color: NidraGold.primary,
                        size: 26,
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Text(
                          'Daily Relaxation Video',
                          style: textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      const Icon(
                        Icons.arrow_forward_ios_rounded,
                        size: 16,
                        color: NidraGold.primary,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),

                // Upcoming Wellness Features (3 Coming Soon cards in exact order)
                _ComingSoonCard(
                  icon: Icons.medical_services_outlined,
                  title: 'Book Appointment with Psychiatrist',
                  subtitle: 'Connect with qualified sleep & mental wellness specialists.',
                  onTap: () => _showComingSoon(
                    context,
                    'Book Appointment with Psychiatrist',
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                _ComingSoonCard(
                  icon: Icons.watch_outlined,
                  title: 'Wearable Sleeping Tracking Devices',
                  subtitle:
                      'Sync smart rings, bands & watches for nightly insights.',
                  onTap: () => _showComingSoon(
                    context,
                    'Wearable Sleeping Tracking Devices',
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                _ComingSoonCard(
                  icon: Icons.medication_outlined,
                  title: 'Sleeping Medicines',
                  subtitle: 'Doctor-guided pharmacy support & educational references.',
                  onTap: () => _showComingSoon(context, 'Sleeping Medicines'),
                ),
                const SizedBox(height: AppSpacing.xl),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ComingSoonCard extends StatelessWidget {
  const _ComingSoonCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Material(
      color: isDark
          ? const Color(0xFF121936).withValues(alpha: 0.78)
          : scheme.surfaceContainerLow,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: NidraGold.primary.withValues(alpha: isDark ? 0.28 : 0.35),
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: isDark ? 0.28 : 0.06),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: NidraGold.primary.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: NidraGold.primary, size: 22),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.bodySmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: NidraGold.primary.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: NidraGold.primary.withValues(alpha: 0.55),
                  ),
                ),
                child: Text(
                  'Coming Soon',
                  style: textTheme.labelSmall?.copyWith(
                    color: NidraGold.primary,
                    fontWeight: FontWeight.w700,
                    fontSize: 10,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
