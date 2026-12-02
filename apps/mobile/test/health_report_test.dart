import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:pdf/pdf.dart';
import 'package:golden_hour/core/services/network_monitor.dart';
import 'package:golden_hour/core/services/pdf_report_service.dart';
import 'package:golden_hour/core/services/secure_storage_service.dart';
import 'package:golden_hour/core/services/sync_queue.dart';
import 'package:golden_hour/core/services/sync_worker.dart';
import 'package:golden_hour/features/profile/data/profile_models.dart';
import 'package:golden_hour/features/profile/domain/profile_provider.dart';
import 'package:golden_hour/features/profile/domain/profile_state.dart';
import 'package:golden_hour/features/profile/presentation/health_report_screen.dart';
import 'package:golden_hour/features/profile/presentation/profile_home_screen.dart';
import 'package:share_plus/share_plus.dart';

class _TestProfileNotifier extends StateNotifier<ProfileState>
    implements ProfileNotifier {
  _TestProfileNotifier(super.state);

  @override
  Future<void> loadProfileData() async {}

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _TestStorageService extends SecureStorageService {
  @override
  Future<String?> getAccessToken() async => 'test-jwt';

  @override
  Future<String?> getUserId() async => 'user-pdf-1';
}

PatientProfile _sampleProfile() {
  return const PatientProfile(
    id: 'prof-101',
    userId: 'user-pdf-1',
    qrUid: 'gh-pdf-99',
    fullName: 'Vikram Malhotra',
    dateOfBirth: '1988-04-12',
    gender: 'Male',
    bloodGroup: 'O+',
    allergies: ['Penicillin', 'Peanuts'],
    chronicConditions: ['Type 2 Diabetes', 'Hypertension'],
    medications: [
      MedicationItem(
        name: 'Metformin',
        dosage: '500mg',
        frequency: 'Twice daily',
      ),
    ],
    pastSurgeries: ['Appendectomy (2015)'],
    implants: ['Cardiac Stent'],
    isOrganDonor: true,
    doctorName: 'Dr. Kavita Rao',
    doctorPhone: '+919845012345',
    wizardCompleted: true,
  );
}

List<EmergencyContact> _sampleContacts() {
  return const [
    EmergencyContact(
      id: 'c-1',
      name: 'Ananya Malhotra',
      relation: 'Spouse',
      phone: '+919876543210',
      whatsappEnabled: true,
      notifyOnScan: true,
    ),
    EmergencyContact(
      id: 'c-2',
      name: 'Rohan Malhotra',
      relation: 'Brother',
      phone: '+919811122233',
      whatsappEnabled: false,
      notifyOnScan: true,
    ),
  ];
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('PdfReportService Unit Tests', () {
    test(
        'generates PDF containing all required sections, branding logo, timestamp, disclaimer, and user data',
        () async {
      // Minimal valid 1x1 PNG bytes so MemoryImage exercises logo rendering in unit tests
      final tinyPng = base64Decode(
        'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mP8z8BQDwAEhQGAhKmMIQAAAABJRU5ErkJggg==',
      );
      final service = PdfReportService(
        logoLoader: () async => tinyPng,
      );

      final pdfBytes = await service.generateHealthReportPdf(
        profile: _sampleProfile(),
        contacts: _sampleContacts(),
        generatedAt: DateTime.utc(2026, 12, 2, 18, 30),
        compress: false,
      );

      final rawPdf = latin1.decode(pdfBytes);

      // Valid PDF signature & embedded image XObject
      expect(rawPdf.startsWith('%PDF-'), isTrue);
      expect(rawPdf, contains('/Subtype/Image'));

      // dart_pdf emits each word as [(word)]TJ; extract and join to inspect full copy
      final extractedText = RegExp(r'\[\((.*?)\)\]TJ')
          .allMatches(rawPdf)
          .map((m) => m.group(1)!.replaceAll(r'\(', '(').replaceAll(r'\)', ')'))
          .join(' ');

      // Branding, headers & all required sections
      expect(extractedText, contains('GOLDEN HOUR - EMERGENCY HEALTH REPORT'));
      expect(extractedText, contains('PATIENT IDENTITY'));
      expect(extractedText, contains('BLOOD GROUP'));
      expect(extractedText, contains('ALLERGIES & CRITICAL ALERTS'));
      expect(extractedText, contains('CHRONIC CONDITIONS & MEDICAL HISTORY'));
      expect(extractedText, contains('CURRENT MEDICATIONS'));
      expect(extractedText, contains('EMERGENCY CONTACTS'));

      // User-specific data
      expect(extractedText, contains('Vikram Malhotra'));
      expect(extractedText, contains('gh-pdf-99'));
      expect(extractedText, contains('O+'));
      expect(extractedText, contains('Penicillin'));
      expect(extractedText, contains('Type 2 Diabetes'));
      expect(extractedText, contains('Metformin'));
      expect(extractedText, contains('500mg'));
      expect(extractedText, contains('Ananya Malhotra'));
      expect(extractedText, contains('+919876543210'));

      // Generation timestamp and legal/clinical disclaimer footer
      expect(extractedText, contains('2026-12-02 18:30 UTC'));
      expect(extractedText, contains('MEDICAL & LEGAL DISCLAIMER'));
    });

    test('compressed PDF file size is strictly under 5 MB limit', () async {
      final service = PdfReportService(logoLoader: () async => null);
      final pdfBytes = await service.generateHealthReportPdf(
        profile: _sampleProfile(),
        contacts: _sampleContacts(),
      );

      expect(pdfBytes.length, greaterThan(500));
      expect(pdfBytes.length, lessThan(PdfReportService.maxFileSizeBytes));
    });
  });

  group('Phase 5 Widget & Integration Tests', () {
    testWidgets('Export Report button on ProfileHomeScreen triggers navigation to HealthReportScreen',
        (tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(() => tester.view.resetPhysicalSize());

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

      final profileNotifier = _TestProfileNotifier(
        ProfileState(
          profile: _sampleProfile(),
          contacts: _sampleContacts(),
          completion: const ProfileCompletion(score: 100, missing: []),
        ),
      );
      final pdfService = PdfReportService(logoLoader: () async => null);

      final router = GoRouter(
        initialLocation: '/home',
        routes: [
          GoRoute(
            path: '/home',
            builder: (context, state) => const ProfileHomeScreen(),
          ),
          GoRoute(
            path: '/profile/health-report',
            builder: (context, state) => HealthReportScreen(
              previewBuilder: (context, buildPdf) {
                return FutureBuilder<Uint8List>(
                  future: buildPdf.call(
                    // Trigger PDF byte generation cleanly in widget test
                    // using standard A4 dimensions
                    PdfPageFormat.a4,
                  ),
                  builder: (context, snap) {
                    if (!snap.hasData) {
                      return const Center(child: CircularProgressIndicator());
                    }
                    return Center(
                      child: Text(
                        'PDF Ready (${snap.data!.length} bytes)',
                        key: const Key('pdf_ready_label'),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      );
      addTearDown(router.dispose);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            secureStorageServiceProvider.overrideWithValue(_TestStorageService()),
            profileNotifierProvider.overrideWith((ref) => profileNotifier),
            pdfReportServiceProvider.overrideWithValue(pdfService),
            syncQueueProvider.overrideWithValue(queue),
            networkMonitorProvider.overrideWithValue(monitor),
            syncWorkerProvider.overrideWithValue(worker),
          ],
          child: MaterialApp.router(routerConfig: router),
        ),
      );
      await tester.pumpAndSettle();

      final exportBtn = find.text('Export Report');
      expect(exportBtn, findsOneWidget);
      await tester.scrollUntilVisible(
        exportBtn,
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(exportBtn);
      await tester.pumpAndSettle();

      expect(find.text('Health Report (PDF)'), findsOneWidget);
      expect(find.byKey(const Key('pdf_ready_label')), findsOneWidget);
    });

    testWidgets(
        'Integration flow: generate PDF -> preview -> save to cache -> share via share_plus',
        (tester) async {
      final tempDir = Directory.systemTemp.createTempSync('gh_pdf_cache_');
      addTearDown(() {
        if (tempDir.existsSync()) {
          tempDir.deleteSync(recursive: true);
        }
      });

      final sharedFiles = <XFile>[];
      String? sharedSubject;

      final pdfService = PdfReportService(
        cacheDirProvider: () async => tempDir,
        logoLoader: () async => null,
        shareFn: (files, {subject, text}) async {
          sharedFiles.addAll(files);
          sharedSubject = subject;
        },
      );

      final profileNotifier = _TestProfileNotifier(
        ProfileState(
          profile: _sampleProfile(),
          contacts: _sampleContacts(),
        ),
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            profileNotifierProvider.overrideWith((ref) => profileNotifier),
            pdfReportServiceProvider.overrideWithValue(pdfService),
          ],
          child: MaterialApp(
            home: HealthReportScreen(
              previewBuilder: (context, buildPdf) {
                return FutureBuilder<Uint8List>(
                  future: buildPdf(
                    // Trigger live preview build
                    PdfPageFormat.a4,
                  ),
                  builder: (context, snapshot) {
                    if (!snapshot.hasData) {
                      return const Center(child: CircularProgressIndicator());
                    }
                    return Center(
                      child: Text(
                        'Preview Ready: ${snapshot.data!.length} bytes',
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.textContaining('Preview Ready:'), findsOneWidget);

      // Tap Share / Email action
      await tester.tap(find.text('Share / Email'));
      await tester.pumpAndSettle();

      expect(sharedFiles.length, 1);
      expect(sharedSubject, 'Golden Hour Emergency Health Report');
      expect(sharedFiles.first.mimeType, 'application/pdf');

      final cachedFile = File(sharedFiles.first.path);
      expect(cachedFile.existsSync(), isTrue);
      expect(cachedFile.parent.path, tempDir.path);
      expect(cachedFile.lengthSync(), lessThan(PdfReportService.maxFileSizeBytes));
    });
  });
}
