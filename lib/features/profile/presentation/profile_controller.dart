import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../auth/presentation/auth_controller.dart';
import '../data/profile_repository.dart';

class ProfileState {
  const ProfileState({
    this.isLoading = false,
    this.isSaving = false,
    this.isUploadingAvatar = false,
    this.isDeleting = false,
    this.profile,
    this.error,
    this.message,
  });

  final bool isLoading;
  final bool isSaving;
  final bool isUploadingAvatar;
  final bool isDeleting;
  final UserProfileRecord? profile;
  final String? error;
  final String? message;

  bool get isComplete => profile?.isComplete ?? false;

  ProfileState copyWith({
    bool? isLoading,
    bool? isSaving,
    bool? isUploadingAvatar,
    bool? isDeleting,
    UserProfileRecord? profile,
    bool clearProfile = false,
    String? error,
    bool clearError = false,
    String? message,
    bool clearMessage = false,
  }) {
    return ProfileState(
      isLoading: isLoading ?? this.isLoading,
      isSaving: isSaving ?? this.isSaving,
      isUploadingAvatar: isUploadingAvatar ?? this.isUploadingAvatar,
      isDeleting: isDeleting ?? this.isDeleting,
      profile: clearProfile ? null : (profile ?? this.profile),
      error: clearError ? null : (error ?? this.error),
      message: clearMessage ? null : (message ?? this.message),
    );
  }
}

final profileControllerProvider =
    NotifierProvider<ProfileController, ProfileState>(ProfileController.new);

class ProfileController extends Notifier<ProfileState> {
  @override
  ProfileState build() {
    ref.listen<AuthSessionState>(authControllerProvider, (prev, next) {
      if (!next.isAuthenticated) {
        state = const ProfileState();
      } else if (prev?.user?.id != next.user?.id) {
        Future.microtask(load);
      }
    });
    return const ProfileState();
  }

  ProfileRepository get _repo => ref.read(profileRepositoryProvider);

  Future<void> load() async {
    final auth = ref.read(authControllerProvider);
    if (!auth.isAuthenticated) {
      state = const ProfileState();
      return;
    }
    state = state.copyWith(
      isLoading: true,
      clearError: true,
      clearMessage: true,
    );
    try {
      final fetched = await _repo.fetchMyProfile();
      state = state.copyWith(isLoading: false, profile: fetched);
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
    }
  }

  Future<bool> saveProfile({
    required String fullName,
    required DateTime dateOfBirth,
    required String address,
    required String mobileNumber,
  }) async {
    state = state.copyWith(
      isSaving: true,
      clearError: true,
      clearMessage: true,
    );
    try {
      final saved = await _repo.saveMyFullProfile(
        fullName: fullName,
        dateOfBirth: dateOfBirth,
        address: address,
        mobileNumber: mobileNumber,
        avatarUrl: state.profile?.avatarUrl,
      );
      state = state.copyWith(
        isSaving: false,
        profile: saved,
        message: 'Profile saved.',
      );
      return true;
    } catch (e) {
      state = state.copyWith(isSaving: false, error: e.toString());
      return false;
    }
  }

  Future<bool> uploadAvatar({
    required Uint8List bytes,
    required String fileExtension,
  }) async {
    state = state.copyWith(
      isUploadingAvatar: true,
      clearError: true,
      clearMessage: true,
    );
    try {
      final url = await _repo.uploadAvatar(
        bytes: bytes,
        fileExtension: fileExtension,
      );
      final current = state.profile;
      state = state.copyWith(
        isUploadingAvatar: false,
        profile: current?.copyWith(avatarUrl: url),
        message: 'Profile picture updated.',
      );
      return true;
    } catch (e) {
      state = state.copyWith(isUploadingAvatar: false, error: e.toString());
      return false;
    }
  }

