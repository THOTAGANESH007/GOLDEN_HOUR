import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../network/api_client.dart';
import 'network_monitor.dart';
import 'sync_queue.dart';

enum SyncState {
  synced,
  syncing,
  offline,
  error,
}

class SyncStatusSnapshot {
  final SyncState state;
  final int pendingCount;
  final DateTime? lastSyncedAt;
  final String? lastError;

  const SyncStatusSnapshot({
    required this.state,
    required this.pendingCount,
    this.lastSyncedAt,
    this.lastError,
  });

  factory SyncStatusSnapshot.initial({bool isOnline = true, int pendingCount = 0}) {
    return SyncStatusSnapshot(
      state: !isOnline ? SyncState.offline : SyncState.synced,
      pendingCount: pendingCount,
    );
  }
}

typedef SyncActionExecutor = Future<DateTime?> Function(SyncAction action);
typedef SyncDelayFn = Future<void> Function(Duration duration);
typedef SyncBackoffCalculator = Duration Function(int attempt);

/// Top-level Isolate entry point used by [compute] to sort and deduplicate
/// pending sync payloads off the UI thread.
List<Map<String, dynamic>> prepareBatchInIsolate(
  List<Map<String, dynamic>> rawActions,
) {
  final byKey = <String, Map<String, dynamic>>{};
  for (final item in rawActions) {
    final key = item['entity_key'] as String? ?? item['id'] as String? ?? '';
    final existing = byKey[key];
    if (existing == null) {
      byKey[key] = item;
    } else {
      final existingTs = DateTime.tryParse(existing['timestamp']?.toString() ?? '') ??
          DateTime.fromMillisecondsSinceEpoch(0);
      final incomingTs = DateTime.tryParse(item['timestamp']?.toString() ?? '') ??
          DateTime.fromMillisecondsSinceEpoch(0);
      if (!incomingTs.isBefore(existingTs)) {
        byKey[key] = item;
      }
    }
  }
  final prepared = byKey.values.toList()
    ..sort((a, b) {
      final aTs = DateTime.tryParse(a['timestamp']?.toString() ?? '') ??
          DateTime.fromMillisecondsSinceEpoch(0);
      final bTs = DateTime.tryParse(b['timestamp']?.toString() ?? '') ??
          DateTime.fromMillisecondsSinceEpoch(0);
      return aTs.compareTo(bTs);
    });
  return prepared;
}

class SyncWorker {
  static const int defaultMaxRetries = 3;

  final SyncQueue queue;
  final NetworkMonitor networkMonitor;
  final SyncActionExecutor executor;
  final int maxRetries;
  final SyncDelayFn _delayFn;
  final SyncBackoffCalculator _backoffFn;
  final bool useIsolate;

  final StreamController<SyncStatusSnapshot> _statusController =
      StreamController<SyncStatusSnapshot>.broadcast();

  StreamSubscription<bool>? _connectivitySub;
  StreamSubscription<int>? _queueSub;
  bool _isProcessing = false;
  late SyncStatusSnapshot _currentStatus;

  SyncWorker({
    required this.queue,
    required this.networkMonitor,
    required this.executor,
    this.maxRetries = defaultMaxRetries,
    SyncDelayFn? delayFn,
    SyncBackoffCalculator? backoffFn,
    this.useIsolate = true,
  })  : _delayFn = delayFn ?? Future.delayed,
        _backoffFn = backoffFn ?? defaultBackoffDuration {
    _currentStatus = SyncStatusSnapshot.initial(
      isOnline: networkMonitor.isOnline,
      pendingCount: queue.pendingCount,
    );
  }

  /// Default exponential backoff delays: retry 1 -> 2s, retry 2 -> 4s, retry 3 -> 8s.
  static Duration defaultBackoffDuration(int attempt) {
    final clampedAttempt = attempt < 1 ? 1 : attempt;
    return Duration(seconds: 1 << clampedAttempt);
  }

  SyncStatusSnapshot get currentStatus => _currentStatus;
  Stream<SyncStatusSnapshot> get statusStream => _statusController.stream;

