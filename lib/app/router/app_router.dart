import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/motion/app_motion.dart';
import '../../features/admin/presentation/admin_screen.dart';
import '../../features/ai_coach/presentation/ai_coach_screen.dart';
import '../../features/audio/presentation/audio_screen.dart';
import '../../features/auth/presentation/auth_controller.dart';
import '../../features/auth/presentation/email_verification_screen.dart';
import '../../features/auth/presentation/forgot_password_screen.dart';
import '../../features/auth/presentation/login_screen.dart';
import '../../features/auth/presentation/sign_up_screen.dart';
import '../../features/course/presentation/course_completion_screen.dart';
import '../../features/course/presentation/lesson_detail_screen.dart';
import '../../features/course/presentation/tradition_detail_screen.dart';
import '../../features/home/presentation/home_screen.dart';
import '../../features/journey/presentation/daily_relaxation_videos_screen.dart';
import '../../features/journey/presentation/journey_day_detail_screen.dart';
import '../../features/journey/presentation/journey_screen.dart';
import '../../features/journey/presentation/nutrition_summary_screen.dart';
import '../../features/journey/presentation/sleeping_sounds_screen.dart';
import '../../features/lessons/presentation/lessons_screen.dart';
import '../../features/lessons/presentation/technique_detail_screen.dart';
import '../../features/notifications/presentation/notifications_screen.dart';
import '../../features/nutrition/presentation/nutrition_screen.dart';
import '../../features/profile/presentation/profile_controller.dart';
import '../../features/profile/presentation/profile_screen.dart';
import '../../features/onboarding/presentation/avatar_upload_step_screen.dart';
import '../../features/onboarding/presentation/dietary_preference_screen.dart';
import '../../features/onboarding/presentation/language_selection_screen.dart';
import '../../features/onboarding/presentation/onboarding_intro_screen.dart';
import '../../features/onboarding/presentation/preferred_bedtime_screen.dart';
import '../../features/onboarding/presentation/preferred_wake_time_screen.dart';
import '../../features/onboarding/presentation/privacy_acceptance_screen.dart';
import '../../features/onboarding/presentation/profile_setup_screen.dart';
import '../../features/onboarding/presentation/relaxation_preferences_screen.dart';
import '../../features/onboarding/presentation/sleep_goals_screen.dart';
import '../../features/onboarding/presentation/splash_screen.dart';
import '../../features/onboarding/presentation/terms_acceptance_screen.dart';
import '../../features/onboarding/presentation/welcome_screen.dart';
import '../../features/progress/presentation/progress_screen.dart';
import '../../features/settings/presentation/settings_screen.dart';
import '../../features/sleep_diary/presentation/sleep_diary_screen.dart';
import '../../features/subscriptions/presentation/subscriptions_screen.dart';
import '../../features/traditions/presentation/traditions_screen.dart';
import '../../features/video/presentation/video_player_screen.dart';
import '../../features/video/presentation/video_screen.dart';
import '../../shared/widgets/nidraquell_error_view.dart';
import '../shell/nidraquell_shell.dart';
import 'app_routes.dart';

final _rootNavigatorKey = GlobalKey<NavigatorState>(debugLabel: 'root');

/// Public routes reachable without an authenticated Supabase session.
const Set<String> _publicAuthRoutes = {
  AppRoutes.splash,
  AppRoutes.welcome,
  AppRoutes.onboarding,
  AppRoutes.languageSelection,
  AppRoutes.onboardingIntro,
  AppRoutes.sleepGoals,
  AppRoutes.preferredBedtime,
  AppRoutes.preferredWakeTime,
  AppRoutes.dietaryPreference,
  AppRoutes.relaxationPreferences,
  AppRoutes.profileSetup,
  AppRoutes.auth,
  AppRoutes.login,
  AppRoutes.signUp,
  AppRoutes.forgotPassword,
  AppRoutes.verifyEmail,
};

/// Allows tests to start directly at a specific route while defaulting the
/// production app to [AppRoutes.splash].
final appInitialLocationProvider = Provider<String>((ref) => AppRoutes.splash);

