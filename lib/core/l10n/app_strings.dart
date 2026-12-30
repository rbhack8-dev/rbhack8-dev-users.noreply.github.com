import 'package:flutter/material.dart';

/// Supported app locales for NIDRAQUELL.
abstract final class AppLocales {
  static const Locale english = Locale('en');
  static const Locale hindi = Locale('hi');
  static const List<Locale> supported = [english, hindi];
}

/// Centralized English and Hindi strings for NIDRAQUELL Phase 3.
class AppStrings {
  const AppStrings._(this.isHindi);

  factory AppStrings.of(Locale locale) =>
      AppStrings._(locale.languageCode == 'hi');

  final bool isHindi;

  String get appName => 'NIDRAQUELL';
  String get tagline =>
      isHindi ? 'पुनर्स्थापनात्मक नींद कल्याण' : 'Restorative Sleep Wellness';

  // Common actions
  String get continueLabel => isHindi ? 'आगे बढ़ें' : 'Continue';
  String get skip => isHindi ? 'छोड़ें' : 'Skip';
  String get back => isHindi ? 'पीछे' : 'Back';
  String get save => isHindi ? 'सहेजें' : 'Save';
  String get getStarted => isHindi ? 'शुरू करें' : 'Get Started';
  String get done => isHindi ? 'पूर्ण' : 'Done';
  String get cancel => isHindi ? 'रद्द करें' : 'Cancel';

  // Welcome
  String get welcomeTitle =>
      isHindi ? 'शांत रातों में आपका स्वागत है' : 'Welcome to Deeper Rest';
  String get welcomeSubtitle => isHindi
      ? 'अपनी नींद, दिनचर्या और मन की शांति के लिए एक शांत, व्यक्तिगत स्थान।'
      : 'A serene, personalized sanctuary for restorative sleep, calm evenings, and gentle consistency.';
  String get alreadyHaveAccount => isHindi
      ? 'पहले से खाता है? लॉग इन करें'
      : 'Already have an account? Log In';

  // Language Selection
  String get languageTitle =>
      isHindi ? 'अपनी भाषा चुनें' : 'Choose Your Language';
  String get languageSubtitle => isHindi
      ? 'आप इसे बाद में सेटिंग्स में कभी भी बदल सकते हैं।'
      : 'You can change this anytime later in Settings.';
  String get englishLabel => 'English';
  String get englishNativeHint => 'International English';
  String get hindiLabel => 'हिन्दी (Hindi)';
  String get hindiNativeHint => 'देवनागरी लिपि';

  // Onboarding Intro
  String get introTitle =>
      isHindi ? 'NIDRAQUELL कैसे मदद करता है' : 'How NIDRAQUELL Supports You';
  String get introStep1Title =>
      isHindi ? 'व्यक्तिगत नींद लक्ष्य' : 'Personalized Sleep Goals';
  String get introStep1Body => isHindi
      ? 'अपनी आदर्श नींद की दिनचर्या और समय निर्धारित करें।'
      : 'Shape gentle bedtime and wake-up rhythms around your real life.';
  String get introStep2Title =>
      isHindi ? 'शांत रात्रि सामग्री' : 'Calming Evening Rituals';
  String get introStep2Body => isHindi
      ? 'ऑडियो, श्वास अभ्यास और पारंपरिक ज्ञान से मन शांत करें।'
      : 'Explore soundscapes, breathwork, and restorative traditions.';
  String get introStep3Title =>
      isHindi ? 'सुरक्षित और निजी' : 'Private & Secure';
  String get introStep3Body => isHindi
      ? 'आपका खाता और डेटा Supabase प्रमाणीकरण द्वारा सुरक्षित हैं।'
      : 'Your account and sessions are protected by Supabase Authentication.';

  // Sleep Goals
  String get goalsTitle => isHindi
      ? 'आपके नींद-कल्याण लक्ष्य क्या हैं?'
      : 'What are your sleep goals?';
  String get goalsSubtitle => isHindi
      ? 'एक या अधिक विकल्प चुनें।'
      : 'Select one or more goals that matter most right now.';
  List<(String, String)> get sleepGoalOptions => isHindi
      ? const [
          ('fall_asleep_faster', 'जल्दी नींद आना'),
          ('stay_asleep', 'रात भर गहरी नींद'),
          ('consistent_schedule', 'नियमित नींद समय'),
          ('reduce_stress', 'तनाव और चिंता कम करना'),
          ('morning_energy', 'सुबह ताज़गी महसूस करना'),
          ('mindful_routine', 'शाम की शांत दिनचर्या'),
        ]
      : const [
          ('fall_asleep_faster', 'Fall asleep faster'),
          ('stay_asleep', 'Sleep more deeply through the night'),
          ('consistent_schedule', 'Build a consistent schedule'),
          ('reduce_stress', 'Calm evening stress'),
          ('morning_energy', 'Wake up refreshed'),
          ('mindful_routine', 'Create a mindful wind-down'),
        ];

  // Bedtime / Wake-up
  String get bedtimeTitle =>
      isHindi ? 'आपका पसंदीदा सोने का समय' : 'Preferred Bedtime';
  String get bedtimeSubtitle => isHindi
      ? 'हम आपकी शाम की याद दिलाने और दिनचर्या इसके अनुसार बनाएंगे।'
      : 'Choose the time you ideally like to begin winding down for sleep.';
  String get wakeTimeTitle =>
      isHindi ? 'आपका पसंदीदा जागने का समय' : 'Preferred Wake-up Time';
  String get wakeTimeSubtitle => isHindi
      ? 'नियमित जागने का समय आपकी सर्कैडियन लय को संतुलित रखता है।'
      : 'A steady wake-up time anchors your natural circadian rhythm.';
  String get changeTime => isHindi ? 'समय बदलें' : 'Change Time';
  String get estimatedSleep =>
      isHindi ? 'अनुमानित नींद अवधि' : 'Estimated sleep window';

