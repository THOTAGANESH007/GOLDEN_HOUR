import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class NetworkMonitor {
  final Connectivity _connectivity;
  final Stream<List<ConnectivityResult>>? _customStream;
  final Future<List<ConnectivityResult>> Function()? _customChecker;
  final StreamController<bool> _onlineController =
      StreamController<bool>.broadcast();

  StreamSubscription<List<ConnectivityResult>>? _subscription;
  bool _isOnline;
  bool _started = false;

  NetworkMonitor({
    Connectivity? connectivity,
    Stream<List<ConnectivityResult>>? connectivityStream,
    Future<List<ConnectivityResult>> Function()? connectivityChecker,
    bool initialOnline = true,
  })  : _connectivity = connectivity ?? Connectivity(),
        _customStream = connectivityStream,
        _customChecker = connectivityChecker,
        _isOnline = initialOnline;

  bool get isOnline => _isOnline;

  Stream<bool> get onConnectivityChanged => _onlineController.stream;

  static bool hasActiveConnection(List<ConnectivityResult> results) {
    if (results.isEmpty) return false;
    return results.any((r) => r != ConnectivityResult.none);
  }

  Future<bool> checkNow() async {
    try {
      final checker = _customChecker;
      final results = checker != null
          ? await checker()
          : await _connectivity.checkConnectivity();
      _updateStatus(hasActiveConnection(results));
    } catch (_) {
      // Keep last known connectivity state if platform channel is unavailable
    }
    return _isOnline;
  }

  Future<void> startMonitoring() async {
    if (_started) return;
    _started = true;

    await checkNow();

    try {
      final stream = _customStream ?? _connectivity.onConnectivityChanged;
      _subscription = stream.listen((results) {
        _updateStatus(hasActiveConnection(results));
      });
    } catch (_) {
      // Ignore missing platform plugin in headless unit test environments
    }
  }

  /// Explicit override helper for offline/online simulation in tests.
  void setOnline(bool online) {
    _updateStatus(online);
  }

  void _updateStatus(bool online) {
    final changed = _isOnline != online;
    _isOnline = online;
    if (changed && !_onlineController.isClosed) {
      _onlineController.add(online);
    }
  }

  void dispose() {
    _subscription?.cancel();
    _onlineController.close();
  }
}

final networkMonitorProvider = Provider<NetworkMonitor>((ref) {
  final monitor = NetworkMonitor();
  unawaited(monitor.startMonitoring());
  ref.onDispose(monitor.dispose);
  return monitor;
});

final isOnlineProvider = StreamProvider<bool>((ref) async* {
  final monitor = ref.watch(networkMonitorProvider);
  yield monitor.isOnline;
  yield* monitor.onConnectivityChanged;
});

