import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:wear/wear.dart';

import '../../../core/network/api_client.dart';
import '../../../core/services/wearable_service.dart';

class WearableState {
  final WearableConnectionStatus connectionStatus;
  final List<WearableDeviceModel> devices;
  final WearableProfileSummary? summary;
  final WearShape watchShape;
  final bool isAmbient;
  final bool isLoading;
  final bool isTriggeringSos;
  final WearableSosResult? lastSosResult;
  final String? errorMessage;

  const WearableState({
    this.connectionStatus = WearableConnectionStatus.disconnected,
    this.devices = const [],
    this.summary,
    this.watchShape = WearShape.round,
    this.isAmbient = false,
    this.isLoading = false,
    this.isTriggeringSos = false,
    this.lastSosResult,
    this.errorMessage,
  });

  WearableState copyWith({
    WearableConnectionStatus? connectionStatus,
    List<WearableDeviceModel>? devices,
    WearableProfileSummary? summary,
    WearShape? watchShape,
    bool? isAmbient,
    bool? isLoading,
    bool? isTriggeringSos,
    WearableSosResult? lastSosResult,
    String? errorMessage,
    bool clearError = false,
  }) {
    return WearableState(
      connectionStatus: connectionStatus ?? this.connectionStatus,
      devices: devices ?? this.devices,
      summary: summary ?? this.summary,
      watchShape: watchShape ?? this.watchShape,
      isAmbient: isAmbient ?? this.isAmbient,
      isLoading: isLoading ?? this.isLoading,
      isTriggeringSos: isTriggeringSos ?? this.isTriggeringSos,
      lastSosResult: lastSosResult ?? this.lastSosResult,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }
}

class WearableNotifier extends StateNotifier<WearableState> {
  final WearableService _service;

  WearableNotifier(this._service) : super(const WearableState());

  Future<void> initialize() async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final shape = await _service.detectWatchShape();
      final ambient = await _service.isAmbientMode();
      final devices = await _service.fetchDevices();
      final summary = await _service.fetchProfileSummary();

      final hasActive = devices.any((d) => d.isActive);
      state = state.copyWith(
        isLoading: false,
        watchShape: shape,
        isAmbient: ambient,
        devices: devices,
        summary: summary,
        connectionStatus: hasActive
            ? WearableConnectionStatus.connected
            : WearableConnectionStatus.disconnected,
      );
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: ApiClient.getErrorMessage(e),
      );
    }
  }

  Future<bool> registerWatch({
    required String token,
    String platform = 'wear_os',
    String? deviceName,
  }) async {
    state = state.copyWith(
      connectionStatus: WearableConnectionStatus.connecting,
      isLoading: true,
      clearError: true,
    );
    try {
      final created = await _service.registerDevice(
        token: token,
        platform: platform,
        deviceName: deviceName,
      );
      final updatedList = [
        created,
        ...state.devices
            .where((d) => d.id != created.id && d.token != created.token),
      ];
      state = state.copyWith(
        isLoading: false,
        devices: updatedList,
        connectionStatus: WearableConnectionStatus.connected,
      );
      return true;
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        connectionStatus: state.devices.any((d) => d.isActive)
            ? WearableConnectionStatus.connected
            : WearableConnectionStatus.disconnected,
        errorMessage: ApiClient.getErrorMessage(e),
      );
      return false;
    }
  }

  Future<bool> removeDevice(String deviceId) async {
    try {
      await _service.unregisterDevice(deviceId);
      final remaining = state.devices.where((d) => d.id != deviceId).toList();
      state = state.copyWith(
        devices: remaining,
        connectionStatus: remaining.any((d) => d.isActive)
            ? WearableConnectionStatus.connected
            : WearableConnectionStatus.disconnected,
      );
      return true;
    } catch (e) {
      state = state.copyWith(errorMessage: ApiClient.getErrorMessage(e));
      return false;
    }
  }

  Future<WearableSosResult?> triggerSos({
    double? latitude,
    double? longitude,
    String triggerSource = 'hardware_button',
  }) async {
    if (state.isTriggeringSos) return null;
    state = state.copyWith(isTriggeringSos: true, clearError: true);
    try {
      final activeId =
          state.devices.where((d) => d.isActive).map((d) => d.id).firstOrNull;
      final result = await _service.triggerSos(
        deviceId: activeId,
        latitude: latitude,
        longitude: longitude,
        triggerSource: triggerSource,
      );
      state = state.copyWith(
        isTriggeringSos: false,
        lastSosResult: result,
      );
      return result;
    } catch (e) {
      state = state.copyWith(
        isTriggeringSos: false,
        errorMessage: ApiClient.getErrorMessage(e),
      );
      return null;
    }
  }
}

final wearableNotifierProvider =
    StateNotifierProvider<WearableNotifier, WearableState>((ref) {
  final service = ref.watch(wearableServiceProvider);
  return WearableNotifier(service);
});