  // Dietary Preference
  String get dietTitle => isHindi ? 'आहार प्राथमिकता' : 'Dietary Preference';
  String get dietSubtitle => isHindi
      ? 'भविष्य के नींद-सहायक पोषण सुझावों को अनुकूलित करने के लिए।'
      : 'Helps tailor future sleep-supportive nutrition guidance.';
  List<(String, String)> get dietaryOptions => isHindi
      ? const [
          ('vegetarian', 'शाकाहारी (Vegetarian)'),
          ('vegan', 'वीगन (Vegan)'),
          ('eggetarian', 'अंडाहारी (Eggetarian)'),
          ('non_vegetarian', 'मांसाहारी (Non-Vegetarian)'),
          ('sattvic', 'सात्विक (Sattvic)'),
          ('no_preference', 'कोई विशेष प्राथमिकता नहीं'),
        ]
      : const [
          ('vegetarian', 'Vegetarian'),
          ('vegan', 'Vegan'),
          ('eggetarian', 'Eggetarian'),
          ('non_vegetarian', 'Non-Vegetarian'),
          ('sattvic', 'Sattvic'),
          ('no_preference', 'No preference'),
        ];

  // Relaxation Preferences
  String get relaxationTitle =>
      isHindi ? 'विश्राम सामग्री प्राथमिकताएँ' : 'Relaxation Preferences';
  String get relaxationSubtitle => isHindi
      ? 'चुनें कि आप शाम को कैसे आराम करना पसंद करते हैं।'
      : 'Select the calming formats you enjoy most before bed.';
  List<(String, String)> get relaxationOptions => isHindi
      ? const [
          ('guided_meditation', 'निर्देशित ध्यान'),
          ('breathwork', 'प्राणायाम और श्वास अभ्यास'),
          ('sleep_stories', 'नींद की कहानियाँ'),
          ('nature_sounds', 'प्रकृति की ध्वनियाँ'),
          ('instrumental_music', 'शांत संगीत'),
          ('gentle_yoga', 'हल्का योग / स्ट्रेचिंग'),
        ]
      : const [
          ('guided_meditation', 'Guided meditation'),
          ('breathwork', 'Breathwork & pranayama'),
          ('sleep_stories', 'Sleep stories'),
          ('nature_sounds', 'Nature soundscapes'),
          ('instrumental_music', 'Calm instrumental music'),
          ('gentle_yoga', 'Gentle yoga & stretching'),
        ];

  // Auth Screens
  String get signUpTitle => isHindi ? 'अपना खाता बनाएँ' : 'Create Account';
  String get signUpSubtitle => isHindi
      ? 'अपनी शांत नींद की यात्रा सुरक्षित रूप से सहेजें।'
      : 'Save your sleep preferences securely with Supabase Auth.';
  String get loginTitle => isHindi ? 'वापस स्वागत है' : 'Welcome Back';
  String get loginSubtitle => isHindi
      ? 'अपने NIDRAQUELL खाते में लॉग इन करें।'
      : 'Sign in to continue your restorative sleep journey.';
  String get forgotPasswordTitle =>
      isHindi ? 'पासवर्ड रीसेट करें' : 'Reset Password';
  String get forgotPasswordSubtitle => isHindi
      ? 'अपना पंजीकृत ईमेल दर्ज करें और हम आपको रीसेट लिंक भेजेंगे।'
      : 'Enter your registered email and we will send a reset link.';
  String get emailLabel => isHindi ? 'ईमेल पता' : 'Email address';
  String get emailHint => 'you@example.com';
  String get passwordLabel => isHindi ? 'पासवर्ड' : 'Password';
  String get confirmPasswordLabel =>
      isHindi ? 'पासवर्ड की पुष्टि करें' : 'Confirm password';
  String get passwordHint => isHindi
      ? 'कम से कम 8 अक्षर, बड़ा/छोटा अक्षर और अंक'
      : 'Min 8 chars, upper, lower & number';
  String get createAccountBtn => isHindi ? 'खाता बनाएँ' : 'Create Account';
  String get loginBtn => isHindi ? 'लॉग इन करें' : 'Log In';
  String get logoutBtn => isHindi ? 'लॉग आउट' : 'Log Out';
  String get sendResetLinkBtn =>
      isHindi ? 'रीसेट लिंक भेजें' : 'Send Reset Link';
  String get forgotPasswordLink =>
      isHindi ? 'पासवर्ड भूल गए?' : 'Forgot password?';
  String get switchToLogin => isHindi
      ? 'पहले से खाता है? लॉग इन करें'
      : 'Already have an account? Log In';
  String get switchToSignUp =>
      isHindi ? 'नया खाता चाहिए? साइन अप करें' : 'New to NIDRAQUELL? Sign Up';
  String get googleSignInBtn =>
      isHindi ? 'Google से जारी रखें' : 'Continue with Google';
  String get continueGuestHint =>
      isHindi ? 'अतिथि के रूप में देखें' : 'Preview app without signing in';
  String get orDivider => isHindi ? 'या' : 'OR';
  String get checkEmailTitle =>
      isHindi ? 'अपना ईमेल जाँचें' : 'Check Your Email';
  String get resetSentMessage => isHindi
      ? 'यदि यह ईमेल पंजीकृत है, तो पासवर्ड रीसेट लिंक भेज दिया गया है।'
      : 'If an account exists for that email, a password reset link has been sent.';
  String get verificationSentMessage => isHindi
      ? 'खाता बन गया! कृपया सत्यापन के लिए अपना ईमेल जाँचें।'
      : 'Account created! Please check your email to confirm your address before signing in.';

  // Profile Setup
  String get profileSetupTitle =>
      isHindi ? 'प्रोफ़ाइल सेटअप' : 'Set Up Your Profile';
  String get profileSetupSubtitle => isHindi
      ? 'हम आपको क्या कहकर बुलाएँ?'
      : 'Tell us how you would like NIDRAQUELL to greet you.';
  String get displayNameLabel => isHindi ? 'पूरा नाम / उपनाम' : 'Display name';
  String get displayNameHint => isHindi ? 'आपका नाम' : 'Enter your name';
  String get ageGroupLabel =>
      isHindi ? 'आयु वर्ग (वैकल्पिक)' : 'Age range (optional)';
  String get finishSetupBtn => isHindi ? 'सेटअप पूरा करें' : 'Complete Setup';