/// Allows widget tests to bypass the strict production auth redirect only when
/// explicitly overridden inside test harnesses.
final enforceAuthGuardProvider = Provider<bool>((ref) => true);

class _AuthRefreshNotifier extends ChangeNotifier {
  void refresh() => notifyListeners();
}

Page<void> _buildAdaptivePage({
  required BuildContext context,
  required GoRouterState state,
  required Widget child,
}) {
  return CustomTransitionPage<void>(
    key: state.pageKey,
    child: child,
    transitionDuration: AppMotion.duration(context),
    reverseTransitionDuration: AppMotion.duration(context, AppMotion.fast),
    transitionsBuilder: (context, animation, secondaryAnimation, child) {
      if (AppMotion.isReducedMotion(context)) {
        return child;
      }
      return FadeTransition(
        opacity: CurvedAnimation(parent: animation, curve: AppMotion.easeCalm),
        child: child,
      );
    },
  );
}

final appRouterProvider = Provider<GoRouter>((ref) {
  final initialLocation = ref.watch(appInitialLocationProvider);
  final enforceAuth = ref.watch(enforceAuthGuardProvider);
  final refreshNotifier = _AuthRefreshNotifier();
  ref.listen<AuthSessionState>(authControllerProvider, (prev, next) {
    if (prev?.isAuthenticated != next.isAuthenticated) {
      refreshNotifier.refresh();
    }
  });
  ref.listen<ProfileState>(profileControllerProvider, (prev, next) {
    if (prev?.profile?.role != next.profile?.role ||
        prev?.profile?.subscriptionTier != next.profile?.subscriptionTier ||
        prev?.profile?.isTrialExpired != next.profile?.isTrialExpired) {
      refreshNotifier.refresh();
    }
  });
  ref.onDispose(refreshNotifier.dispose);

  return GoRouter(
    navigatorKey: _rootNavigatorKey,
    initialLocation: initialLocation,
    refreshListenable: refreshNotifier,
    redirect: (context, state) {
      if (!enforceAuth) return null;
      final isAuthenticated = ref.read(authControllerProvider).isAuthenticated;
      final location = state.matchedLocation;
      final isPublic = _publicAuthRoutes.contains(location);

      if (!isAuthenticated && !isPublic) {
        return AppRoutes.login;
      }
      if (isAuthenticated) {
        final profile = ref.read(profileControllerProvider).profile;
        if (location == AppRoutes.admin &&
            profile != null &&
            !profile.isAdmin) {
          return AppRoutes.home;
        }
        // Post-trial lock: redirect expired 7-day free trial users straight to Subscriptions.
        const trialAllowedRoutes = {
          AppRoutes.subscriptions,
          AppRoutes.profile,
          AppRoutes.settings,
          AppRoutes.termsAcceptance,
          AppRoutes.privacyAcceptance,
          AppRoutes.languageSelection,
          AppRoutes.avatarUpload,
        };
        if (profile != null &&
            profile.isTrialExpired &&
            !isPublic &&
            !trialAllowedRoutes.contains(location)) {
          return AppRoutes.subscriptions;
        }
      }
      return null;
    },
    routes: [
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) {
          return NidraquellShell(navigationShell: navigationShell);
        },
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.home,
                name: 'home',
                builder: (context, state) => const HomeScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.course,
                name: 'course',
                builder: (context, state) => const JourneyScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.progress,
                name: 'progressTab',
                builder: (context, state) => const ProgressScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.aiCoach,
                name: 'aiCoach',
                builder: (context, state) => const AiCoachScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.profile,
                name: 'profile',
                builder: (context, state) => const ProfileScreen(),
              ),
            ],
          ),
        ],
      ),
      // Onboarding Flow
      GoRoute(
        path: AppRoutes.splash,
        name: 'splash',
        parentNavigatorKey: _rootNavigatorKey,
        pageBuilder: (context, state) => _buildAdaptivePage(
          context: context,
          state: state,
          child: const SplashScreen(),
        ),
      ),
      GoRoute(
        path: AppRoutes.welcome,
        name: 'welcome',
        parentNavigatorKey: _rootNavigatorKey,
        pageBuilder: (context, state) => _buildAdaptivePage(
          context: context,
          state: state,
          child: const WelcomeScreen(),
        ),
      ),
      GoRoute(
        path: AppRoutes.onboarding,
        redirect: (context, state) => AppRoutes.welcome,
      ),
      GoRoute(
        path: AppRoutes.languageSelection,
        name: 'languageSelection',
        parentNavigatorKey: _rootNavigatorKey,
        pageBuilder: (context, state) => _buildAdaptivePage(
          context: context,
          state: state,
          child: const LanguageSelectionScreen(),
        ),
      ),
      GoRoute(
        path: AppRoutes.onboardingIntro,
        name: 'onboardingIntro',
        parentNavigatorKey: _rootNavigatorKey,
        pageBuilder: (context, state) => _buildAdaptivePage(
          context: context,
          state: state,
          child: const OnboardingIntroScreen(),
        ),
      ),
      GoRoute(
        path: AppRoutes.sleepGoals,
        name: 'sleepGoals',
        parentNavigatorKey: _rootNavigatorKey,
        pageBuilder: (context, state) => _buildAdaptivePage(
          context: context,
          state: state,
          child: const SleepGoalsScreen(),
        ),
      ),
      GoRoute(
        path: AppRoutes.preferredBedtime,
        name: 'preferredBedtime',
        parentNavigatorKey: _rootNavigatorKey,
        pageBuilder: (context, state) => _buildAdaptivePage(
          context: context,
          state: state,
          child: const PreferredBedtimeScreen(),
        ),
      ),
      GoRoute(
        path: AppRoutes.preferredWakeTime,
        name: 'preferredWakeTime',
        parentNavigatorKey: _rootNavigatorKey,
        pageBuilder: (context, state) => _buildAdaptivePage(
          context: context,
          state: state,
          child: const PreferredWakeTimeScreen(),
        ),
      ),
      GoRoute(
        path: AppRoutes.dietaryPreference,
        name: 'dietaryPreference',
        parentNavigatorKey: _rootNavigatorKey,
        pageBuilder: (context, state) => _buildAdaptivePage(
          context: context,
          state: state,
          child: const DietaryPreferenceScreen(),
        ),
      ),
      GoRoute(
        path: AppRoutes.relaxationPreferences,
        name: 'relaxationPreferences',
        parentNavigatorKey: _rootNavigatorKey,
        pageBuilder: (context, state) => _buildAdaptivePage(
          context: context,
          state: state,
          child: const RelaxationPreferencesScreen(),
        ),
      ),
      GoRoute(
        path: AppRoutes.profileSetup,
        name: 'profileSetup',
        parentNavigatorKey: _rootNavigatorKey,
        pageBuilder: (context, state) => _buildAdaptivePage(
          context: context,
          state: state,
          child: const ProfileSetupScreen(),
        ),
      ),
      // Auth Flow
      GoRoute(
        path: AppRoutes.auth,
        redirect: (context, state) => AppRoutes.login,
      ),
      GoRoute(
        path: AppRoutes.signUp,
        name: 'signUp',
        parentNavigatorKey: _rootNavigatorKey,
        pageBuilder: (context, state) => _buildAdaptivePage(
          context: context,
          state: state,
          child: const SignUpScreen(),
        ),
      ),
      GoRoute(
        path: AppRoutes.login,
        name: 'login',
        parentNavigatorKey: _rootNavigatorKey,
        pageBuilder: (context, state) => _buildAdaptivePage(
          context: context,
          state: state,
          child: const LoginScreen(),
        ),
      ),
      GoRoute(
        path: AppRoutes.forgotPassword,
        name: 'forgotPassword',
        parentNavigatorKey: _rootNavigatorKey,
        pageBuilder: (context, state) => _buildAdaptivePage(
          context: context,
          state: state,
          child: const ForgotPasswordScreen(),
        ),
      ),
      GoRoute(
        path: AppRoutes.verifyEmail,
        name: 'verifyEmail',
        parentNavigatorKey: _rootNavigatorKey,
        pageBuilder: (context, state) => _buildAdaptivePage(
          context: context,
          state: state,
          child: const EmailVerificationScreen(),
        ),
      ),
      GoRoute(
        path: AppRoutes.termsAcceptance,
        name: 'termsAcceptance',
        parentNavigatorKey: _rootNavigatorKey,
        pageBuilder: (context, state) => _buildAdaptivePage(
          context: context,
          state: state,
          child: const TermsAcceptanceScreen(),
        ),
      ),
      GoRoute(
        path: AppRoutes.privacyAcceptance,
        name: 'privacyAcceptance',
        parentNavigatorKey: _rootNavigatorKey,
        pageBuilder: (context, state) => _buildAdaptivePage(
          context: context,
          state: state,
          child: const PrivacyAcceptanceScreen(),
        ),
      ),
      GoRoute(
        path: AppRoutes.avatarUpload,
        name: 'avatarUpload',
        parentNavigatorKey: _rootNavigatorKey,
        pageBuilder: (context, state) => _buildAdaptivePage(
          context: context,
          state: state,
          child: const AvatarUploadStepScreen(),
        ),
      ),
      GoRoute(
        path: AppRoutes.traditionDetail,
        name: 'traditionDetail',
        parentNavigatorKey: _rootNavigatorKey,
        pageBuilder: (context, state) => _buildAdaptivePage(
          context: context,
          state: state,
          child: TraditionDetailScreen(
            traditionId: state.pathParameters['traditionId'] ?? '',
          ),
        ),
      ),
      GoRoute(
        path: AppRoutes.lessonDetail,
        name: 'lessonDetail',
        parentNavigatorKey: _rootNavigatorKey,
        pageBuilder: (context, state) => _buildAdaptivePage(
          context: context,
          state: state,
          child: LessonDetailScreen(
            lessonId: state.pathParameters['lessonId'] ?? '',
          ),
        ),
      ),
      GoRoute(
        path: AppRoutes.courseCompleted,
        name: 'courseCompleted',
        parentNavigatorKey: _rootNavigatorKey,
        pageBuilder: (context, state) => _buildAdaptivePage(
          context: context,
          state: state,
          child: const CourseCompletionScreen(),
        ),
      ),
      // Feature Placeholders
      GoRoute(
        path: AppRoutes.traditions,
        name: 'traditions',
        parentNavigatorKey: _rootNavigatorKey,
        pageBuilder: (context, state) => _buildAdaptivePage(
          context: context,
          state: state,
          child: const TraditionsScreen(),
        ),
      ),
      GoRoute(
        path: AppRoutes.lessons,
        name: 'lessons',
        parentNavigatorKey: _rootNavigatorKey,
        pageBuilder: (context, state) => _buildAdaptivePage(
          context: context,
          state: state,
          child: const LessonsScreen(),
        ),
      ),
      GoRoute(
        path: AppRoutes.techniqueDetail,
        name: 'techniqueDetail',
        parentNavigatorKey: _rootNavigatorKey,
        pageBuilder: (context, state) => _buildAdaptivePage(
          context: context,
          state: state,
          child: TechniqueDetailScreen(
            techniqueId: state.pathParameters['techniqueId'] ?? '',
          ),
        ),
      ),
      GoRoute(
        path: AppRoutes.sleepDiary,
        name: 'sleepDiary',
        parentNavigatorKey: _rootNavigatorKey,
        pageBuilder: (context, state) => _buildAdaptivePage(
          context: context,
          state: state,
          child: const SleepDiaryScreen(),
        ),
      ),
      GoRoute(
        path: AppRoutes.video,
        name: 'video',
        parentNavigatorKey: _rootNavigatorKey,
        pageBuilder: (context, state) => _buildAdaptivePage(
          context: context,
          state: state,
          child: const VideoScreen(),
        ),
      ),
      GoRoute(
        path: AppRoutes.videoPlayer,
        name: 'videoPlayer',
        parentNavigatorKey: _rootNavigatorKey,
        pageBuilder: (context, state) => _buildAdaptivePage(
          context: context,
          state: state,
          child: VideoPlayerDetailScreen(
            videoId: state.pathParameters['videoId'] ?? '',
          ),
        ),
      ),
      GoRoute(
        path: AppRoutes.nutrition,
        name: 'nutrition',
        parentNavigatorKey: _rootNavigatorKey,
        pageBuilder: (context, state) => _buildAdaptivePage(
          context: context,
          state: state,
          child: const NutritionScreen(),
        ),
      ),
      GoRoute(
        path: AppRoutes.audio,
        name: 'audio',
        parentNavigatorKey: _rootNavigatorKey,
        pageBuilder: (context, state) => _buildAdaptivePage(
          context: context,
          state: state,
          child: const AudioScreen(),
        ),
      ),
      GoRoute(
        path: AppRoutes.journeyDay,
        name: 'journeyDay',
        parentNavigatorKey: _rootNavigatorKey,
        pageBuilder: (context, state) {
          final day =
              int.tryParse(state.pathParameters['dayNumber'] ?? '') ?? 1;
          return _buildAdaptivePage(
            context: context,
            state: state,
            child: JourneyDayDetailScreen(dayNumber: day),
          );
        },
      ),
      GoRoute(
        path: AppRoutes.dailyRelaxationVideos,
        name: 'dailyRelaxationVideos',
        parentNavigatorKey: _rootNavigatorKey,
        pageBuilder: (context, state) => _buildAdaptivePage(
          context: context,
          state: state,
          child: const DailyRelaxationVideosScreen(),
        ),
      ),
      GoRoute(
        path: AppRoutes.sleepingSounds,
        name: 'sleepingSounds',
        parentNavigatorKey: _rootNavigatorKey,
        pageBuilder: (context, state) => _buildAdaptivePage(
          context: context,
          state: state,
          child: const SleepingSoundsScreen(),
        ),
      ),
      GoRoute(
        path: AppRoutes.nutritionSummary,
        name: 'nutritionSummary',
        parentNavigatorKey: _rootNavigatorKey,
        pageBuilder: (context, state) => _buildAdaptivePage(
          context: context,
          state: state,
          child: const NutritionSummaryScreen(),
        ),
      ),
      GoRoute(
        path: AppRoutes.subscriptions,
        name: 'subscriptions',
        parentNavigatorKey: _rootNavigatorKey,
        pageBuilder: (context, state) => _buildAdaptivePage(
          context: context,
          state: state,
          child: const SubscriptionsScreen(),
        ),
      ),
      GoRoute(
        path: AppRoutes.notifications,
        name: 'notifications',
        parentNavigatorKey: _rootNavigatorKey,
        pageBuilder: (context, state) => _buildAdaptivePage(
          context: context,
          state: state,
          child: const NotificationsScreen(),
        ),
      ),
      GoRoute(
        path: AppRoutes.admin,
        name: 'admin',
        parentNavigatorKey: _rootNavigatorKey,
        pageBuilder: (context, state) => _buildAdaptivePage(
          context: context,
          state: state,
          child: const AdminScreen(),
        ),
      ),
      GoRoute(
        path: AppRoutes.settings,
        name: 'settings',
        parentNavigatorKey: _rootNavigatorKey,
        pageBuilder: (context, state) => _buildAdaptivePage(
          context: context,
          state: state,
          child: const SettingsScreen(),
        ),
      ),
    ],
    errorBuilder: (context, state) => Scaffold(
      appBar: AppBar(title: const Text('Page Not Found')),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: NidraquellErrorView(
            title: 'Route Not Found',
            message: 'Could not open ${state.uri.path}.',
            retryLabel: 'Go Home',
            onRetry: () => context.go(AppRoutes.home),
          ),
        ),
      ),
    ),
  );
});
