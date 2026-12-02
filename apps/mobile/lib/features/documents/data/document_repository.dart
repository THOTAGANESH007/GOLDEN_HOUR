import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/network/api_client.dart';
import '../../../core/services/network_monitor.dart';
import '../../../core/services/sync_queue.dart';
import 'document_models.dart';

final documentRepositoryProvider = Provider<DocumentRepository>((ref) {
  final client = ref.watch(apiClientProvider);
  final syncQueue = ref.watch(syncQueueProvider);
  final networkMonitor = ref.watch(networkMonitorProvider);
  return DocumentRepository(
    client,
    syncQueue: syncQueue,
    networkMonitor: networkMonitor,
  );
});

class DocumentRepository {
  static const String _documentsCacheKey = 'documents:list';

  final ApiClient _client;
  final SyncQueue? _syncQueue;
  final NetworkMonitor? _networkMonitor;

  DocumentRepository(
    this._client, {
    SyncQueue? syncQueue,
    NetworkMonitor? networkMonitor,
  })  : _syncQueue = syncQueue,
        _networkMonitor = networkMonitor;

  Dio get _dio => _client.dio;

  bool get _isOffline => _networkMonitor?.isOnline == false;

  bool _isConnectivityError(DioException e) {
    return e.type == DioExceptionType.connectionError ||
        e.type == DioExceptionType.connectionTimeout ||
        e.type == DioExceptionType.sendTimeout ||
        e.type == DioExceptionType.receiveTimeout ||
        (e.type == DioExceptionType.unknown && e.error is SocketException);
  }

  Future<List<DocumentItem>> getDocuments() async {
    final queue = _syncQueue;
    if (_isOffline && queue != null) {
      final cached = await queue.getCachedList(_documentsCacheKey);
      return cached.map(DocumentItem.fromJson).toList();
    }

    try {
      final response = await _dio.get('/documents');
      final list = response.data as List<dynamic>;
      final maps =
          list.map((item) => Map<String, dynamic>.from(item as Map)).toList();
      if (queue != null) {
        await queue.cacheList(_documentsCacheKey, maps);
      }
      return maps.map(DocumentItem.fromJson).toList();
    } on DioException catch (e) {
      if (queue != null && _isConnectivityError(e)) {
        _networkMonitor?.setOnline(false);
        final cached = await queue.getCachedList(_documentsCacheKey);
        return cached.map(DocumentItem.fromJson).toList();
      }
      throw _handleError(e);
    }
  }

  Future<DocumentItem> uploadDocument({
    required String fileName,
    required String fileType,
    required String mimeType,
    String? filePath,
    Uint8List? fileBytes,
  }) async {
    if ((filePath == null || filePath.isEmpty) && fileBytes == null) {
      throw Exception('Neither file path nor bytes provided for upload');
    }

    final queue = _syncQueue;
    if (_isOffline && queue != null) {
      return _queueOfflineUpload(
        queue,
        fileName: fileName,
        fileType: fileType,
        mimeType: mimeType,
        filePath: filePath,
        fileBytes: fileBytes,
      );
    }

    try {
      final MultipartFile multipartFile;
      if (filePath != null && filePath.isNotEmpty) {
        multipartFile = await MultipartFile.fromFile(
          filePath,
          filename: fileName,
        );
      } else if (fileBytes != null) {
        multipartFile = MultipartFile.fromBytes(
          fileBytes,
          filename: fileName,
        );
      } else {
        throw Exception('Neither file path nor bytes provided for upload');
      }

      final formData = FormData.fromMap({
        'file': multipartFile,
        'file_type': fileType,
      });

      final response = await _dio.post(
        '/documents/upload',
        data: formData,
      );

      final item = DocumentItem.fromJson(response.data as Map<String, dynamic>);
      if (queue != null) {
        final existing = await queue.getCachedList(_documentsCacheKey);
        await queue.cacheList(
          _documentsCacheKey,
          [item.toJson(), ...existing.where((e) => e['id'] != item.id)],
        );
      }
      return item;
    } on DioException catch (e) {
      if (queue != null && _isConnectivityError(e)) {
        _networkMonitor?.setOnline(false);
        return _queueOfflineUpload(
          queue,
          fileName: fileName,
          fileType: fileType,
          mimeType: mimeType,
          filePath: filePath,
          fileBytes: fileBytes,
        );
      }
      throw _handleError(e);
    }
  }

  Future<DocumentItem> _queueOfflineUpload(
    SyncQueue queue, {
    required String fileName,
    required String fileType,
    required String mimeType,
    String? filePath,
    Uint8List? fileBytes,
  }) async {
    final now = DateTime.now().toUtc();
    final tempId = 'local-doc-${now.microsecondsSinceEpoch}';
    final sizeBytes = fileBytes?.length ??
        ((filePath != null && File(filePath).existsSync())
            ? File(filePath).lengthSync()
            : 0);

    await queue.enqueue(
      SyncAction(
        id: 'act-$tempId',
        entityType: SyncEntityType.document,
        entityKey: 'document:$tempId',
        operation: SyncOperation.upload,
        timestamp: now,
        payload: {
          'id': tempId,
          'file_name': fileName,
          'file_type': fileType,
          'mime_type': mimeType,
          if (filePath != null) 'file_path': filePath,
          if (fileBytes != null) 'file_bytes_b64': base64Encode(fileBytes),
        },
      ),
    );

    final optimistic = DocumentItem(
      id: tempId,
      fileName: fileName,
      fileType: fileType,
      mimeType: mimeType,
      fileSizeBytes: sizeBytes,
      uploadedAt: now,
    );

    final existing = await queue.getCachedList(_documentsCacheKey);
    await queue.cacheList(_documentsCacheKey, [
      optimistic.toJson(),
      ...existing,
    ]);
    return optimistic;
  }

  Future<void> deleteDocument(String id) async {
    final queue = _syncQueue;
    if (_isOffline && queue != null) {
      await _queueOfflineDelete(queue, id);
      return;
    }

    try {
      await _dio.delete('/documents/$id');
      if (queue != null) {
        final existing = await queue.getCachedList(_documentsCacheKey);
        await queue.cacheList(
          _documentsCacheKey,
          existing.where((e) => e['id'] != id).toList(),
        );
      }
    } on DioException catch (e) {
      if (queue != null && _isConnectivityError(e)) {
        _networkMonitor?.setOnline(false);
        await _queueOfflineDelete(queue, id);
        return;
      }
      throw _handleError(e);
    }
  }

  Future<void> _queueOfflineDelete(SyncQueue queue, String id) async {
    final now = DateTime.now().toUtc();
    await queue.enqueue(
      SyncAction(
        id: 'act-del-$id-${now.microsecondsSinceEpoch}',
        entityType: SyncEntityType.document,
        entityKey: 'document:$id',
        operation: SyncOperation.delete,
        timestamp: now,
        payload: {'id': id},
      ),
    );
    final existing = await queue.getCachedList(_documentsCacheKey);
    await queue.cacheList(
      _documentsCacheKey,
      existing.where((e) => e['id'] != id).toList(),
    );
  }

  Exception _handleError(DioException e) {
    final msg = e.response?.data is Map
        ? (e.response?.data['detail']?.toString() ?? e.message)
        : e.message;
    return Exception(msg ?? 'Document request failed');
  }
}