  Future<bool> acceptTerms() async {
    try {
      await _repo.updateMyProfileFields({
        'terms_accepted': true,
        'terms_accepted_at': DateTime.now().toUtc().toIso8601String(),
      });
      state = state.copyWith(
        profile: state.profile?.copyWith(termsAccepted: true),
        clearError: true,
      );
      return true;
    } catch (e) {
      state = state.copyWith(error: e.toString());
      return false;
    }
  }

  Future<bool> acceptPrivacy() async {
    try {
      await _repo.updateMyProfileFields({
        'privacy_accepted': true,
        'privacy_accepted_at': DateTime.now().toUtc().toIso8601String(),
      });
      state = state.copyWith(
        profile: state.profile?.copyWith(privacyAccepted: true),
        clearError: true,
      );
      return true;
    } catch (e) {
      state = state.copyWith(error: e.toString());
      return false;
    }
  }

  Future<bool> saveOnboardingPreferences({
    required String languageCode,
    required List<String> sleepGoals,
    required int bedtimeMinutes,
    required int wakeTimeMinutes,
    String? dietaryPreference,
    required List<String> relaxationPreferences,
    String? ageGroup,
    bool markCompleted = false,
  }) async {
    try {
      final answers = <String, dynamic>{
        'language_code': languageCode,
        'sleep_goals': sleepGoals,
        'bedtime_minutes': bedtimeMinutes,
        'wake_time_minutes': wakeTimeMinutes,
        'dietary_preference': dietaryPreference,
        'relaxation_preferences': relaxationPreferences,
        'age_group': ageGroup,
      };
      await _repo.updateMyProfileFields({
        'language_code': languageCode,
        'locale': languageCode,
        'sleep_goals': sleepGoals,
        'bedtime_minutes': bedtimeMinutes,
        'wake_time_minutes': wakeTimeMinutes,
        'dietary_preference': dietaryPreference,
        'relaxation_preferences': relaxationPreferences,
        'age_group': ageGroup,
        'onboarding_answers': answers,
        if (markCompleted) 'onboarding_completed': true,
      });
      state = state.copyWith(
        profile: state.profile?.copyWith(
          languageCode: languageCode,
          sleepGoals: sleepGoals,
          bedtimeMinutes: bedtimeMinutes,
          wakeTimeMinutes: wakeTimeMinutes,
          dietaryPreference: dietaryPreference,
          relaxationPreferences: relaxationPreferences,
          ageGroup: ageGroup,
          onboardingCompleted: markCompleted
              ? true
              : state.profile?.onboardingCompleted,
        ),
        clearError: true,
        message: 'Preferences updated.',
      );
      return true;
    } catch (e) {
      state = state.copyWith(error: e.toString());
      return false;
    }
  }

  Future<bool> completeSubscriptionStep({
    String tier = 'free',
    String status = 'active',
  }) async {
    try {
      await _repo.updateMyProfileFields({
        'subscription_tier': tier,
        'subscription_status': status,
        'subscription_step_completed': true,
      });
      state = state.copyWith(
        profile: state.profile?.copyWith(
          subscriptionTier: tier,
          subscriptionStatus: status,
          subscriptionStepCompleted: true,
        ),
        clearError: true,
      );
      return true;
    } catch (e) {
      state = state.copyWith(error: e.toString());
      return false;
    }
  }

  Future<bool> completeIntroVideo() async {
    try {
      await _repo.updateMyProfileFields({'intro_video_completed': true});
      state = state.copyWith(
        profile: state.profile?.copyWith(introVideoCompleted: true),
        clearError: true,
      );
      return true;
    } catch (e) {
      state = state.copyWith(error: e.toString());
      return false;
    }
  }

  Future<bool> deleteAccount() async {
    state = state.copyWith(
      isDeleting: true,
      clearError: true,
      clearMessage: true,
    );
    try {
      await _repo.deleteMyAccount();
      state = const ProfileState();
      await ref.read(authControllerProvider.notifier).signOut();
      return true;
    } catch (e) {
      state = state.copyWith(isDeleting: false, error: e.toString());
      return false;
    }
  }

  void clear() {
    state = const ProfileState();
  }
}