  // Config / Errors
  String get supabaseNotConfiguredTitle =>
      isHindi ? 'Supabase कॉन्फ़िगर नहीं है' : 'Supabase Not Configured';
  String get supabaseNotConfiguredBody => isHindi
      ? 'प्रमाणीकरण का उपयोग करने के लिए SUPABASE_URL और SUPABASE_PUBLISHABLE_KEY के साथ ऐप चलाएँ। (विवरण के लिए SUPABASE_SETUP.md देखें।)'
      : 'Run the app with SUPABASE_URL and SUPABASE_PUBLISHABLE_KEY via --dart-define to enable live authentication. See SUPABASE_SETUP.md for setup steps.';
  String get invalidEmail => isHindi
      ? 'कृपया एक मान्य ईमेल पता दर्ज करें।'
      : 'Please enter a valid email address.';
  String get emptyPassword =>
      isHindi ? 'कृपया अपना पासवर्ड दर्ज करें।' : 'Please enter your password.';
  String get passwordTooShort => isHindi
      ? 'पासवर्ड कम से कम 8 अक्षरों का होना चाहिए।'
      : 'Password must be at least 8 characters long.';
  String get passwordNeedsUpper => isHindi
      ? 'कम से कम एक बड़ा अक्षर (A-Z) जोड़ें।'
      : 'Include at least one uppercase letter (A-Z).';
  String get passwordNeedsLower => isHindi
      ? 'कम से कम एक छोटा अक्षर (a-z) जोड़ें।'
      : 'Include at least one lowercase letter (a-z).';
  String get passwordNeedsDigit => isHindi
      ? 'कम से कम एक अंक (0-9) जोड़ें।'
      : 'Include at least one number (0-9).';
  String get passwordsDoNotMatch =>
      isHindi ? 'दोनों पासवर्ड मेल नहीं खाते।' : 'Passwords do not match.';
  String get nameRequired =>
      isHindi ? 'कृपया अपना नाम दर्ज करें।' : 'Please enter your name.';
  String get signedOutMessage => isHindi
      ? 'आप सफलतापूर्वक लॉग आउट हो गए हैं।'
      : 'You have been signed out.';
  String get selectAtLeastOne => isHindi
      ? 'कृपया आगे बढ़ने से पहले कम से कम एक विकल्प चुनें।'
      : 'Please select at least one option to continue.';

  // Phase 5 Bottom Navigation
  String get navHome => isHindi ? 'होम' : 'Home';
  String get navJourney => isHindi ? 'यात्रा' : 'Journey';
  String get navSounds => isHindi ? 'ध्वनियाँ' : 'Sounds';
  String get navAiCoach => isHindi ? 'AI कोच' : 'AI Coach';
  String get navProfile => isHindi ? 'प्रोफ़ाइल' : 'Profile';

  // Phase 5 Home Dashboard
  String get greetingMorning => isHindi ? 'शुभ प्रभात' : 'Good morning';
  String get greetingAfternoon => isHindi ? 'शुभ दोपहर' : 'Good afternoon';
  String get greetingEvening => isHindi ? 'शुभ संध्या' : 'Good evening';
  String get greetingGuestSubtitle => isHindi
      ? 'आपकी नींद यात्रा का शांत डैशबोर्ड।'
      : 'Your calm sanctuary for restorative sleep.';
  String get dashboardLoading =>
      isHindi ? 'आपका डैशबोर्ड लोड हो रहा है…' : 'Loading your sanctuary…';
  String get dashboardErrorTitle =>
      isHindi ? 'डैशबोर्ड लोड नहीं हो सका' : 'Could Not Load Dashboard';
  String get dashboardErrorMessage => isHindi
      ? 'कृपया अपना इंटरनेट कनेक्शन जाँचें और पुनः प्रयास करें।'
      : 'Please check your connection and try again.';
  String get dashboardUnconfiguredTitle =>
      isHindi ? 'बैकएंड कॉन्फ़िगर नहीं है' : 'Backend Not Configured';
  String get dashboardUnconfiguredMessage => isHindi
      ? 'लाइव सामग्री देखने के लिए Supabase env वेरिएबल के साथ ऐप चलाएँ।'
      : 'Run with SUPABASE_URL and SUPABASE_PUBLISHABLE_KEY to load live content.';
  String get dashboardEmptyTitle =>
      isHindi ? 'अभी कोई प्रकाशित सामग्री नहीं' : 'No Published Content Yet';
  String get dashboardEmptyMessage => isHindi
      ? 'जैसे ही सामग्री प्रकाशित होगी, वह यहाँ दिखाई देगी।'
      : 'Published lessons, sounds, and routines will appear here automatically.';
  String get sampleBadge => isHindi ? 'नमूना' : 'SAMPLE';
  String get todayLessonHeading =>
      isHindi ? 'आज का 90-दिवसीय पाठ' : "Today's 90-Day Lesson";
  String courseDayLabel(int day, int total) =>
      isHindi ? 'दिन $day / $total' : 'Day $day of $total';
  String get overallProgressLabel =>
      isHindi ? 'कुल पाठ्यक्रम प्रगति' : 'Overall course progress';
  String get continueLearningBtn =>
      isHindi ? 'सीखना जारी रखें' : 'Continue Learning';
  String get dailyTechniqueHeading =>
      isHindi ? 'दैनिक विश्राम तकनीक' : 'Daily Relaxation Technique';
  String get exploreTechniqueBtn => isHindi ? 'अभ्यास देखें' : 'Explore';
  String get todayVideoHeading =>
      isHindi ? 'आज का निर्देशित वीडियो' : "Today's Guided Video";
  String get watchVideoBtn => isHindi ? 'वीडियो देखें' : 'Open Video';
  String get recommendedSoundsHeading =>
      isHindi ? 'अनुशंसित नींद ध्वनियाँ' : 'Recommended Sleep Sounds';
  String get viewAllLabel => isHindi ? 'सभी देखें' : 'View all';
  String get dailyNutritionHeading =>
      isHindi ? 'दैनिक पोषण सारांश' : 'Daily Nutrition Summary';
  String get viewNutritionBtn => isHindi ? 'योजना देखें' : 'View Plan';
  String get dailyRoutineHeading =>
      isHindi ? 'दैनिक दिनचर्या चेकलिस्ट' : 'Daily Routine Checklist';
  String get signInToSaveRoutine => isHindi
      ? 'अपनी दिनचर्या प्रगति सहेजने के लिए लॉग इन करें।'
      : 'Sign in to save your daily routine progress.';
  String get routineSaveError => isHindi
      ? 'प्रगति सहेजी नहीं जा सकी। कृपया पुनः प्रयास करें।'
      : 'Could not save progress. Please try again.';
  String get sleepDiaryShortcutTitle => isHindi ? 'नींद डायरी' : 'Sleep Diary';
  String get sleepDiaryShortcutSubtitle => isHindi
      ? 'आज की नींद और मूड दर्ज करें'
      : 'Log tonight and morning reflections';
  String get aiCoachShortcutTitle =>
      isHindi ? 'AI स्लीप कोच' : 'AI Sleep Coach';
  String get aiCoachShortcutSubtitle => isHindi
      ? 'शांत और व्यक्तिगत मार्गदर्शन पाएं'
      : 'Ask calm, personalized sleep questions';
  String get weeklyProgressHeading =>
      isHindi ? 'साप्ताहिक प्रगति सारांश' : 'Weekly Progress Summary';
  String get entriesLoggedLabel =>
      isHindi ? 'पिछले 7 दिनों की डायरी' : 'Diary entries (7d)';
  String get avgQualityLabel =>
      isHindi ? 'औसत नींद गुणवत्ता' : 'Avg sleep quality';
  String get routinesDoneLabel => isHindi ? 'आज की दिनचर्या' : 'Routines today';
  String get signInForProgressHint => isHindi
      ? 'व्यक्तिगत साप्ताहिक आँकड़े देखने के लिए लॉग इन करें।'
      : 'Sign in to track your personal weekly stats.';
  String get viewProgressBtn => isHindi ? 'प्रगति देखें' : 'View Progress';
  String minutesShort(int mins) => isHindi ? '$mins मि.' : '$mins min';
  String get noContentSection =>
      isHindi ? 'अभी उपलब्ध नहीं है।' : 'Nothing published here yet.';

