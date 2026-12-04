import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';

import '../data/sos_models.dart';
import '../data/sos_repository.dart';

typedef SosLocationFetcher = Future<({double lat, double lon})?> Function();

abstract class SosAlarmController {
  Future<void> startAlarm();
  Future<void> stopAlarm();
  void dispose();
}

class AudioPlayersSosAlarmController implements SosAlarmController {
  AudioPlayer? _player;
  bool _isPlaying = false;

  @override
  Future<void> startAlarm() async {
    try {
      _player ??= AudioPlayer();
      await _player!.setReleaseMode(ReleaseMode.loop);
      await _player!.setVolume(1.0);
      _isPlaying = true;
    } catch (e) {
      debugPrint('SOS alarm audio init fallback: $e');
    }
  }

  @override
  Future<void> stopAlarm() async {
    _isPlaying = false;
    try {
      await _player?.stop();
    } catch (_) {}
  }

  bool get isPlaying => _isPlaying;

  @override
  void dispose() {
    _isPlaying = false;
    try {
      _player?.dispose();
    } catch (_) {}
  }
}

class SosState {
  final SosEventModel? activeEvent;
  final bool isTriggering;
  final bool isCancelling;
  final bool isAlarmPlaying;
  final int graceSecondsRemaining;
  final int elapsedSeconds;
  final String? errorMessage;

  const SosState({
    this.activeEvent,
    this.isTriggering = false,
    this.isCancelling = false,
    this.isAlarmPlaying = false,
    this.graceSecondsRemaining = 0,
    this.elapsedSeconds = 0,
    this.errorMessage,
  });

  bool get hasActiveSos =>
      activeEvent != null && activeEvent!.status == 'active';

  bool get canCancelWithinGrace =>
      hasActiveSos && graceSecondsRemaining > 0;

  SosState copyWith({
    SosEventModel? activeEvent,
    bool clearEvent = false,
    bool? isTriggering,
    bool? isCancelling,
    bool? isAlarmPlaying,
    int? graceSecondsRemaining,
    int? elapsedSeconds,
    String? errorMessage,
    bool clearError = false,
  }) {
    return SosState(
      activeEvent: clearEvent ? null : (activeEvent ?? this.activeEvent),
      isTriggering: isTriggering ?? this.isTriggering,
      isCancelling: isCancelling ?? this.isCancelling,
      isAlarmPlaying: isAlarmPlaying ?? this.isAlarmPlaying,
      graceSecondsRemaining:
          graceSecondsRemaining ?? this.graceSecondsRemaining,
      elapsedSeconds: elapsedSeconds ?? this.elapsedSeconds,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }
}

Future<({double lat, double lon})?> defaultFetchSosLocation() async {
  try {
    final serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) return null;

    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    if (permission == LocationPermission.denied ||
        permission == LocationPermission.deniedForever) {
      return null;
    }

    final position = await Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.high,
        timeLimit: Duration(seconds: 4),
      ),
    );
    return (lat: position.latitude, lon: position.longitude);
  } catch (_) {
    return null;
  }
}

final sosNotifierProvider =
    StateNotifierProvider<SosNotifier, SosState>((ref) {
  final repo = ref.watch(sosRepositoryProvider);
  return SosNotifier(repo: repo);
});

class SosNotifier extends StateNotifier<SosState> {
  static const int graceWindowSeconds = 10;

  final SosRepository _repo;
  final SosLocationFetcher _locationFetcher;
  final SosAlarmController _alarmController;
  Timer? _ticker;

  SosNotifier({
    required SosRepository repo,
    SosLocationFetcher? locationFetcher,
    SosAlarmController? alarmController,
  })  : _repo = repo,
        _locationFetcher = locationFetcher ?? defaultFetchSosLocation,
        _alarmController =
            alarmController ?? AudioPlayersSosAlarmController(),
        super(const SosState());

  Future<bool> triggerSos({
    int? batteryPercent,
    String? profileLink,
  }) async {
    if (state.isTriggering) return false;
    state = state.copyWith(isTriggering: true, clearError: true);

    try {
      final coords = await _locationFetcher();
      final event = await _repo.triggerSos(
        lat: coords?.lat,
        lon: coords?.lon,
        batteryPercent: batteryPercent,
        profileLink: profileLink,
      );

      await _alarmController.startAlarm();

      final graceLeft = event.graceSecondsRemaining > 0
          ? event.graceSecondsRemaining
          : graceWindowSeconds;

      state = state.copyWith(
        activeEvent: event,
        isTriggering: false,
        isAlarmPlaying: true,
        graceSecondsRemaining: graceLeft,
        elapsedSeconds: 0,
      );
      _startGraceTimer();
      return true;
    } catch (e) {
      state = state.copyWith(
        isTriggering: false,
        errorMessage: e.toString().replaceAll('Exception: ', ''),
      );
      return false;
    }
  }

  Future<bool> cancelSos({String reason = 'False alarm'}) async {
    final active = state.activeEvent;
    if (active == null || state.isCancelling) return false;

    state = state.copyWith(isCancelling: true, clearError: true);
    try {
      final cancelled = await _repo.cancelSos(
        sosEventId: active.id,
        reason: reason,
      );
      await _alarmController.stopAlarm();
      _ticker?.cancel();

      state = state.copyWith(
        activeEvent: cancelled,
        isCancelling: false,
        isAlarmPlaying: false,
        graceSecondsRemaining: 0,
      );
      return true;
    } catch (e) {
      state = state.copyWith(
        isCancelling: false,
        errorMessage: e.toString().replaceAll('Exception: ', ''),
      );
      return false;
    }
  }

  Future<void> stopAlarmSound() async {
    await _alarmController.stopAlarm();
    state = state.copyWith(isAlarmPlaying: false);
  }

  void _startGraceTimer() {
    _ticker?.cancel();
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      final nextGrace =
          state.graceSecondsRemaining > 0 ? state.graceSecondsRemaining - 1 : 0;
      state = state.copyWith(
        graceSecondsRemaining: nextGrace,
        elapsedSeconds: state.elapsedSeconds + 1,
      );
    });
  }

  @override
  void dispose() {
    _ticker?.cancel();
    _alarmController.dispose();
    super.dispose();
  }
}

