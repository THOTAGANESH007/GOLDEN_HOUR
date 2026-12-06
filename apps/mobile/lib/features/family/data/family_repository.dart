import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client.dart';
import 'family_models.dart';

final familyRepositoryProvider = Provider<FamilyRepository>((ref) {
  return FamilyRepository(ref.watch(apiClientProvider));
});

class FamilyRepository {
  final ApiClient _apiClient;

  FamilyRepository(this._apiClient);

  Future<FamilyLink> inviteMember({
    required String contact,
    String? name,
    String role = 'viewer',
  }) async {
    try {
      final response = await _apiClient.dio.post(
        '/family/invite',
        data: {
          'contact': contact.trim(),
          if (name != null && name.trim().isNotEmpty) 'name': name.trim(),
          'role': role,
        },
      );
      return FamilyLink.fromJson(response.data as Map<String, dynamic>);
    } catch (e) {
      throw Exception(ApiClient.getErrorMessage(e));
    }
  }

  Future<FamilyLink> acceptInvite(String inviteId) async {
    try {
      final response = await _apiClient.dio.post('/family/accept/$inviteId');
      return FamilyLink.fromJson(response.data as Map<String, dynamic>);
    } catch (e) {
      throw Exception(ApiClient.getErrorMessage(e));
    }
  }

  Future<FamilyLink> declineInvite(String inviteId) async {
    try {
      final response = await _apiClient.dio.post('/family/decline/$inviteId');
      return FamilyLink.fromJson(response.data as Map<String, dynamic>);
    } catch (e) {
      throw Exception(ApiClient.getErrorMessage(e));
    }
  }

  Future<List<FamilyLink>> fetchMembers() async {
    try {
      final response = await _apiClient.dio.get('/family/members');
      final list = response.data as List<dynamic>? ?? const [];
      return list
          .whereType<Map<String, dynamic>>()
          .map(FamilyLink.fromJson)
          .toList();
    } catch (e) {
      throw Exception(ApiClient.getErrorMessage(e));
    }
  }

  Future<List<FamilyLink>> fetchSharedProfiles() async {
    try {
      final response = await _apiClient.dio.get('/family/profiles');
      final list = response.data as List<dynamic>? ?? const [];
      return list
          .whereType<Map<String, dynamic>>()
          .map(FamilyLink.fromJson)
          .toList();
    } catch (e) {
      throw Exception(ApiClient.getErrorMessage(e));
    }
  }

  Future<FamilySharedProfile> fetchMemberProfile(String userId) async {
    try {
      final response =
          await _apiClient.dio.get('/family/member/$userId/profile');
      return FamilySharedProfile.fromJson(
        response.data as Map<String, dynamic>,
      );
    } catch (e) {
      throw Exception(ApiClient.getErrorMessage(e));
    }
  }

  Future<void> revokeLink(String linkId) async {
    try {
      await _apiClient.dio.delete('/family/link/$linkId');
    } catch (e) {
      throw Exception(ApiClient.getErrorMessage(e));
    }
  }
}
