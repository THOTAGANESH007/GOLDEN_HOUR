import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:golden_hour/core/network/api_client.dart';
import 'package:golden_hour/core/services/network_monitor.dart';
import 'package:golden_hour/core/services/secure_storage_service.dart';
import 'package:golden_hour/core/services/sync_queue.dart';
import 'package:golden_hour/core/services/sync_worker.dart';
import 'package:golden_hour/core/widgets/sync_status_badge.dart';
import 'package:golden_hour/features/documents/data/document_repository.dart';
import 'package:golden_hour/features/profile/data/profile_models.dart';
import 'package:golden_hour/features/profile/data/profile_repository.dart';
import 'package:hive/hive.dart';

class _RecordingRequest {
  final String method;
  final String path;
  final dynamic data;

  _RecordingRequest(this.method, this.path, this.data);
}

class _FakeHttpAdapter implements HttpClientAdapter {
  final List<_RecordingRequest> recordedRequests = [];
  ResponseBody Function(RequestOptions options)? handler;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    recordedRequests.add(
      _RecordingRequest(options.method, options.path, options.data),
    );
    if (handler != null) {
      return handler!(options);
    }
    return ResponseBody.fromString(
      jsonEncode({'status': 'ok'}),
      200,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

class _FakeApiClient implements ApiClient {
  @override
  final Dio dio;
  @override
  final SecureStorageService storageService = SecureStorageService();

  _FakeApiClient(this.dio);
}

void main() {
  group('SyncQueue unit tests', () {
    test('enqueues actions and persists via Hive across re-initialization',
        () async {
      final tempDir = Directory.systemTemp.createTempSync('gh_hive_test_');
      addTearDown(() async {
        await Hive.close();
        if (tempDir.existsSync()) {
          tempDir.deleteSync(recursive: true);
        }
      });

      final queue1 = SyncQueue();
      await queue1.init(directoryPath: tempDir.path);
      await queue1.clearAll();

      final t1 = DateTime.utc(2026, 12, 2, 10, 0, 0);
      await queue1.enqueue(
        SyncAction(
          id: 'act-1',
          entityType: SyncEntityType.profile,
          entityKey: 'profile:me',
          operation: SyncOperation.update,
          payload: {'blood_group': 'O+'},
          timestamp: t1,
        ),
      );
      await queue1.enqueue(
        SyncAction(
          id: 'act-2',
          entityType: SyncEntityType.contact,
          entityKey: 'contact:c1',
          operation: SyncOperation.create,
          payload: {'name': 'Asha', 'phone': '+919999999999', 'relation': 'Mother'},
          timestamp: t1.add(const Duration(seconds: 5)),
        ),
      );

      expect(queue1.pendingCount, 2);
      final pending1 = queue1.getPending();
      expect(pending1.first.id, 'act-1');
      expect(pending1.last.id, 'act-2');

      // Re-open from same Hive directory to confirm disk persistence
      await Hive.close();
      final queue2 = SyncQueue();
      await queue2.init(directoryPath: tempDir.path);

      expect(queue2.pendingCount, 2);
      final restored = queue2.getPending();
      expect(restored.map((e) => e.id).toList(), ['act-1', 'act-2']);
      expect(restored.first.payload['blood_group'], 'O+');
    });
  });

  group('SyncWorker unit tests', () {
    test('processes queue and dispatches correct backend API requests',
        () async {
      final queue = SyncQueue.inMemory();
      await queue.init();
      final monitor = NetworkMonitor(initialOnline: true);

      final adapter = _FakeHttpAdapter()
        ..handler = (options) {
          if (options.path == '/profile/me') {
            return ResponseBody.fromString(
              jsonEncode({
                'id': 'p1',
                'user_id': 'u1',
                'blood_group': 'AB+',
                'updated_at': '2026-12-02T09:00:00Z',
              }),
              200,
              headers: {
                Headers.contentTypeHeader: [Headers.jsonContentType],
              },
            );
          }
          return ResponseBody.fromString(
            jsonEncode({'ok': true}),
            200,
            headers: {
              Headers.contentTypeHeader: [Headers.jsonContentType],
            },
          );
        };

      final dio = Dio(BaseOptions(baseUrl: 'https://api.test'))
        ..httpClientAdapter = adapter;
      final apiClient = _FakeApiClient(dio);

      final ts = DateTime.utc(2026, 12, 2, 10, 0, 0);
      await queue.enqueue(
        SyncAction(
          id: 'a-prof',
          entityType: SyncEntityType.profile,
          entityKey: 'profile:me',
          operation: SyncOperation.update,
          payload: {'blood_group': 'AB+'},
          timestamp: ts,
        ),
      );
      await queue.enqueue(
        SyncAction(
          id: 'a-priv',
          entityType: SyncEntityType.profile,
          entityKey: 'privacy:me',
          operation: SyncOperation.update,
          payload: {'show_photo': true},
          timestamp: ts.add(const Duration(seconds: 1)),
        ),
      );
      await queue.enqueue(
        SyncAction(
          id: 'a-contact',
          entityType: SyncEntityType.contact,
          entityKey: 'contact:local-1',
          operation: SyncOperation.create,
          payload: {
            'id': 'local-1',
            'name': 'Dr. Rao',
            'relation': 'Doctor',
            'phone': '+919876543210',
          },
          timestamp: ts.add(const Duration(seconds: 2)),
        ),
      );
      await queue.enqueue(
        SyncAction(
          id: 'a-doc-up',
          entityType: SyncEntityType.document,
          entityKey: 'document:local-d1',
          operation: SyncOperation.upload,
          payload: {
            'id': 'local-d1',
            'file_name': 'ecg.pdf',
            'file_type': 'lab_report',
            'mime_type': 'application/pdf',
            'file_bytes_b64': base64Encode([1, 2, 3, 4]),
          },
          timestamp: ts.add(const Duration(seconds: 3)),
        ),
      );
      await queue.enqueue(
        SyncAction(
          id: 'a-doc-del',
          entityType: SyncEntityType.document,
          entityKey: 'document:remote-doc-9',
          operation: SyncOperation.delete,
          payload: {'id': 'remote-doc-9'},
          timestamp: ts.add(const Duration(seconds: 4)),
        ),
      );

      final worker = SyncWorker(
        queue: queue,
        networkMonitor: monitor,
        executor: (action) => syncActionWithApiClient(apiClient, action),
        useIsolate: false,
      );

      await worker.processQueue();

      expect(queue.pendingCount, 0);
      expect(worker.currentStatus.state, SyncState.synced);
      expect(
        adapter.recordedRequests.map((r) => '${r.method} ${r.path}').toList(),
        [
          'PUT /profile/me',
          'PATCH /profile/me/privacy',
          'POST /profile/contacts',
          'POST /documents/upload',
          'DELETE /documents/remote-doc-9',
        ],
      );
    });

    test('retries transient errors with exact 2s, 4s, 8s exponential backoff',
        () async {
      final queue = SyncQueue.inMemory();
      await queue.init();
      final monitor = NetworkMonitor(initialOnline: true);

      await queue.enqueue(
        SyncAction(
          id: 'retry-1',
          entityType: SyncEntityType.profile,
          entityKey: 'profile:me',
          operation: SyncOperation.update,
          payload: {'blood_group': 'B+'},
          timestamp: DateTime.utc(2026, 12, 2, 12, 0, 0),
        ),
      );

      final delays = <Duration>[];
      int attempts = 0;

      final worker = SyncWorker(
        queue: queue,
        networkMonitor: monitor,
        useIsolate: false,
        delayFn: (duration) async {
          delays.add(duration);
        },
        executor: (action) async {
          attempts++;
          throw Exception('Simulated network timeout #$attempts');
        },
      );

      await worker.processQueue();

      // 1 initial attempt + 3 retries = 4 total attempts, with delays 2s, 4s, 8s
      expect(attempts, 4);
      expect(delays, const [
        Duration(seconds: 2),
        Duration(seconds: 4),
        Duration(seconds: 8),
      ]);
      expect(worker.currentStatus.state, SyncState.error);
      expect(queue.pendingCount, 1);
      expect(queue.getPending().first.retryCount, 4);
    });
  });

  group('Offline Sync integration tests', () {
    test(
        'go offline -> update profile, add contact, upload doc -> go online -> verifies queued items sync cleanly',
        () async {
      final connectivityController =
          StreamController<List<ConnectivityResult>>.broadcast();
      addTearDown(connectivityController.close);

      final queue = SyncQueue.inMemory();
      await queue.init();
      final monitor = NetworkMonitor(
        initialOnline: false,
        connectivityStream: connectivityController.stream,
        connectivityChecker: () async => [ConnectivityResult.none],
      );

      final adapter = _FakeHttpAdapter()
        ..handler = (options) {
          if (options.path == '/profile/contacts' && options.method == 'POST') {
            return ResponseBody.fromString(
              jsonEncode({
                'id': 'srv-contact-1',
                'name': 'Priya',
                'relation': 'Sister',
                'phone': '+919888877777',
              }),
              201,
              headers: {
                Headers.contentTypeHeader: [Headers.jsonContentType],
              },
            );
          }
          if (options.path == '/documents/upload' && options.method == 'POST') {
            return ResponseBody.fromString(
              jsonEncode({
                'id': 'srv-doc-1',
                'file_name': 'rx.png',
                'file_type': 'prescription',
                'mime_type': 'image/png',
                'file_size_bytes': 4,
              }),
              201,
              headers: {
                Headers.contentTypeHeader: [Headers.jsonContentType],
              },
            );
          }
          return ResponseBody.fromString(
            jsonEncode({'id': 'p1', 'user_id': 'u1', 'blood_group': 'A+'}),
            200,
            headers: {
              Headers.contentTypeHeader: [Headers.jsonContentType],
            },
          );
        };

      final dio = Dio(BaseOptions(baseUrl: 'https://api.test'))
        ..httpClientAdapter = adapter;
      final apiClient = _FakeApiClient(dio);

      final profileRepo = ProfileRepository(
        apiClient,
        syncQueue: queue,
        networkMonitor: monitor,
      );
      final documentRepo = DocumentRepository(
        apiClient,
        syncQueue: queue,
        networkMonitor: monitor,
      );

      final worker = SyncWorker(
        queue: queue,
        networkMonitor: monitor,
        executor: (action) => syncActionWithApiClient(apiClient, action),
        useIsolate: false,
      );
      await worker.start();
      addTearDown(worker.dispose);

      // Step 1: Perform mutations while offline -> zero HTTP calls, 3 queued items
      final updatedProfile = await profileRepo.updateProfile({
        'blood_group': 'A+',
        'allergies': ['Peanuts'],
      });
      expect(updatedProfile.bloodGroup, 'A+');

      final addedContact = await profileRepo.addContact(
        const EmergencyContact(
          name: 'Priya',
          relation: 'Sister',
          phone: '+919888877777',
        ),
      );
      expect(addedContact.name, 'Priya');

      final uploadedDoc = await documentRepo.uploadDocument(
        fileName: 'rx.png',
        fileType: 'prescription',
        mimeType: 'image/png',
        fileBytes: Uint8List.fromList([10, 20, 30, 40]),
      );
      expect(uploadedDoc.fileName, 'rx.png');

      expect(adapter.recordedRequests, isEmpty);
      expect(queue.pendingCount, 3);

      // Step 2: Transition online via connectivity stream -> auto-triggers SyncWorker
      connectivityController.add([ConnectivityResult.wifi]);
      await Future<void>.delayed(const Duration(milliseconds: 50));

      expect(queue.pendingCount, 0);
      expect(worker.currentStatus.state, SyncState.synced);
      expect(
        adapter.recordedRequests.map((r) => '${r.method} ${r.path}').toList(),
        [
          'PUT /profile/me',
          'POST /profile/contacts',
          'POST /documents/upload',
        ],
      );
    });

    test('applies Last-Write-Wins conflict resolution locally and against server',
        () async {
      final queue = SyncQueue.inMemory();
      await queue.init();
      final monitor = NetworkMonitor(initialOnline: true);

      final olderTs = DateTime.utc(2026, 12, 2, 10, 0, 0);
      final newerTs = DateTime.utc(2026, 12, 2, 10, 5, 0);
      final serverNewerTs = DateTime.utc(2026, 12, 2, 10, 10, 0);

      // 1) Enqueue newer profile update first, then an older stale profile update
      await queue.enqueue(
        SyncAction(
          id: 'p-new',
          entityType: SyncEntityType.profile,
          entityKey: 'profile:me',
          operation: SyncOperation.update,
          payload: {'blood_group': 'O-'},
          timestamp: newerTs,
        ),
      );
      await queue.enqueue(
        SyncAction(
          id: 'p-stale',
          entityType: SyncEntityType.profile,
          entityKey: 'profile:me',
          operation: SyncOperation.update,
          payload: {'blood_group': 'B-'},
          timestamp: olderTs,
        ),
      );

      // LWW keeps newer write ('O-') and discards older write ('B-')
      expect(queue.pendingCount, 1);
      expect(queue.getPending().first.payload['blood_group'], 'O-');

      // 2) Server reconciliation check: server already has a newer updated_at
      final serverDecision = ConflictResolution.resolveLastWriteWins(
        localTimestamp: newerTs,
        serverUpdatedAt: serverNewerTs,
      );
      expect(serverDecision, ConflictDecision.keepServer);

      // Local newer than server applies local
      final localWinsDecision = ConflictResolution.resolveLastWriteWins(
        localTimestamp: serverNewerTs.add(const Duration(minutes: 1)),
        serverUpdatedAt: serverNewerTs,
      );
      expect(localWinsDecision, ConflictDecision.applyLocal);

      // Verify SyncWorker resolves against server timestamp and marks stale queue item done
      final worker = SyncWorker(
        queue: queue,
        networkMonitor: monitor,
        useIsolate: false,
        executor: (action) async => serverNewerTs,
      );
      await worker.processQueue();
      expect(queue.pendingCount, 0);
      expect(worker.currentStatus.state, SyncState.synced);
    });
  });

  group('SyncStatusBadge widget test', () {
    testWidgets('shows Offline with pending count and transitions to Synced',
        (tester) async {
      final queue = SyncQueue.inMemory();
      await queue.init();
      await queue.enqueue(
        SyncAction(
          id: 'w-1',
          entityType: SyncEntityType.profile,
          entityKey: 'profile:me',
          operation: SyncOperation.update,
          payload: {'full_name': 'Kiran'},
        ),
      );

      final monitor = NetworkMonitor(
        initialOnline: false,
        connectivityStream: const Stream.empty(),
        connectivityChecker: () async => [ConnectivityResult.none],
      );
      final worker = SyncWorker(
        queue: queue,
        networkMonitor: monitor,
        useIsolate: false,
        executor: (_) async => null,
      );
      await worker.start();
      addTearDown(worker.dispose);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            syncQueueProvider.overrideWithValue(queue),
            networkMonitorProvider.overrideWithValue(monitor),
            syncWorkerProvider.overrideWithValue(worker),
          ],
          child: const MaterialApp(
            home: Scaffold(
              body: Center(child: SyncStatusBadge()),
            ),
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));

      expect(find.text('Offline'), findsOneWidget);
      expect(find.text('1'), findsOneWidget);

      monitor.setOnline(true);
      await worker.processQueue();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));

      expect(find.text('Synced'), findsOneWidget);
      expect(find.text('1'), findsNothing);
    });
  });
}

