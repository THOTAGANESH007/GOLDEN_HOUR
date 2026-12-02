import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive/hive.dart';
import 'package:path_provider/path_provider.dart';

enum SyncEntityType {
  profile,
  contact,
  document;

  static SyncEntityType fromString(String value) {
    return SyncEntityType.values.firstWhere(
      (e) => e.name == value,
      orElse: () => SyncEntityType.profile,
    );
  }
}

enum SyncOperation {
  create,
  update,
  delete,
  upload;

  static SyncOperation fromString(String value) {
    return SyncOperation.values.firstWhere(
      (e) => e.name == value,
      orElse: () => SyncOperation.update,
    );
  }
}

enum ConflictDecision {
  applyLocal,
  keepServer,
}

class ConflictResolution {
  /// Applies Last-Write-Wins (LWW) using UTC timestamps.
  static ConflictDecision resolveLastWriteWins({
    required DateTime localTimestamp,
    DateTime? serverUpdatedAt,
  }) {
    if (serverUpdatedAt == null) return ConflictDecision.applyLocal;
    return localTimestamp.toUtc().isAfter(serverUpdatedAt.toUtc())
        ? ConflictDecision.applyLocal
        : ConflictDecision.keepServer;
  }

  /// Merges two partial payload maps using Last-Write-Wins.
  static Map<String, dynamic> mergePayloads({
    required Map<String, dynamic> older,
    required Map<String, dynamic> newer,
  }) {
    return {
      ...older,
      ...newer,
    };
  }
}

class SyncAction {
  final String id;
  final SyncEntityType entityType;
  final String entityKey;
  final SyncOperation operation;
  final Map<String, dynamic> payload;
  final DateTime timestamp;
  final int retryCount;
  final String? lastError;

  SyncAction({
    required this.id,
    required this.entityType,
    required this.entityKey,
    required this.operation,
    required this.payload,
    DateTime? timestamp,
    this.retryCount = 0,
    this.lastError,
  }) : timestamp = (timestamp ?? DateTime.now()).toUtc();

  SyncAction copyWith({
    String? id,
    SyncEntityType? entityType,
    String? entityKey,
    SyncOperation? operation,
    Map<String, dynamic>? payload,
    DateTime? timestamp,
    int? retryCount,
    String? lastError,
  }) {
    return SyncAction(
      id: id ?? this.id,
      entityType: entityType ?? this.entityType,
      entityKey: entityKey ?? this.entityKey,
      operation: operation ?? this.operation,
      payload: payload ?? this.payload,
      timestamp: (timestamp ?? this.timestamp).toUtc(),
      retryCount: retryCount ?? this.retryCount,
      lastError: lastError ?? this.lastError,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'entity_type': entityType.name,
        'entity_key': entityKey,
        'operation': operation.name,
        'payload': payload,
        'timestamp': timestamp.toUtc().toIso8601String(),
        'retry_count': retryCount,
        if (lastError != null) 'last_error': lastError,
      };

  factory SyncAction.fromJson(Map<String, dynamic> json) {
    return SyncAction(
      id: json['id'] as String? ?? '',
      entityType:
          SyncEntityType.fromString(json['entity_type'] as String? ?? 'profile'),
      entityKey: json['entity_key'] as String? ?? '',
      operation:
          SyncOperation.fromString(json['operation'] as String? ?? 'update'),
      payload: Map<String, dynamic>.from(
        (json['payload'] as Map?)?.cast<String, dynamic>() ?? const {},
      ),
      timestamp: json['timestamp'] != null
          ? DateTime.parse(json['timestamp'].toString()).toUtc()
          : DateTime.now().toUtc(),
      retryCount: (json['retry_count'] as num?)?.toInt() ?? 0,
      lastError: json['last_error'] as String?,
    );
  }
}

/// Abstract key-value persistence layer for SyncQueue so both Hive and
/// in-memory test stores work interchangeably.
abstract class SyncQueueStore {
  Future<void> init({String? directoryPath});
  List<String> readAllActionJson();
  Future<void> putActionJson(String id, String encoded);
  Future<void> deleteAction(String id);
  Future<void> clearActions();

  String? readCacheJson(String key);
  Future<void> putCacheJson(String key, String encoded);
}

class HiveSyncQueueStore implements SyncQueueStore {
  static const String queueBoxName = 'golden_hour_sync_queue';
  static const String cacheBoxName = 'golden_hour_offline_cache';