  Future<void> start() async {
    await queue.init();
    await networkMonitor.startMonitoring();

    _emitStatus(
      state: networkMonitor.isOnline ? SyncState.synced : SyncState.offline,
      pendingCount: queue.pendingCount,
    );

    _connectivitySub ??= networkMonitor.onConnectivityChanged.listen((online) {
      if (online) {
        unawaited(processQueue());
      } else {
        _emitStatus(
          state: SyncState.offline,
          pendingCount: queue.pendingCount,
        );
      }
    });

    _queueSub ??= queue.pendingCountStream.listen((count) {
      if (!_isProcessing) {
        _emitStatus(
          state: networkMonitor.isOnline ? _currentStatus.state : SyncState.offline,
          pendingCount: count,
        );
      }
    });

    if (networkMonitor.isOnline && queue.pendingCount > 0) {
      await processQueue();
    }
  }

  Future<void> processQueue() async {
    if (_isProcessing) return;
    await queue.init();

    if (!networkMonitor.isOnline) {
      _emitStatus(
        state: SyncState.offline,
        pendingCount: queue.pendingCount,
      );
      return;
    }

    final pendingRaw = queue.getPending().map((a) => a.toJson()).toList();
    if (pendingRaw.isEmpty) {
      _emitStatus(
        state: SyncState.synced,
        pendingCount: 0,
        lastSyncedAt: DateTime.now().toUtc(),
      );
      return;
    }

    _isProcessing = true;
    _emitStatus(
      state: SyncState.syncing,
      pendingCount: pendingRaw.length,
    );

    try {
      final preparedRaw = useIsolate
          ? await compute(prepareBatchInIsolate, pendingRaw)
          : prepareBatchInIsolate(pendingRaw);
      final actions = preparedRaw.map(SyncAction.fromJson).toList();

      for (final action in actions) {
        if (!networkMonitor.isOnline) {
          _emitStatus(
            state: SyncState.offline,
            pendingCount: queue.pendingCount,
          );
          return;
        }

        final success = await _executeWithRetry(action);
        if (!success && !networkMonitor.isOnline) {
          _emitStatus(
            state: SyncState.offline,
            pendingCount: queue.pendingCount,
          );
          return;
        }
      }

      if (queue.pendingCount == 0) {
        _emitStatus(
          state: SyncState.synced,
          pendingCount: 0,
          lastSyncedAt: DateTime.now().toUtc(),
        );
      } else {
        _emitStatus(
          state: networkMonitor.isOnline ? SyncState.error : SyncState.offline,
          pendingCount: queue.pendingCount,
          lastError: _currentStatus.lastError,
        );
      }
    } finally {
      _isProcessing = false;
    }
  }

  Future<bool> _executeWithRetry(SyncAction action) async {
    Object? lastErr;
    for (int attempt = 0; attempt <= maxRetries; attempt++) {
      if (!networkMonitor.isOnline) {
        return false;
      }

      if (attempt > 0) {
        final delay = _backoffFn(attempt);
        await _delayFn(delay);
        if (!networkMonitor.isOnline) {
          return false;
        }
      }

      try {
        final serverUpdatedAt = await executor(action);
        final decision = ConflictResolution.resolveLastWriteWins(
          localTimestamp: action.timestamp,
          serverUpdatedAt: serverUpdatedAt,
        );
        if (decision == ConflictDecision.keepServer) {
          // Server had a newer write already committed; discard stale local mutation.
          await queue.markCompleted(action.id);
          return true;
        }
        await queue.markCompleted(action.id);
        return true;
      } catch (e) {
        lastErr = e;
        await queue.markFailed(action.id, error: e.toString());
        if (attempt == maxRetries) {
          _emitStatus(
            state: SyncState.error,
            pendingCount: queue.pendingCount,
            lastError: e.toString(),
          );
          return false;
        }
      }
    }
    if (lastErr != null) {
      _emitStatus(
        state: SyncState.error,
        pendingCount: queue.pendingCount,
        lastError: lastErr.toString(),
      );
    }
    return false;
  }

