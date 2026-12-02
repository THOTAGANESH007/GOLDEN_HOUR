import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client.dart';
import 'guidance_models.dart';

final guidanceRepositoryProvider = Provider<GuidanceRepository>((ref) {
  final apiClient = ref.watch(apiClientProvider);
  return GuidanceRepository(dio: apiClient.dio);
});

class GuidanceRepository {
  final Dio _dio;

  GuidanceRepository({required Dio dio}) : _dio = dio;

  Future<AiGuidanceResponse> fetchGuidance(String situation) async {
    final response = await _dio.post(
      '/ai/guidance',
      data: AiGuidanceRequest(situation: situation.trim()).toJson(),
    );
    return AiGuidanceResponse.fromJson(
      Map<String, dynamic>.from(response.data as Map),
    );
  }
}

