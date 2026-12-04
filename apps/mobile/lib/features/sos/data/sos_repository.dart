import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client.dart';
import 'sos_models.dart';

final sosRepositoryProvider = Provider<SosRepository>((ref) {
  final client = ref.watch(apiClientProvider);
  return SosRepository(client);
});

class SosRepository {
  final ApiClient _client;

  SosRepository(this._client);

  Dio get _dio => _client.dio;

  Future<SosEventModel> triggerSos({
    double? lat,
    double? lon,
    int? batteryPercent,
    String? profileLink,
  }) async {
    try {
      final response = await _dio.post(
        '/sos/trigger',
        data: {
          if (lat != null) 'lat': lat,
          if (lon != null) 'lon': lon,
          if (batteryPercent != null) 'battery_percent': batteryPercent,
          if (profileLink != null) 'profile_link': profileLink,
        },
      );
      return SosEventModel.fromJson(
        Map<String, dynamic>.from(response.data as Map),
      );
    } on DioException catch (e) {
      throw _handleError(e);
    }
  }

  Future<SosEventModel> cancelSos({
    String? sosEventId,
    String reason = 'False alarm',
  }) async {
    try {
      final response = await _dio.post(
        '/sos/cancel',
        data: {
          if (sosEventId != null) 'sos_event_id': sosEventId,
          'reason': reason,
        },
      );
      return SosEventModel.fromJson(
        Map<String, dynamic>.from(response.data as Map),
      );
    } on DioException catch (e) {
      throw _handleError(e);
    }
  }

  Future<SosEventModel?> getActiveSos() async {
    try {
      final response = await _dio.get('/sos/active');
      if (response.data == null) return null;
      return SosEventModel.fromJson(
        Map<String, dynamic>.from(response.data as Map),
      );
    } on DioException catch (e) {
      throw _handleError(e);
    }
  }

  Exception _handleError(DioException e) {
    final msg = e.response?.data is Map
        ? (e.response?.data['detail']?.toString() ?? e.message)
        : e.message;
    return Exception(msg ?? 'SOS request failed');
  }
}

