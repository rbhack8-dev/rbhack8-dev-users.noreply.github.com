import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/router/app_routes.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/l10n/app_locale_provider.dart';
import '../../../core/l10n/app_strings.dart';
import '../../../core/motion/app_motion.dart';
import '../../../core/theme/app_spacing.dart';
import '../../auth/presentation/auth_controller.dart';
import 'onboarding_controller.dart';

/// 1. Splash screen that checks persisted onboarding & auth session state
/// before routing to the appropriate destination.
class SplashScreen extends ConsumerStatefulWidget {
  const SplashScreen({super.key});

  @override
  ConsumerState<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends ConsumerState<SplashScreen> {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final delay = AppMotion.isReducedMotion(context)
          ? const Duration(milliseconds: 250)
          : const Duration(milliseconds: 900);
      _timer = Timer(delay, _routeNext);
    });
  }

  void _routeNext() {
    if (!mounted) return;
    final authState = ref.read(authControllerProvider);
    final onboarding = ref.read(onboardingControllerProvider);

    if (authState.isAuthenticated || onboarding.completed) {
      context.go(AppRoutes.home);
    } else {
      context.go(AppRoutes.welcome);
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final strings = AppStrings.of(ref.watch(appLocaleProvider));

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 84,
                height: 84,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: scheme.surfaceContainer,
                  border: Border.all(
                    color: scheme.secondary.withValues(alpha: 0.7),
                    width: 1.5,
                  ),
                ),
                child: ExcludeSemantics(
                  child: Icon(
                    Icons.bedtime_rounded,
                    size: 40,
                    color: scheme.secondary,
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              Text(
                AppConstants.appName,
                style: textTheme.headlineLarge?.copyWith(letterSpacing: 3.0),
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                strings.tagline,
                style: textTheme.bodyMedium?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
