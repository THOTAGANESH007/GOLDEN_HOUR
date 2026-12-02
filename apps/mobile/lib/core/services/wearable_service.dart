import 'package:dio/dio.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:wear/wear.dart';

import '../network/api_client.dart';

final wearableServiceProvider = Provider<WearableService>((ref) {
  final apiClient = ref.watch(apiClientProvider);
  return WearableService(dio: apiClient.dio);
});

enum WearableConnectionStatus {
  disconnected,
  connecting,
  connected,
}

class WearableDeviceModel {
  final String id;
  final String userId;
  final String token;
  final String platform;
  final String? deviceName;
  final bool isActive;
  final DateTime registeredAt;
  final DateTime lastSeenAt;

  const WearableDeviceModel({
    required this.id,
    required this.userId,
    required this.token,
    required this.platform,
    this.deviceName,
    required this.isActive,
    required this.registeredAt,
    required this.lastSeenAt,
  });

  factory WearableDeviceModel.fromJson(Map<String, dynamic> json) {
    return WearableDeviceModel(
      id: json['id']?.toString() ?? '',
      userId: json['user_id']?.toString() ?? '',
      token: json['token']?.toString() ?? '',
      platform: json['platform']?.toString() ?? 'wear_os',
      deviceName: json['device_name']?.toString(),
      isActive: json['is_active'] as bool? ?? true,
      registeredAt: DateTime.tryParse(json['registered_at']?.toString() ?? '') ??
          DateTime.now().toUtc(),
      lastSeenAt: DateTime.tryParse(json['last_seen_at']?.toString() ?? '') ??
          DateTime.now().toUtc(),
    );
  }
}

class WearableProfileSummary {
  final String qrUid;
  final String qrUrl;
  final bool qrIsActive;
  final String? fullName;
  final String? bloodGroup;
  final List<String> allergies;
  final String? primaryContactName;
  final String? primaryContactPhone;

  const WearableProfileSummary({
    required this.qrUid,
    required this.qrUrl,
    required this.qrIsActive,
    this.fullName,
    this.bloodGroup,
    this.allergies = const [],
    this.primaryContactName,
    this.primaryContactPhone,
  });

  factory WearableProfileSummary.fromJson(Map<String, dynamic> json) {
    return WearableProfileSummary(
      qrUid: json['qr_uid']?.toString() ?? '',
      qrUrl: json['qr_url']?.toString() ?? '',
      qrIsActive: json['qr_is_active'] as bool? ?? true,
      fullName: json['full_name']?.toString(),
      bloodGroup: json['blood_group']?.toString(),
      allergies: (json['allergies'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          const [],
      primaryContactName: json['primary_contact_name']?.toString(),
      primaryContactPhone: json['primary_contact_phone']?.toString(),
    );
  }
}

class WearableSosResult {
  final String status;
  final String scanEventId;
  final String qrUid;
  final int notifiedContacts;
  final int wearableSyncSent;
  final String? mapsUrl;
  final DateTime triggeredAt;

  const WearableSosResult({
    required this.status,
    required this.scanEventId,
    required this.qrUid,
    required this.notifiedContacts,
    required this.wearableSyncSent,
    this.mapsUrl,
    required this.triggeredAt,
  });

  factory WearableSosResult.fromJson(Map<String, dynamic> json) {
    return WearableSosResult(
      status: json['status']?.toString() ?? 'sos_triggered',
      scanEventId: json['scan_event_id']?.toString() ?? '',
      qrUid: json['qr_uid']?.toString() ?? '',
      notifiedContacts: (json['notified_contacts'] as num?)?.toInt() ?? 0,
      wearableSyncSent: (json['wearable_sync_sent'] as num?)?.toInt() ?? 0,
      mapsUrl: json['maps_url']?.toString(),
      triggeredAt: DateTime.tryParse(json['triggered_at']?.toString() ?? '') ??
          DateTime.now().toUtc(),
    );
  }
}

/// Service bridging Wear OS companion hardware capabilities and backend wearable APIs.
class WearableService {
  final Dio _dio;

  WearableService({required Dio dio}) : _dio = dio;

  /// Hardware keys commonly mapped to Wear OS wrist/crown/side action buttons.
  static final Set<LogicalKeyboardKey> sosHardwareKeys = {
    LogicalKeyboardKey.gameButtonA,
    LogicalKeyboardKey.camera,
    LogicalKeyboardKey.f1,
    LogicalKeyboardKey.audioVolumeUp,
  };

  /// Returns true when a physical watch button key-down event should trigger SOS.
  bool isHardwareSosKey(KeyEvent event) {
    return event is KeyDownEvent && sosHardwareKeys.contains(event.logicalKey);
  }

  /// Safely query watch shape via `wear` plugin, falling back to `WearShape.round`.
  Future<WearShape> detectWatchShape() async {
    try {
      final shape = await Wear.instance.getShape();
      return shape == 'square' ? WearShape.square : WearShape.round;
    } on MissingPluginException {
      return WearShape.round;
    } on PlatformException {
      return WearShape.round;
    } catch (_) {
      return WearShape.round;
    }
  }

  /// Safely query ambient display mode via `wear` plugin.
  Future<bool> isAmbientMode() async {
    try {
      return await Wear.instance.isAmbient();
    } on MissingPluginException {
      return false;
    } on PlatformException {
      return false;
    } catch (_) {
      return false;
    }
  }

  /// Register or update a wearable device token (`POST /wearable/register`).
  Future<WearableDeviceModel> registerDevice({
    required String token,
    String platform = 'wear_os',
    String? deviceName,
  }) async {
    final response = await _dio.post(
      '/wearable/register',
      data: {
        'token': token,
        'platform': platform,
        if (deviceName != null && deviceName.isNotEmpty)
          'device_name': deviceName,
      },
    );
    return WearableDeviceModel.fromJson(
      Map<String, dynamic>.from(response.data as Map),
    );
  }

  /// Fetch all paired wearable devices (`GET /wearable/devices`).
  Future<List<WearableDeviceModel>> fetchDevices() async {
    final response = await _dio.get('/wearable/devices');
    final list = response.data as List<dynamic>;
    return list
        .map((e) => WearableDeviceModel.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();
  }

  /// Remove a paired wearable device (`DELETE /wearable/{deviceId}`).
  Future<void> unregisterDevice(String deviceId) async {
    await _dio.delete('/wearable/$deviceId');
  }

  /// Fetch minimal emergency summary for watch face (`GET /wearable/profile-summary`).
  Future<WearableProfileSummary> fetchProfileSummary() async {
    final response = await _dio.get('/wearable/profile-summary');
    return WearableProfileSummary.fromJson(
      Map<String, dynamic>.from(response.data as Map),
    );
  }

  /// Trigger an emergency SOS alert from the watch (`POST /wearable/sos`).
  Future<WearableSosResult> triggerSos({
    String? deviceId,
    double? latitude,
    double? longitude,
    String triggerSource = 'hardware_button',
  }) async {
    final response = await _dio.post(
      '/wearable/sos',
      data: {
        if (deviceId != null) 'device_id': deviceId,
        if (latitude != null) 'latitude': latitude,
        if (longitude != null) 'longitude': longitude,
        'trigger_source': triggerSource,
      },
    );
    return WearableSosResult.fromJson(
      Map<String, dynamic>.from(response.data as Map),
    );
  }
}
