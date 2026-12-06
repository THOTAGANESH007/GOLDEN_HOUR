import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client.dart';
import 'timeline_models.dart';

final timelineRepositoryProvider = Provider<TimelineRepository>((ref) {
  return TimelineRepository(ref.watch(apiClientProvider));
});

class TimelineRepository {
  final ApiClient _apiClient;

  TimelineRepository(this._apiClient);

  Future<TimelinePage> fetchTimeline({
    int page = 1,
    int perPage = 20,
    TimelineEventType? eventType,
  }) async {
    try {
      final response = await _apiClient.dio.get(
        '/timeline',
        queryParameters: {
          'page': page,
          'per_page': perPage,
          if (eventType != null) 'event_type': eventType.apiValue,
        },
      );
      return TimelinePage.fromJson(response.data as Map<String, dynamic>);
    } catch (e) {
      throw Exception(ApiClient.getErrorMessage(e));
    }
  }
}
