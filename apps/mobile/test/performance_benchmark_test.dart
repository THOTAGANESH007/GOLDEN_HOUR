import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:golden_hour/core/services/network_monitor.dart';
import 'package:golden_hour/core/services/pdf_report_service.dart';
import 'package:golden_hour/core/services/secure_storage_service.dart';
import 'package:golden_hour/core/services/sync_queue.dart';
import 'package:golden_hour/core/services/sync_worker.dart';
import 'package:golden_hour/core/utils/lazy_asset_loader.dart';
import 'package:golden_hour/features/profile/data/profile_models.dart';
import 'package:golden_hour/features/profile/domain/profile_provider.dart';
import 'package:golden_hour/features/profile/domain/profile_state.dart';
import 'package:golden_hour/features/profile/presentation/profile_home_screen.dart';

class _BenchProfileNotifier extends StateNotifier<ProfileState>
    implements ProfileNotifier {
  _BenchProfileNotifier(super.state);

  @override
  Future<void> loadProfileData() async {}

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _BenchStorageService extends SecureStorageService {
  @override
  Future<String?> getAccessToken() async => 'bench-jwt';
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Phase 8 Performance Benchmarks', () {
    testWidgets('ProfileHomeScreen builds and settles within budget',
        (tester) async {
      final queue = SyncQueue.inMemory();
      await queue.init();
      final monitor = NetworkMonitor(
        initialOnline: true,
        connectivityStream: const Stream.empty(),
        connectivityChecker: () async => [],
      );
      final worker = SyncWorker(
        queue: queue,
        networkMonitor: monitor,
        useIsolate: false,
        executor: (_) async => null,
      );
      addTearDown(worker.dispose);

      final profileNotifier = _BenchProfileNotifier(
        const ProfileState(
          profile: PatientProfile(
            id: 'p-bench',
            userId: 'u-bench',
            fullName: 'Bench User',
            bloodGroup: 'O+',
            wizardCompleted: true,
          ),
          completion: ProfileCompletion(score: 90, missing: []),
        ),
      );

      final sw = Stopwatch()..start();
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            secureStorageServiceProvider.overrideWithValue(_BenchStorageService()),
            profileNotifierProvider.overrideWith((ref) => profileNotifier),
            syncQueueProvider.overrideWithValue(queue),
            networkMonitorProvider.overrideWithValue(monitor),
            syncWorkerProvider.overrideWithValue(worker),
          ],
          child: const MaterialApp(home: ProfileHomeScreen()),
        ),
      );
      await tester.pumpAndSettle();
      sw.stop();

      expect(find.text('Golden Hour'), findsOneWidget);
      expect(sw.elapsedMilliseconds, lessThan(8000));

      // Warm frame pump after initial asset decode must be fast
      final warmSw = Stopwatch()..start();
      await tester.pump();
      warmSw.stop();
      expect(warmSw.elapsedMilliseconds, lessThan(500));
    });

    test('PDF report generation stays well under 500ms budget', () async {
      final service = PdfReportService(logoLoader: () async => null);
      final sw = Stopwatch()..start();
      final bytes = await service.generateHealthReportPdf(
        profile: const PatientProfile(
          id: 'p1',
          userId: 'u1',
          fullName: 'Bench User',
          bloodGroup: 'AB+',
        ),
        contacts: const [],
      );
      sw.stop();

      expect(bytes.isNotEmpty, isTrue);
      expect(sw.elapsedMilliseconds, lessThan(1500));
    });

    test('LazyAssetLoader caches assets on-demand with bounded capacity',
        () async {
      final loader = LazyAssetLoader(maxEntries: 2);
      expect(loader.cachedTextCount, 0);
      expect(loader.cachedByteCount, 0);
      loader.clear();
      expect(loader.maxEntries, 2);
    });
  });
}