  // Phase 6: 90-Day Sleep Wellness Course Framework
  String get courseTitle =>
      isHindi ? '90-दिवसीय नींद पाठ्यक्रम' : '90-Day Sleep Course';
  String get courseSubtitle => isHindi
      ? 'छह वैश्विक परंपराओं और आधुनिक कल्याण अभ्यासों की शांत यात्रा।'
      : 'Six programme sections pairing cultural traditions with modern sleep wellness.';
  String get resumeCourseBtn =>
      isHindi ? 'पाठ्यक्रम जारी रखें' : 'Resume Course';
  String get courseCompletedTitle =>
      isHindi ? 'पाठ्यक्रम पूर्ण हुआ' : 'Course Completed';
  String get courseCompletedSubtitle => isHindi
      ? 'आपने 90-दिवसीय यात्रा के सभी प्रकाशित पाठ पूरे कर लिए हैं।'
      : 'You have completed every published lesson in your 90-day journey.';
  String get viewCompletionBtn =>
      isHindi ? 'पूर्णता सारांश देखें' : 'View Completion Summary';
  String dayRangeLabel(int start, int end) =>
      isHindi ? 'दिन $start–$end' : 'Days $start–$end';
  String dayNumberLabel(int day) => isHindi ? 'दिन $day' : 'Day $day';
  String lessonsCompletedLabel(int done, int total) =>
      isHindi ? '$done / $total पाठ पूर्ण' : '$done / $total lessons done';
  String get culturalHistoryTitle =>
      isHindi ? 'सांस्कृतिक इतिहास' : 'Cultural History';
  String get modernAdaptationTitle =>
      isHindi ? 'आधुनिक कल्याण रूपांतरण' : 'Modern Adaptation';
  String get safetyInfoTitle =>
      isHindi ? 'सुरक्षा जानकारी' : 'Safety Information';
  String get referencesTitle => isHindi ? 'संदर्भ' : 'References';
  String evidenceGradeLabel(String grade) =>
      isHindi ? 'प्रमाण ग्रेड $grade' : 'Evidence Grade $grade';
  String get lessonLockedLabel => isHindi ? 'लॉक किया गया' : 'Locked';
  String get lessonUnlockedLabel => isHindi ? 'उपलब्ध' : 'Unlocked';
  String get lessonCompletedLabel => isHindi ? 'पूर्ण' : 'Completed';
  String get lessonLockedMessage => isHindi
      ? 'इस पाठ को अनलॉक करने के लिए पिछला पाठ पूरा करें।'
      : 'Complete the previous lesson to unlock this one.';
  String get markCompleteBtn =>
      isHindi ? 'पाठ पूर्ण चिह्नित करें' : 'Mark Lesson Complete';
  String get signInToTrackCourse => isHindi
      ? 'पाठ प्रगति सहेजने के लिए लॉग इन करें।'
      : 'Sign in to save your lesson progress.';
  String get courseSaveError => isHindi
      ? 'प्रगति सहेजी नहीं जा सकी। पुनः प्रयास करें।'
      : 'Could not save lesson progress. Please try again.';
  String get previousLessonBtn => isHindi ? 'पिछला पाठ' : 'Previous';
  String get nextLessonBtn => isHindi ? 'अगला पाठ' : 'Next';
  String get dailyLessonsHeading => isHindi ? 'दैनिक पाठ' : 'Daily Lessons';
  String get backToCourseBtn =>
      isHindi ? 'पाठ्यक्रम पर लौटें' : 'Back to Course';
  String get returnHomeBtn => isHindi ? 'होम पर जाएं' : 'Return Home';
  String get courseEmptyTitle =>
      isHindi ? 'अभी कोई पाठ्यक्रम उपलब्ध नहीं' : 'No Course Published Yet';
  String get courseEmptyMessage => isHindi
      ? 'प्रशासक द्वारा प्रकाशित होते ही पाठ यहाँ दिखाई देंगे।'
      : 'Published programme sections and lessons will appear here automatically.';
  String get courseLoadErrorTitle =>
      isHindi ? 'पाठ्यक्रम लोड नहीं हो सका' : 'Could Not Load Course';
  String get lessonNotFoundTitle =>
      isHindi ? 'पाठ नहीं मिला' : 'Lesson Not Found';
  String get traditionNotFoundTitle =>
      isHindi ? 'अनुभाग नहीं मिला' : 'Section Not Found';