  Box<String>? _queueBox;
  Box<String>? _cacheBox;
  bool _initialized = false;

  @override
  Future<void> init({String? directoryPath}) async {
    if (_initialized &&
        (_queueBox?.isOpen ?? false) &&
        (_cacheBox?.isOpen ?? false)) {
      return;
    }

    if (directoryPath != null) {
      Hive.init(directoryPath);
    } else if (!kIsWeb) {
      try {
        final dir = await getApplicationDocumentsDirectory();
        Hive.init('${dir.path}${Platform.pathSeparator}golden_hour_hive');
      } catch (_) {
        // Fallback when path_provider plugin is unavailable (e.g., headless tests)
        final fallback =
            Directory('${Directory.systemTemp.path}/golden_hour_hive');
        if (!fallback.existsSync()) {
          fallback.createSync(recursive: true);
        }
        Hive.init(fallback.path);
      }
    }

    _queueBox = Hive.isBoxOpen(queueBoxName)
        ? Hive.box<String>(queueBoxName)
        : await Hive.openBox<String>(queueBoxName);
    _cacheBox = Hive.isBoxOpen(cacheBoxName)
        ? Hive.box<String>(cacheBoxName)
        : await Hive.openBox<String>(cacheBoxName);
    _initialized = true;
  }

  @override
  List<String> readAllActionJson() {
    final box = _queueBox;
    if (box == null || !box.isOpen) return const [];
    return box.values.toList();
  }

  @override
  Future<void> putActionJson(String id, String encoded) async {
    await init();
    await _queueBox?.put(id, encoded);
  }

  @override
  Future<void> deleteAction(String id) async {
    await init();
    await _queueBox?.delete(id);
  }

  @override
  Future<void> clearActions() async {
    await init();
    await _queueBox?.clear();
  }

  @override
  String? readCacheJson(String key) {
    final box = _cacheBox;
    if (box == null || !box.isOpen) return null;
    return box.get(key);
  }

  @override
  Future<void> putCacheJson(String key, String encoded) async {
    await init();
    await _cacheBox?.put(key, encoded);
  }
}

class InMemorySyncQueueStore implements SyncQueueStore {
  final Map<String, String> _actions = {};
  final Map<String, String> _cache = {};

  @override
  Future<void> init({String? directoryPath}) async {}

  @override
  List<String> readAllActionJson() => _actions.values.toList();

  @override
  Future<void> putActionJson(String id, String encoded) async {
    _actions[id] = encoded;
  }

  @override
  Future<void> deleteAction(String id) async {
    _actions.remove(id);
  }

  @override
  Future<void> clearActions() async {
    _actions.clear();
  }

  @override
  String? readCacheJson(String key) => _cache[key];

  @override
  Future<void> putCacheJson(String key, String encoded) async {
    _cache[key] = encoded;
  }
}

class SyncQueue {
  final SyncQueueStore _store;
  final StreamController<int> _pendingCountController =
      StreamController<int>.broadcast();
  final Map<String, SyncAction> _actions = {};
  bool _isInitialized = false;

  SyncQueue({SyncQueueStore? store}) : _store = store ?? HiveSyncQueueStore();

  factory SyncQueue.inMemory() => SyncQueue(store: InMemorySyncQueueStore());

  Stream<int> get pendingCountStream => _pendingCountController.stream;

  int get pendingCount => _actions.length;

  Future<void> init({String? directoryPath}) async {
    if (_isInitialized) return;
    await _store.init(directoryPath: directoryPath);
    _actions.clear();
    for (final raw in _store.readAllActionJson()) {
      try {
        final decoded = jsonDecode(raw) as Map<String, dynamic>;
        final action = SyncAction.fromJson(decoded);
        if (action.id.isNotEmpty) {
          _actions[action.id] = action;
        }
      } catch (_) {
        // Ignore malformed legacy entries safely
      }
    }
    _isInitialized = true;
    _emitCount();
  }

  List<SyncAction> getPending() {
    final list = _actions.values.toList()
      ..sort((a, b) => a.timestamp.compareTo(b.timestamp));
    return List.unmodifiable(list);
  }

