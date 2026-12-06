import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/family_models.dart';
import '../data/family_repository.dart';

class FamilyState {
  final List<FamilyLink> members;
  final List<FamilyLink> sharedProfiles;
  final FamilySharedProfile? selectedProfile;
  final FamilyLink? lastCreatedInvite;
  final bool isLoading;
  final bool isSubmitting;
  final String? errorMessage;
  final String? statusMessage;

  const FamilyState({
    this.members = const [],
    this.sharedProfiles = const [],
    this.selectedProfile,
    this.lastCreatedInvite,
    this.isLoading = false,
    this.isSubmitting = false,
    this.errorMessage,
    this.statusMessage,
  });

  FamilyState copyWith({
    List<FamilyLink>? members,
    List<FamilyLink>? sharedProfiles,
    FamilySharedProfile? selectedProfile,
    bool clearSelectedProfile = false,
    FamilyLink? lastCreatedInvite,
    bool clearLastCreatedInvite = false,
    bool? isLoading,
    bool? isSubmitting,
    String? errorMessage,
    bool clearError = false,
    String? statusMessage,
    bool clearStatus = false,
  }) {
    return FamilyState(
      members: members ?? this.members,
      sharedProfiles: sharedProfiles ?? this.sharedProfiles,
      selectedProfile: clearSelectedProfile
          ? null
          : (selectedProfile ?? this.selectedProfile),
      lastCreatedInvite: clearLastCreatedInvite
          ? null
          : (lastCreatedInvite ?? this.lastCreatedInvite),
      isLoading: isLoading ?? this.isLoading,
      isSubmitting: isSubmitting ?? this.isSubmitting,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      statusMessage: clearStatus ? null : (statusMessage ?? this.statusMessage),
    );
  }
}

final familyNotifierProvider =
    StateNotifierProvider<FamilyNotifier, FamilyState>((ref) {
  return FamilyNotifier(ref.watch(familyRepositoryProvider));
});

class FamilyNotifier extends StateNotifier<FamilyState> {
  final FamilyRepository _repository;

  FamilyNotifier(this._repository) : super(const FamilyState());

  Future<void> loadAll() async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final results = await Future.wait([
        _repository.fetchMembers(),
        _repository.fetchSharedProfiles(),
      ]);
      state = state.copyWith(
        members: results[0],
        sharedProfiles: results[1],
        isLoading: false,
      );
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: e.toString().replaceAll('Exception: ', ''),
      );
    }
  }

  Future<FamilyLink?> inviteMember({
    required String contact,
    String? name,
    String role = 'viewer',
  }) async {
    state = state.copyWith(
      isSubmitting: true,
      clearError: true,
      clearStatus: true,
    );
    try {
      final link = await _repository.inviteMember(
        contact: contact,
        name: name,
        role: role,
      );
      state = state.copyWith(
        members: [link, ...state.members],
        lastCreatedInvite: link,
        isSubmitting: false,
        statusMessage: 'Invitation created for ${link.invitedContact}',
      );
      return link;
    } catch (e) {
      state = state.copyWith(
        isSubmitting: false,
        errorMessage: e.toString().replaceAll('Exception: ', ''),
      );
      return null;
    }
  }

  Future<bool> acceptInvite(String inviteId) async {
    state = state.copyWith(isSubmitting: true, clearError: true);
    try {
      final accepted = await _repository.acceptInvite(inviteId);
      final updatedProfiles = state.sharedProfiles.any((p) => p.id == accepted.id)
          ? state.sharedProfiles
              .map((p) => p.id == accepted.id ? accepted : p)
              .toList()
          : [accepted, ...state.sharedProfiles];
      state = state.copyWith(
        sharedProfiles: updatedProfiles,
        isSubmitting: false,
        statusMessage: 'Accepted shared access',
      );
      return true;
    } catch (e) {
      state = state.copyWith(
        isSubmitting: false,
        errorMessage: e.toString().replaceAll('Exception: ', ''),
      );
      return false;
    }
  }

  Future<bool> declineInvite(String inviteId) async {
    state = state.copyWith(isSubmitting: true, clearError: true);
    try {
      await _repository.declineInvite(inviteId);
      state = state.copyWith(
        sharedProfiles:
            state.sharedProfiles.where((p) => p.id != inviteId).toList(),
        isSubmitting: false,
        statusMessage: 'Declined invitation',
      );
      return true;
    } catch (e) {
      state = state.copyWith(
        isSubmitting: false,
        errorMessage: e.toString().replaceAll('Exception: ', ''),
      );
      return false;
    }
  }

  Future<bool> revokeLink(String linkId) async {
    state = state.copyWith(clearError: true, clearStatus: true);
    try {
      await _repository.revokeLink(linkId);
      state = state.copyWith(
        members: state.members.where((m) => m.id != linkId).toList(),
        sharedProfiles:
            state.sharedProfiles.where((p) => p.id != linkId).toList(),
        statusMessage: 'Family access revoked',
      );
      return true;
    } catch (e) {
      state = state.copyWith(
        errorMessage: e.toString().replaceAll('Exception: ', ''),
      );
      return false;
    }
  }

  Future<void> loadMemberProfile(String userId) async {
    state = state.copyWith(
      isLoading: true,
      clearError: true,
      clearSelectedProfile: true,
    );
    try {
      final profile = await _repository.fetchMemberProfile(userId);
      state = state.copyWith(selectedProfile: profile, isLoading: false);
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: e.toString().replaceAll('Exception: ', ''),
      );
    }
  }
}