  // Phase 7: Daily Lesson & Traditional Technique Module
  String get techniqueDetailTitle =>
      isHindi ? 'तकनीक विवरण' : 'Technique Details';
  String get originalNameLabel =>
      isHindi ? 'मूल नाम (सत्यापित होने पर)' : 'Original Name';
  String get culturalOriginLabel =>
      isHindi ? 'सांस्कृतिक उत्पत्ति' : 'Cultural Origin';
  String get historicalBackgroundLabel =>
      isHindi ? 'ऐतिहासिक पृष्ठभूमि' : 'Historical Background';
  String get traditionalPurposeLabel =>
      isHindi ? 'पारंपरिक उद्देश्य' : 'Traditional Purpose';
  String get modernInterpretationLabel =>
      isHindi ? 'आधुनिक दृष्टिकोण' : 'Modern Interpretation';
  String get scientificReferencesLabel =>
      isHindi ? 'वैज्ञानिक संदर्भ' : 'Scientific References';
  String get wellnessBenefitsLabel =>
      isHindi ? 'संभावित कल्याण लाभ' : 'Potential Wellness Benefits';
  String get recommendedDurationLabel =>
      isHindi ? 'अनुशंसित अवधि' : 'Recommended Duration';
  String get practiceStepsLabel => isHindi
      ? 'चरण-दर-चरण अभ्यास निर्देश'
      : 'Step-by-Step Practice Instructions';
  String get safetyPrecautionsLabel =>
      isHindi ? 'सुरक्षा सावधानियाँ' : 'Safety Precautions';
  String get contraindicationsLabel =>
      isHindi ? 'कब अभ्यास न करें' : 'Contraindications';
  String get beginnerModificationsLabel =>
      isHindi ? 'शुरुआती के लिए सरल विकल्प' : 'Beginner Modifications';
  String get relatedAudioLabel => isHindi ? 'संबंधित ऑडियो' : 'Related Audio';
  String get relatedVideoLabel => isHindi ? 'संबंधित वीडियो' : 'Related Video';
  String get englishTranslationLabel =>
      isHindi ? 'अंग्रेज़ी अनुवाद' : 'English Translation';
  String get hindiTranslationLabel =>
      isHindi ? 'हिन्दी अनुवाद' : 'Hindi Translation';
  String get viewFullTechniqueBtn =>
      isHindi ? 'तकनीक का पूरा विवरण देखें' : 'View Full Technique';
  String get favouriteLabel => isHindi ? 'पसंदीदा' : 'Favourite';
  String get bookmarkLabel => isHindi ? 'बुकमार्क' : 'Bookmark';
  String get reportInaccurateBtn =>
      isHindi ? 'अशुद्ध सामग्री की रिपोर्ट करें' : 'Report Inaccurate Content';
  String get reportDialogTitle =>
      isHindi ? 'सामग्री सुधार रिपोर्ट' : 'Report Inaccurate Content';
  String get reportDialogHint => isHindi
      ? 'कृपया बताएं कि कौन सी जानकारी समीक्षा चाहती है।'
      : 'Describe what needs review or correction.';
  String get submitReportBtn => isHindi ? 'रिपोर्ट भेजें' : 'Submit Report';
  String get reportSubmittedMessage => isHindi
      ? 'धन्यवाद! आपकी रिपोर्ट समीक्षा हेतु सहेज ली गई है।'
      : 'Thank you. Your report has been saved for editorial review.';
  String get signInToSaveAction => isHindi
      ? 'इस क्रिया के लिए कृपया लॉग इन करें।'
      : 'Please sign in to save favourites, bookmarks, or reports.';
  String get lessonPlayerTitle =>
      isHindi ? 'दैनिक पाठ अभ्यास टाइमर' : 'Daily Lesson Player';
  String get resumeLessonLabel =>
      isHindi ? 'पिछले स्थान से जारी रखें' : 'Resume Lesson';
  String get playLabel => isHindi ? 'शुरू करें' : 'Play';
  String get pauseLabel => isHindi ? 'रोकें' : 'Pause';
  String get saveProgressBtn => isHindi ? 'प्रगति सहेजें' : 'Save Progress';
  String get progressSavedMessage =>
      isHindi ? 'पाठ स्थिति सहेजी गई।' : 'Lesson resume position saved.';
  String get techniqueNotFoundTitle =>
      isHindi ? 'तकनीक नहीं मिली' : 'Technique Not Found';

  // Phase 8: Sleep Sound Library & Audio Player
  String get soundLibraryTitle =>
      isHindi ? 'नींद ध्वनि पुस्तकालय' : 'Sleep Sounds';
  String get allCategoriesLabel => isHindi ? 'सभी' : 'All';
  String get playlistsHeading => isHindi ? 'प्लेलिस्ट' : 'Playlists';
  String get newPlaylistBtn => isHindi ? 'नई प्लेलिस्ट' : 'New Playlist';
  String get playlistNameLabel => isHindi ? 'प्लेलिस्ट नाम' : 'Playlist name';
  String get recentlyPlayedHeading =>
      isHindi ? 'हाल ही में चलाए गए' : 'Recently Played';
  String get favouritesHeading => isHindi ? 'पसंदीदा ध्वनियाँ' : 'Favourites';
  String get sleepTimerLabel => isHindi ? 'स्लीप टाइमर' : 'Sleep Timer';
  String get timerOffLabel => isHindi ? 'बंद' : 'Off';
  String get fadeOutActiveLabel =>
      isHindi ? 'फ़ेड-आउट सक्रिय है…' : 'Fading out gently…';
  String get repeatLabel => isHindi ? 'दोहराएँ' : 'Repeat';
  String get licenseLabel => isHindi ? 'लाइसेंस' : 'License';
  String get assetPendingLabel => isHindi
      ? 'ऑडियो फ़ाइल प्रतीक्षारत (केवल मेटाडेटा)'
      : 'Audio asset pending licensed upload';
  String get fullLengthBadge => isHindi ? '60+ मिनट' : '60+ min';
  String get offlineAvailableLabel =>
      isHindi ? 'ऑफ़लाइन उपलब्ध' : 'Offline available';
  String get offlineSubscriberOnly => isHindi
      ? 'ऑफ़लाइन डाउनलोड केवल सक्रिय सदस्यों के लिए उपलब्ध है।'
      : 'Offline downloads require an active subscription.';
  String get soundsEmptyTitle =>
      isHindi ? 'इस श्रेणी में कोई ध्वनि नहीं' : 'No Sounds in This Category';
  String get soundsEmptyMessage => isHindi
      ? 'लाइसेंस प्राप्त ऑडियो प्रकाशित होते ही यहाँ दिखाई देगा।'
      : 'Licensed sleep soundscapes will appear here once published.';
  String get createLabel => isHindi ? 'बनाएँ' : 'Create';

