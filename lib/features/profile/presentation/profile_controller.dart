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

  Future<void> uploadAvatar({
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
    } catch (e) {
      state = state.copyWith(isUploadingAvatar: false, error: e.toString());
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
