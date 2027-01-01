/// Named route paths for NIDRAQUELL's declarative GoRouter configuration.
abstract final class AppRoutes {
  static const String home = '/';
  static const String splash = '/splash';
  static const String welcome = '/welcome';
  static const String languageSelection = '/onboarding/language';
  static const String onboardingIntro = '/onboarding/intro';
  static const String sleepGoals = '/onboarding/goals';
  static const String preferredBedtime = '/onboarding/bedtime';
  static const String preferredWakeTime = '/onboarding/wake-time';
  static const String dietaryPreference = '/onboarding/diet';
  static const String relaxationPreferences = '/onboarding/relaxation';
  static const String profileSetup = '/onboarding/profile';
  static const String onboarding = '/onboarding';

  static const String auth = '/auth';
  static const String signUp = '/auth/sign-up';
  static const String login = '/auth/login';
  static const String forgotPassword = '/auth/forgot-password';
  static const String verifyEmail = '/auth/verify-email';
  static const String termsAcceptance = '/legal/terms';
  static const String privacyAcceptance = '/legal/privacy';
  static const String avatarUpload = '/onboarding/avatar';

  static const String traditions = '/traditions';
  static const String techniqueDetail = '/techniques/:techniqueId';
  static String techniqueDetailPath(String id) => '/techniques/$id';
  static const String course = '/course';
  static const String traditionDetail = '/course/tradition/:traditionId';
  static const String lessonDetail = '/course/lesson/:lessonId';
  static const String courseCompleted = '/course/completed';
  static const String journeyDay = '/journey/day/:dayNumber';
  static String journeyDayPath(int dayNumber) => '/journey/day/$dayNumber';
  static const String dailyRelaxationVideos = '/daily-relaxation-videos';
  static const String sleepingSounds = '/sleeping-sounds';
  static const String nutritionSummary = '/nutrition-summary';

  static String traditionDetailPath(String id) => '/course/tradition/$id';
  static String lessonDetailPath(String id) => '/course/lesson/$id';
  static const String lessons = '/lessons';
  static const String audio = '/audio';
  static const String video = '/video';
  static const String videoPlayer = '/video/:videoId';
  static String videoPlayerPath(String id) => '/video/$id';
  static const String nutrition = '/nutrition';
  static const String sleepDiary = '/sleep-diary';
  static const String progress = '/progress';
  static const String aiCoach = '/ai-coach';
  static const String subscriptions = '/subscriptions';
  static const String notifications = '/notifications';
  static const String admin = '/admin';
  static const String profile = '/profile';
  static const String settings = '/settings';
}