  // Phase 9: Guided Relaxation & Hypnosis-Style Video System
  String get guidedVideosTitle =>
      isHindi ? 'निर्देशित वीडियो विश्राम' : 'Guided Videos';
  String get videoWellnessDisclaimer => isHindi
      ? 'महत्वपूर्ण सूचना: निर्देशित विश्राम और हिप्नोसिस-शैली सत्र केवल वेलनेस सामग्री हैं, चिकित्सकीय उपचार नहीं।'
      : 'Wellness notice: Guided relaxation and hypnosis-style sessions are wellness content, not medical treatment.';
  String get videoTargetDurationLabel =>
      isHindi ? 'लक्ष्य अवधि: 5–6 मिनट' : 'Target duration: 5–6 min';
  String get allStylesLabel => isHindi ? 'सभी शैलियाँ' : 'All Styles';
  String get nonHypnosisFilterLabel =>
      isHindi ? 'नॉन-हिप्नोसिस' : 'Non-Hypnosis';
  String get hypnosisStyleFilterLabel =>
      isHindi ? 'हिप्नोसिस-शैली' : 'Hypnosis-Style';
  String get videosEmptyTitle => isHindi
      ? 'इस फ़िल्टर में कोई वीडियो नहीं'
      : 'No Videos Match This Filter';
  String get videosEmptyMessage => isHindi
      ? 'लाइसेंस प्राप्त वीडियो प्रकाशित होते ही यहाँ दिखाई देंगे।'
      : 'Published guided videos will appear here once uploaded.';
  String get videoPendingUploadLabel => isHindi
      ? 'वीडियो फ़ाइल अपलोड प्रतीक्षारत (केवल मेटाडेटा)'
      : 'Video file pending licensed upload (metadata only)';
  String get videoPremiumLockedTitle =>
      isHindi ? 'प्रीमियम वीडियो' : 'Premium Video';
  String get videoPremiumLockedMessage => isHindi
      ? 'इस निर्देशित सत्र को देखने के लिए सक्रिय सदस्यता आवश्यक है।'
      : 'An active subscription is required to stream this guided video.';
  String get unlockPremiumBtn =>
      isHindi ? 'प्रीमियम अनलॉक करें' : 'Unlock Premium';
  String get captionsLabel => isHindi ? 'कैप्शन (CC)' : 'Captions (CC)';
  String get transcriptHeading => isHindi ? 'ट्रांसक्रिप्ट' : 'Transcript';
  String get fullScreenLabel => isHindi ? 'फ़ुल स्क्रीन' : 'Full Screen';
  String get exitFullScreenLabel =>
      isHindi ? 'फ़ुल स्क्रीन से बाहर निकलें' : 'Exit Full Screen';
  String get resumeFromLabel => isHindi ? 'जारी रखें' : 'Resume from';
  String get markVideoCompleteBtn =>
      isHindi ? 'सत्र पूर्ण चिह्नित करें' : 'Mark Session Completed';
  String get videoCompletedLabel => isHindi ? 'पूर्ण' : 'Completed';
  String get videoSyncedWithCourse => isHindi
      ? 'कोर्स प्रगति सिंक्रनाइज़ हो गई।'
      : 'Course progress synchronized.';
  String get videoLanguageEnglish => 'English';
  String get videoLanguageHindi => 'हिन्दी';
  String get signInToSaveVideoProgress => isHindi
      ? 'वीडियो प्रगति सहेजने और कोर्स सिंक करने के लिए साइन इन करें।'
      : 'Sign in to save playback progress and sync course completion.';
  String get videoLoadErrorMessage => isHindi
      ? 'वीडियो लोड नहीं हो सका। कृपया पुनः प्रयास करें।'
      : 'Could not load video library. Please try again.';
  String get videoDayLabel => isHindi ? 'दिन' : 'Day';
  String get videoAllDaysLabel => isHindi ? 'सभी दिन' : 'All Days';
  String get videoPlayerTitle => isHindi ? 'वीडियो सत्र' : 'Guided Session';
  String get videoCompletedBadge => isHindi ? 'पूर्ण' : 'Done';
  String get videoBackToLibrary =>
      isHindi ? 'वीडियो पुस्तकालय पर लौटें' : 'Back to Guided Videos';

  // Phase 10: 90-Day Nutrition & Meal Planning System
  String get nutritionTitle =>
      isHindi ? '90-दिवसीय पोषण योजना' : '90-Day Nutrition';
  String get nutritionDisclaimer => isHindi
      ? 'सामान्य वेलनेस मार्गदर्शन: सभी भोजन सुझाव योग्य आहार विशेषज्ञ की समीक्षा के बाद ही प्रकाशित होते हैं। कोई प्रतिबंधात्मक आहार, दवा या सप्लीमेंट नहीं।'
      : 'General wellness guidance: All meal guidance requires qualified dietitian review before publication. No restrictive diets, medicines, or supplements.';
  String get mealCalendarHeading =>
      isHindi ? '90-दिवसीय भोजन कैलेंडर' : '90-Day Meal Calendar';
  String get openFullCalendarBtn =>
      isHindi ? 'सभी 90 दिन देखें' : 'View All 90 Days';
  String get dietPreferencesBtn =>
      isHindi ? 'आहार प्राथमिकताएँ' : 'Diet Preferences';
  String get dietPreferencesTitle =>
      isHindi ? 'आहार और भोजन प्राथमिकताएँ' : 'Diet & Meal Preferences';
  String get cuisineHeading => isHindi ? 'व्यंजन शैली' : 'Cuisine Style';
  String get allergiesHeading => isHindi ? 'एलर्जी' : 'Allergies';
  String get intolerancesHeading =>
      isHindi ? 'खाद्य असहिष्णुता' : 'Food Intolerances';
  String get avoidFoodsHeading =>
      isHindi ? 'बचने योग्य भोजन' : 'Foods to Avoid';
  String get budgetHeading => isHindi ? 'बजट प्राथमिकता' : 'Budget Preference';
  String get maxCookingTimeHeading =>
      isHindi ? 'अधिकतम पकाने का समय' : 'Max Cooking Time';
  String get mealRemindersHeading =>
      isHindi ? 'भोजन रिमाइंडर' : 'Meal Reminders';
  String get mealRemindersNote => isHindi
      ? 'भोजन रिमाइंडर समय आपके खाते में सहेजे जाते हैं।'
      : 'Meal reminder times are saved to your account preferences.';
  String get ingredientsHeading => isHindi ? 'सामग्री' : 'Ingredients';
  String get preparationStepsHeading =>
      isHindi ? 'बनाने की विधि' : 'Preparation Instructions';
  String get allergenWarningsHeading =>
      isHindi ? 'एलर्जी चेतावनी' : 'Allergen Warnings';
  String get substitutionsHeading =>
      isHindi ? 'वैकल्पिक भोजन' : 'Meal Substitutions';
  String get dietitianReviewPending =>
      isHindi ? 'आहार विशेषज्ञ समीक्षा लंबित' : 'Pending dietitian review';
  String get dietitianReviewedBadge =>
      isHindi ? 'आहार विशेषज्ञ द्वारा समीक्षित' : 'Dietitian reviewed';
  String get noMatchingMeals => isHindi
      ? 'आपकी वर्तमान प्राथमिकताओं के अनुसार इस समय के लिए कोई भोजन नहीं मिला।'
      : 'No meals match your current filters for this slot.';
  String get showAllMealsBtn =>
      isHindi ? 'सभी विकल्प दिखाएँ' : 'Show All Options';
  String get signInToSaveNutrition => isHindi
      ? 'प्राथमिकताएँ और भोजन प्रगति सहेजने के लिए साइन इन करें।'
      : 'Sign in to save diet preferences and meal completion.';
  String get savePreferencesBtn =>
      isHindi ? 'प्राथमिकताएँ सहेजें' : 'Save Preferences';
  String get nutritionPrefsSaved =>
      isHindi ? 'आहार प्राथमिकताएँ सहेजी गईं।' : 'Diet preferences saved.';
  String get commaSeparatedHint => isHindi
      ? 'कॉमा से अलग लिखें (जैसे: peanuts, dairy)'
      : 'Comma-separated (e.g. peanuts, dairy)';
  String get conflictWarningPrefix => isHindi
      ? 'आपकी प्राथमिकता से टकराव:'
      : 'Matches your sensitivity/avoid list:';
  String get minutesUnit => isHindi ? 'मिनट' : 'min';