  void _emitStatus({
    required SyncState state,
    required int pendingCount,
    DateTime? lastSyncedAt,
    String? lastError,
  }) {
    _currentStatus = SyncStatusSnapshot(
      state: state,
      pendingCount: pendingCount,
      lastSyncedAt: lastSyncedAt ?? _currentStatus.lastSyncedAt,
      lastError: state == SyncState.synced ? null : (lastError ?? _currentStatus.lastError),
    );
    if (!_statusController.isClosed) {
      _statusController.add(_currentStatus);
    }
  }

  void dispose() {
    _connectivitySub?.cancel();
    _queueSub?.cancel();
    _statusController.close();
  }
}

/// Default API dispatcher executing queued mutations against backend REST endpoints.
Future<DateTime?> syncActionWithApiClient(
  ApiClient client,
  SyncAction action,
) async {
  final dio = client.dio;

  switch (action.entityType) {
    case SyncEntityType.profile:
      if (action.entityKey == 'privacy:me') {
        final response = await dio.patch(
          '/profile/me/privacy',
          data: action.payload,
        );
        return _extractUpdatedAt(response.data);
      }
      final response = await dio.put('/profile/me', data: action.payload);
      return _extractUpdatedAt(response.data);

    case SyncEntityType.contact:
      final contactId = action.payload['id']?.toString() ??
          action.entityKey.replaceFirst('contact:', '');
      if (action.operation == SyncOperation.create) {
        final body = Map<String, dynamic>.from(action.payload)..remove('id');
        await dio.post('/profile/contacts', data: body);
        return null;
      }
      if (action.operation == SyncOperation.update) {
        final body = Map<String, dynamic>.from(action.payload)..remove('id');
        await dio.put('/profile/contacts/$contactId', data: body);
        return null;
      }
      if (action.operation == SyncOperation.delete) {
        await dio.delete('/profile/contacts/$contactId');
        return null;
      }
      return null;

    case SyncEntityType.document:
      if (action.operation == SyncOperation.delete) {
        final docId = action.entityKey.replaceFirst('document:', '');
        await dio.delete('/documents/$docId');
        return null;
      }
      final fileName = action.payload['file_name'] as String? ?? 'document';
      final fileType = action.payload['file_type'] as String? ?? 'other';
      final filePath = action.payload['file_path'] as String?;
      final encodedBytes = action.payload['file_bytes_b64'] as String?;

      MultipartFile multipartFile;
      if (encodedBytes != null && encodedBytes.isNotEmpty) {
        multipartFile = MultipartFile.fromBytes(
          base64Decode(encodedBytes),
          filename: fileName,
        );
      } else if (filePath != null && File(filePath).existsSync()) {
        multipartFile = await MultipartFile.fromFile(
          filePath,
          filename: fileName,
        );
      } else {
        throw StateError('Offline document binary no longer available for $fileName');
      }

      final formData = FormData.fromMap({
        'file': multipartFile,
        'file_type': fileType,
        'file_name': fileName,
      });
      await dio.post('/documents/upload', data: formData);
      return null;
  }
}

DateTime? _extractUpdatedAt(dynamic data) {
  if (data is Map && data['updated_at'] != null) {
    return DateTime.tryParse(data['updated_at'].toString())?.toUtc();
  }
  return null;
}

final syncWorkerProvider = Provider<SyncWorker>((ref) {
  final queue = ref.watch(syncQueueProvider);
  final networkMonitor = ref.watch(networkMonitorProvider);
  final apiClient = ref.watch(apiClientProvider);

  final worker = SyncWorker(
    queue: queue,
    networkMonitor: networkMonitor,
    executor: (action) => syncActionWithApiClient(apiClient, action),
  );
  unawaited(worker.start());
  ref.onDispose(worker.dispose);
  return worker;
});

final syncStatusProvider = StreamProvider<SyncStatusSnapshot>((ref) async* {
  final worker = ref.watch(syncWorkerProvider);
  yield worker.currentStatus;
  yield* worker.statusStream;
});
