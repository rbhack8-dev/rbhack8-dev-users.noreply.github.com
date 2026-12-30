/// Centralized Postgres table names for NIDRAQUELL's Supabase backend.
///
/// Mirrors the schema created in
/// `supabase/migrations/20261226000001_initial_schema.sql`.
abstract final class SupabaseTables {
  // Private user & account tables
  static const String profiles = 'profiles';
  static const String userPreferences = 'user_preferences';
  static const String sleepDiaries = 'sleep_diaries';
  static const String therapyProgress = 'therapy_progress';
  static const String routineProgress = 'routine_progress';
  static const String dietProgress = 'diet_progress';
  static const String subscriptions = 'subscriptions';
  static const String paymentEvents = 'payment_events';
  static const String aiConversations = 'ai_conversations';
  static const String notifications = 'notifications';
  static const String userFeedback = 'user_feedback';
  static const String userSavedItems = 'user_saved_items';
  static const String audioPlaylists = 'audio_playlists';
  static const String audioPlaylistItems = 'audio_playlist_items';
  static const String audioRecentlyPlayed = 'audio_recently_played';
  static const String videoProgress = 'video_progress';
  static const String mealCompletions = 'meal_completions';
  static const String aiRateLimits = 'ai_rate_limits';
  static const String aiAuditLogs = 'ai_audit_logs';
  static const String subscriptionPlans = 'subscription_plans';
  static const String adminRoleMembers = 'admin_role_members';
  static const String adminAuditEvents = 'admin_audit_events';

  // Public published educational content tables
  static const String traditions = 'traditions';
  static const String techniques = 'techniques';
  static const String techniqueTranslations = 'technique_translations';
  static const String evidenceSources = 'evidence_sources';
  static const String therapyDays = 'therapy_days';
  static const String lessons = 'lessons';
  static const String hypnosisVideos = 'hypnosis_videos';
  static const String audioTracks = 'audio_tracks';
  static const String dietPlans = 'diet_plans';
  static const String mealOptions = 'meal_options';
  static const String dailyRoutines = 'daily_routines';

  // Admin-only editorial review table
  static const String contentReviews = 'content_reviews';

  /// All 23 backend tables for schema validation and diagnostics.
  static const List<String> all = [
    profiles,
    userPreferences,
    traditions,
    techniques,
    techniqueTranslations,
    evidenceSources,
    therapyDays,
    lessons,
    hypnosisVideos,
    audioTracks,
    dietPlans,
    mealOptions,
    dailyRoutines,
    sleepDiaries,
    therapyProgress,
    routineProgress,
    dietProgress,
    subscriptions,
    paymentEvents,
    aiConversations,
    notifications,
    userFeedback,
    userSavedItems,
    audioPlaylists,
    audioPlaylistItems,
    audioRecentlyPlayed,
    videoProgress,
    mealCompletions,
    aiRateLimits,
    aiAuditLogs,
    subscriptionPlans,
    adminRoleMembers,
    adminAuditEvents,
    contentReviews,
  ];
}