  // Phase 11: Sleep Diary & Progress Tracking
  String get sleepDiaryTitle => isHindi ? 'स्लीप डायरी' : 'Sleep Diary';
  String get progressDashboardTitle =>
      isHindi ? 'प्रगति डैशबोर्ड' : 'Progress Dashboard';
  String get sleepEstimateDisclaimer => isHindi
      ? 'सभी नींद अनुमान स्व-रिपोर्ट या गणना किए गए हैं। NIDRAQUELL नींद संबंधी विकारों का निदान नहीं करता।'
      : 'All sleep estimates are self-reported or calculated estimates. NIDRAQUELL does not diagnose sleep disorders.';
  String get bedtimeLabel => isHindi ? 'सोने का समय' : 'Bedtime';
  String get wakeTimeLabel => isHindi ? 'जागने का समय' : 'Wake-Up Time';
  String get estimatedDurationLabel =>
      isHindi ? 'अनुमानित नींद अवधि' : 'Estimated Sleep Duration';
  String get calculatedTag =>
      isHindi ? 'गणना किया गया अनुमान' : 'Calculated estimate';
  String get selfReportedTag =>
      isHindi ? 'स्व-रिपोर्ट किया गया' : 'Self-reported';
  String get sleepQualityLabel =>
      isHindi ? 'नींद गुणवत्ता (1–5)' : 'Sleep Quality (1–5)';
  String get morningEnergyLabel =>
      isHindi ? 'सुबह की ऊर्जा (1–5)' : 'Morning Energy (1–5)';
  String get nightAwakeningsLabel =>
      isHindi ? 'रात में जागने की संख्या' : 'Night Awakenings';
  String get relaxationDoneLabel => isHindi
      ? 'दैनिक विश्राम अभ्यास पूर्ण'
      : 'Daily relaxation practice completed';
  String get routineDoneLabel =>
      isHindi ? 'दैनिक दिनचर्या पूर्ण' : 'Daily routine completed';
  String get courseDoneLabel =>
      isHindi ? 'दैनिक कोर्स पाठ पूर्ण' : 'Daily course lesson completed';
  String get notesOptionalLabel =>
      isHindi ? 'टिप्पणी (वैकल्पिक)' : 'Notes (optional)';
  String get saveDiaryEntryBtn => isHindi ? 'डायरी सहेजें' : 'Save Diary Entry';
  String get deleteEntryBtn => isHindi ? 'प्रविष्टि हटाएँ' : 'Delete Entry';
  String get diarySavedMessage =>
      isHindi ? 'स्लीप डायरी सहेजी गई।' : 'Sleep diary entry saved.';
  String get diaryDeletedMessage =>
      isHindi ? 'प्रविष्टि हटाई गई।' : 'Diary entry deleted.';
  String get signInForDiaryMessage => isHindi
      ? 'अपनी निजी स्लीप डायरी और प्रगति देखने व सहेजने के लिए साइन इन करें।'
      : 'Sign in to privately save and view your sleep diary and progress.';
  String get diaryCalendarHeading =>
      isHindi ? 'कैलेंडर दृश्य' : 'Calendar View';
  String get viewReportsChartsBtn =>
      isHindi ? 'रिपोर्ट और चार्ट देखें' : 'View Reports & Charts';
  String get weeklyReportTab => isHindi ? 'साप्ताहिक' : 'Weekly';
  String get monthlyReportTab => isHindi ? 'मासिक' : 'Monthly';
  String get programmeReportTab => isHindi ? '90-दिन रिपोर्ट' : '90-Day Report';
  String get loggedDaysLabel => isHindi ? 'दर्ज दिन' : 'Logged Days';
  String get missingDaysLabel => isHindi ? 'छूटे दिन' : 'Missing Days';
  String get avgDurationLabel => isHindi ? 'औसत अवधि' : 'Avg Duration';
  String get avgSleepQualityLabel => isHindi ? 'औसत गुणवत्ता' : 'Avg Quality';
  String get avgEnergyLabel => isHindi ? 'औसत ऊर्जा' : 'Avg Energy';
  String get routineConsistencyLabel =>
      isHindi ? 'दिनचर्या नियमितता' : 'Routine Consistency';
  String get courseCompletion90Label =>
      isHindi ? '90-दिवसीय कोर्स पूर्णता' : '90-Day Course Completion';
  String get personalFavouritesLabel =>
      isHindi ? 'व्यक्तिगत पसंदीदा' : 'Personal Favourites';
  String get endOfProgrammeHeading =>
      isHindi ? 'कार्यक्रम के अंत की रिपोर्ट' : 'End-of-Programme Summary';
  String get durationTrendHeading =>
      isHindi ? 'नींद अवधि रुझान (घंटे)' : 'Estimated Duration Trend (hrs)';
  String get qualityTrendHeading =>
      isHindi ? 'गुणवत्ता और ऊर्जा (1–5)' : 'Quality & Morning Energy (1–5)';
  String get noChartDataMessage => isHindi
      ? 'चार्ट देखने के लिए कम से कम 1 प्रविष्टि सहेजें।'
      : 'Log at least 1 self-reported entry to view trend charts.';

