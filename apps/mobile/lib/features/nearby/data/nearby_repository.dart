import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client.dart';
import 'nearby_models.dart';

final nearbyRepositoryProvider = Provider<NearbyRepository>((ref) {
  return NearbyRepository(ref.watch(apiClientProvider));
});

class NearbyRepository {
  final ApiClient _apiClient;

  NearbyRepository(this._apiClient);

  Future<NearbyPlacesResult> fetchNearby({
    required NearbyCategory category,
    required double latitude,
    required double longitude,
    int radiusMeters = 5000,
  }) async {
    try {
      final response = await _apiClient.dio.get(
        '/nearby/${category.endpointSlug}',
        queryParameters: {
          'lat': latitude,
          'lon': longitude,
          'radius': radiusMeters,
        },
      );
      return NearbyPlacesResult.fromJson(
        response.data as Map<String, dynamic>,
      );
    } catch (e) {
      throw Exception(ApiClient.getErrorMessage(e));
    }
  }
}
