import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:golden_hour/core/network/api_client.dart';
import 'package:golden_hour/core/services/secure_storage_service.dart';
import 'package:golden_hour/features/timeline/data/timeline_models.dart';
import 'package:golden_hour/features/timeline/data/timeline_repository.dart';
import 'package:golden_hour/features/timeline/presentation/timeline_screen.dart';

class _FakeTimelineRepository extends TimelineRepository {
  final List<TimelineEvent> events;

  _FakeTimelineRepository(this.events)
      : super(ApiClient(storageService: SecureStorageService()));

  @override
  Future<TimelinePage> fetchTimeline({
    int page = 1,
    int perPage = 20,
    TimelineEventType? eventType,
  }) async {
    final filtered = eventType == null
        ? events
        : events.where((e) => e.eventType == eventType).toList();
    return TimelinePage(
      items: filtered,
      total: filtered.length,
      page: page,
      perPage: perPage,
      hasMore: false,
    );
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final now = DateTime.now().toUtc();
  final sampleEvents = [
    TimelineEvent(
      id: 'ev-med',
      eventType: TimelineEventType.medicationChange,
      title: 'Medication Schedule: Metformin',
      description: 'Dosage: 500mg • Times: 08:00',
      timestamp: now,
      metadata: const {'medication_name': 'Metformin', 'dosage': '500mg'},
    ),
    TimelineEvent(
      id: 'ev-sos',
      eventType: TimelineEventType.sosTrigger,
      title: 'SOS Panic Alert (Active)',
      description: 'Emergency contacts alerted',
      timestamp: now.subtract(const Duration(minutes: 20)),
      metadata: const {'battery_percent': 48},
    ),
    TimelineEvent(
      id: 'ev-scan',
      eventType: TimelineEventType.qrScan,
      title: 'Emergency QR Scanned',
      description: 'Scanned by Dr. Nair • Koramangala',
      timestamp: now.subtract(const Duration(hours: 1)),
      metadata: const {'responder_hospital': 'Apollo Hospital'},
    ),
    TimelineEvent(
      id: 'ev-doc',
      eventType: TimelineEventType.documentUpload,
      title: 'Document Uploaded: blood_panel.pdf',
      description: 'Category: Lab Report',
      timestamp: now.subtract(const Duration(days: 1)),
      metadata: const {'mime_type': 'application/pdf'},
    ),
    TimelineEvent(
      id: 'ev-prof',
      eventType: TimelineEventType.profileUpdate,
      title: 'Emergency Profile Updated',
      description: 'Blood group: O+ • Wizard completed',
      timestamp: now.subtract(const Duration(days: 2)),
      metadata: const {'blood_group': 'O+'},
    ),
  ];

  group('Phase 14 Widget Tests — Incident & Safety Timeline', () {
    testWidgets(
        'timeline screen renders events with distinct icons and tap-to-expand details',
        (tester) async {
      final repo = _FakeTimelineRepository(sampleEvents);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [timelineRepositoryProvider.overrideWithValue(repo)],
          child: const MaterialApp(home: TimelineScreen()),
        ),
      );
      await tester.pumpAndSettle();

      // Verify all visible event icons and date headers
      expect(find.text('Today'), findsOneWidget);
      expect(find.text('💊'), findsOneWidget);
      expect(find.text('🚨'), findsOneWidget);
      expect(find.text('📱'), findsOneWidget);
      expect(find.text('Medication Schedule: Metformin'), findsOneWidget);
      expect(find.text('SOS Panic Alert (Active)'), findsOneWidget);
      expect(find.text('Emergency QR Scanned'), findsOneWidget);

      // Tap QR Scan event to expand metadata details
      expect(find.text('responder hospital: Apollo Hospital'), findsNothing);
      await tester.tap(find.byKey(const Key('timeline_event_ev-scan')));
      await tester.pumpAndSettle();
      expect(find.text('responder hospital: Apollo Hospital'), findsOneWidget);

      // Scroll down to verify remaining events & emoji icons
      await tester.drag(find.byType(ListView), const Offset(0, -300));
      await tester.pumpAndSettle();
      expect(find.text('📄'), findsOneWidget);
      expect(find.text('🩺'), findsOneWidget);
    });

    testWidgets('filter chips filter timeline events by event type',
        (tester) async {
      final repo = _FakeTimelineRepository(sampleEvents);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [timelineRepositoryProvider.overrideWithValue(repo)],
          child: const MaterialApp(home: TimelineScreen()),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('timeline_filter_QR_SCAN')));
      await tester.pumpAndSettle();

      expect(find.text('Emergency QR Scanned'), findsOneWidget);
      expect(find.text('SOS Panic Alert (Active)'), findsNothing);
      expect(find.text('Medication Schedule: Metformin'), findsNothing);

      // Tap 'All' chip restores full list
      await tester.tap(find.byKey(const Key('timeline_filter_all')));
      await tester.pumpAndSettle();
      expect(find.text('Medication Schedule: Metformin'), findsOneWidget);
      expect(find.text('Emergency QR Scanned'), findsOneWidget);
    });
  });
}