  // Phase 12: Secure Gemini AI Sleep Coach
  String get aiCoachTitle => isHindi ? 'AI स्लीप कोच' : 'AI Sleep Coach';
  String get aiSafetyNotice => isHindi
      ? 'सुरक्षा सूचना: यह AI कोच केवल नींद शिक्षा, विश्राम, NIDRAQUELL कोर्स और स्वीकृत पोषण पर मदद करता है। यह निदान या चिकित्सा सलाह नहीं देता।'
      : 'Safety notice: This AI coach only answers sleep education, relaxation, NIDRAQUELL course, and approved nutrition questions. It does not diagnose or give medical advice.';
  String get aiInputHint => isHindi
      ? 'नींद, विश्राम या अपने कोर्स के बारे में पूछें…'
      : 'Ask about sleep, relaxation, or your course…';
  String get aiTypingLabel => isHindi
      ? 'NIDRAQUELL कोच उत्तर तैयार कर रहा है…'
      : 'NIDRAQUELL Coach is typing…';
  String get aiSuggestedHeading =>
      isHindi ? 'सुझाए गए प्रश्न' : 'Suggested Sleep Questions';
  String get aiNewChatBtn => isHindi ? 'नई चैट' : 'New Chat';
  String get aiSignInPrompt => isHindi
      ? 'सुरक्षित AI स्लीप कोच से चैट करने के लिए कृपया साइन इन करें।'
      : 'Please sign in to chat with the secure AI Sleep Coach.';
  String get aiServerKeyMissingBanner => isHindi
      ? 'सर्वर पर Gemini API कुंजी अभी सेट नहीं है। सुरक्षित स्थानीय मार्गदर्शन सक्रिय है।'
      : 'Server Gemini API key is not configured yet. Safe fallback guidance is active.';
  String get aiSendError => isHindi
      ? 'संदेश भेजा नहीं जा सका। कृपया पुनः प्रयास करें।'
      : 'Could not send message. Please try again.';
  String get aiRefusalBadge => isHindi
      ? 'सुरक्षा नीति के अनुसार उत्तर सीमित'
      : 'Safety & Topic Guardrail';

  // Phase 13: Subscription & Payment System
  String get subscriptionsTitle =>
      isHindi ? 'सदस्यता योजनाएँ' : 'Subscriptions';
  String get experimentalPricingNotice => isHindi
      ? 'प्रायोगिक मूल्य प्रस्ताव: ₹499 / ₹999 (90 दिन) अंतिम स्वीकृत मूल्य नहीं हैं। सभी उत्पाद ID सर्वर से कॉन्फ़िगर किए जा सकते हैं।'
      : 'Experimental pricing proposal: ₹499 / ₹999 per 90 days are proposals, not final approved prices. Product IDs & pricing are server-configurable.';
  String get currentPlanLabel => isHindi ? 'वर्तमान योजना' : 'Current Plan';
  String get restorePurchasesBtn =>
      isHindi ? 'सदस्यता स्थिति सिंक करें' : 'Sync Subscription Status';
  String get selectPlanBtn => isHindi ? 'योजना चुनें' : 'Select Plan';
  String get activePlanBadge => isHindi ? 'सक्रिय' : 'Active';
  String get gracePeriodNotice => isHindi
      ? 'ग्रेस पीरियड सक्रिय — भुगतान पुनः प्रयास लंबित है।'
      : 'Grace period active — billing retry in progress.';
  String get cancelAtPeriodEndNotice => isHindi
      ? 'अवधि समाप्त होने पर नवीनीकरण रद्द हो जाएगा।'
      : 'Will not renew at the end of the current period.';
  String get billingComplianceNotice => isHindi
      ? 'भुगतान Razorpay के माध्यम से सुरक्षित रूप से सर्वर पर HMAC-SHA256 हस्ताक्षर से सत्यापित किए जाते हैं।'
      : 'Payments are processed via Razorpay and verified server-side with HMAC-SHA256 signatures. Client-only success flags are never trusted.';
  String get signInForBilling => isHindi
      ? 'योजना प्रबंधन और सदस्यता सिंक के लिए कृपया साइन इन करें।'
      : 'Please sign in to subscribe or sync your Razorpay membership.';
  String get pricingComparisonTitle =>
      isHindi ? 'मूल्य प्रस्ताव तुलना' : 'Pricing Proposal Comparison';
  String get pricingComparisonBody => isHindi
      ? '₹499/90 दिन (~₹166/माह) पहले के ₹199/माह प्रस्ताव की तुलना में लगभग 16% बचत देता है। पहले का वार्षिक प्रस्ताव ₹1,499/वर्ष (~₹125/माह) था।'
      : 'Standard ₹499 / 90 days (~₹166/mo) saves ~16% vs the earlier ₹199/mo proposal (₹597/90d). Earlier annual proposal was ₹1,499/yr (~₹125/mo).';
  String get per90Days => isHindi ? '/ 90 दिन' : '/ 90 days';

  // Phase 14: Admin Content Management & Notification System
  String get notificationsTitle =>
      isHindi ? 'सूचनाएँ और रिमाइंडर' : 'Notifications & Reminders';
  String get notificationsInboxTab => isHindi ? 'इनबॉक्स' : 'Inbox';
  String get notificationsScheduleTab => isHindi ? 'शेड्यूल' : 'Schedule';
  String get adminDashboardTitle =>
      isHindi ? 'एडमिन डैशबोर्ड' : 'Admin Dashboard';
  String get adminLoginRequiredTitle =>
      isHindi ? 'एडमिन लॉगिन आवश्यक' : 'Admin Login Required';
  String get adminLoginRequiredBody => isHindi
      ? 'एडमिन सामग्री और सुरक्षा समीक्षा डैशबोर्ड खोलने के लिए अपने स्टाफ खाते से साइन इन करें।'
      : 'Sign in with an authorized staff account to manage content, reviews, and platform analytics.';
  String get adminAccessDeniedTitle =>
      isHindi ? 'पहुँच अस्वीकृत' : 'Access Denied';
  String get adminAccessDeniedBody => isHindi
      ? 'इस खाते में कोई सर्वर-स्वीकृत स्टाफ भूमिका नहीं है। भूमिकाएँ केवल बैकएंड पर निर्धारित की जाती हैं।'
      : 'This account does not have a server-assigned staff role. Admin permissions are enforced exclusively on the backend.';
}