  /// Enqueues an action and applies local Last-Write-Wins coalescing on matching [entityKey].
  Future<SyncAction> enqueue(SyncAction incoming) async {
    await init();

    final existing = _findByEntityKey(incoming.entityKey);
    if (existing != null) {
      // If an offline-created item is deleted before syncing, drop both.
      if (existing.operation == SyncOperation.create &&
          incoming.operation == SyncOperation.delete) {
        _actions.remove(existing.id);
        await _store.deleteAction(existing.id);
        _emitCount();
        return incoming;
      }

      final decision = ConflictResolution.resolveLastWriteWins(
        localTimestamp: incoming.timestamp,
        serverUpdatedAt: existing.timestamp,
      );

      // Equal or newer local timestamp wins; strictly older incoming is stale.
      final isStale = incoming.timestamp.isBefore(existing.timestamp) &&
          decision == ConflictDecision.keepServer;
      if (isStale) {
        return existing;
      }

      final mergedPayload = existing.operation == SyncOperation.update &&
              incoming.operation == SyncOperation.update
          ? ConflictResolution.mergePayloads(
              older: existing.payload,
              newer: incoming.payload,
            )
          : incoming.payload;

      final resolvedOperation = existing.operation == SyncOperation.create &&
              incoming.operation == SyncOperation.update
          ? SyncOperation.create
          : incoming.operation;

      final updated = existing.copyWith(
        operation: resolvedOperation,
        payload: mergedPayload,
        timestamp: incoming.timestamp,
        retryCount: 0,
      );
      _actions[updated.id] = updated;
      await _store.putActionJson(updated.id, jsonEncode(updated.toJson()));
      _emitCount();
      return updated;
    }

    _actions[incoming.id] = incoming;
    await _store.putActionJson(incoming.id, jsonEncode(incoming.toJson()));
    _emitCount();
    return incoming;
  }

  SyncAction? _findByEntityKey(String entityKey) {
    if (entityKey.isEmpty) return null;
    for (final action in _actions.values) {
      if (action.entityKey == entityKey) return action;
    }
    return null;
  }

  Future<void> markCompleted(String id) async {
    await init();
    if (_actions.remove(id) != null) {
      await _store.deleteAction(id);
      _emitCount();
    }
  }

  Future<void> markFailed(String id, {String? error}) async {
    await init();
    final existing = _actions[id];
    if (existing == null) return;
    final updated = existing.copyWith(
      retryCount: existing.retryCount + 1,
      lastError: error,
    );
    _actions[id] = updated;
    await _store.putActionJson(id, jsonEncode(updated.toJson()));
    _emitCount();
  }

  Future<void> clearAll() async {
    await init();
    _actions.clear();
    await _store.clearActions();
    _emitCount();
  }

  Future<void> cacheEntity(String key, Map<String, dynamic> data) async {
    await init();
    await _store.putCacheJson(key, jsonEncode(data));
  }

  Future<Map<String, dynamic>?> getCachedEntity(String key) async {
    await init();
    final raw = _store.readCacheJson(key);
    if (raw == null || raw.isEmpty) return null;
    try {
      return jsonDecode(raw) as Map<String, dynamic>;
    } catch (_) {
      return null;
    }
  }

  Future<void> cacheList(String key, List<Map<String, dynamic>> items) async {
    await init();
    await _store.putCacheJson(key, jsonEncode(items));
  }

  Future<List<Map<String, dynamic>>> getCachedList(String key) async {
    await init();
    final raw = _store.readCacheJson(key);
    if (raw == null || raw.isEmpty) return const [];
    try {
      final decoded = jsonDecode(raw) as List<dynamic>;
      return decoded
          .map((e) => Map<String, dynamic>.from(e as Map))
          .toList();
    } catch (_) {
      return const [];
    }
  }

  void _emitCount() {
    if (!_pendingCountController.isClosed) {
      _pendingCountController.add(_actions.length);
    }
  }

  void dispose() {
    _pendingCountController.close();
  }
}

final syncQueueProvider = Provider<SyncQueue>((ref) {
  final queue = SyncQueue();
  unawaited(queue.init());
  ref.onDispose(queue.dispose);
  return queue;
});

final pendingSyncCountProvider = StreamProvider<int>((ref) async* {
  final queue = ref.watch(syncQueueProvider);
  await queue.init();
  yield queue.pendingCount;
  yield* queue.pendingCountStream;
});

