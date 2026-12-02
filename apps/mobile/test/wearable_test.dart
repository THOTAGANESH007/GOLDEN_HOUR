import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:golden_hour/core/services/wearable_service.dart';
import 'package:golden_hour/features/wearable/domain/wearable_provider.dart';
import 'package:golden_hour/features/wearable/presentation/wearable_watch_screen.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:wear/wear.dart';

class _FakeWearableService extends WearableService {
  _FakeWearableService() : super(dio: Dio());

  bool registerCalled = false;
  bool sosCalled = false;
  String? lastSosSource;

  @override
  Future<WearShape> detectWatchShape() async => WearShape.round;

  @override
  Future<bool> isAmbientMode() async => false;

  @override
  Future<List<WearableDeviceModel>> fetchDevices() async => [
        WearableDeviceModel(
          id: 'dev-1',
          userId: 'user-1',
          token: 'wear-token-1',
          platform: 'wear_os',
          deviceName: 'Pixel Watch 3',
          isActive: true,
          registeredAt: DateTime(2026, 12, 2),
          lastSeenAt: DateTime(2026, 12, 2),
        ),
      ];

  @override
  Future<WearableProfileSummary> fetchProfileSummary() async =>
      const WearableProfileSummary(
        qrUid: 'WEAR1234',
        qrUrl: 'https://goldenhr.ganeshthota656.workers.dev/p/WEAR1234',
        qrIsActive: true,
        fullName: 'Ananya Sharma',
        bloodGroup: 'O+',
        allergies: ['Penicillin'],
        primaryContactName: 'Rohan Sharma',
        primaryContactPhone: '+919811122233',
      );

  @override
  Future<WearableDeviceModel> registerDevice({
    required String token,
    String platform = 'wear_os',
    String? deviceName,
  }) async {
    registerCalled = true;
    return WearableDeviceModel(
      id: 'dev-2',
      userId: 'user-1',
      token: token,
      platform: platform,
      deviceName: deviceName ?? 'Galaxy Watch 6',
      isActive: true,
      registeredAt: DateTime(2026, 12, 2),
      lastSeenAt: DateTime(2026, 12, 2),
    );
  }

  @override
  Future<WearableSosResult> triggerSos({
    String? deviceId,
    double? latitude,
    double? longitude,
    String triggerSource = 'hardware_button',
  }) async {
    sosCalled = true;
    lastSosSource = triggerSource;
    return WearableSosResult(
      status: 'sos_triggered',
      scanEventId: 'scan-1',
      qrUid: 'WEAR1234',
      notifiedContacts: 2,
      wearableSyncSent: 1,
      triggeredAt: DateTime(2026, 12, 2),
    );
  }
}

void main() {
  group('WearableService Unit Tests', () {
    test('detects hardware SOS button press events cleanly', () {
      final service = WearableService(dio: Dio());
      const downEvent = KeyDownEvent(
        physicalKey: PhysicalKeyboardKey.gameButtonA,
        logicalKey: LogicalKeyboardKey.gameButtonA,
        timeStamp: Duration.zero,
      );
      const upEvent = KeyUpEvent(
        physicalKey: PhysicalKeyboardKey.gameButtonA,
        logicalKey: LogicalKeyboardKey.gameButtonA,
        timeStamp: Duration.zero,
      );
      const unrelatedEvent = KeyDownEvent(
        physicalKey: PhysicalKeyboardKey.keyA,
        logicalKey: LogicalKeyboardKey.keyA,
        timeStamp: Duration.zero,
      );

      expect(service.isHardwareSosKey(downEvent), isTrue);
      expect(service.isHardwareSosKey(upEvent), isFalse);
      expect(service.isHardwareSosKey(unrelatedEvent), isFalse);
    });

    test('WearableProfileSummary deserializes minimal payload', () {
      final summary = WearableProfileSummary.fromJson({
        'qr_uid': 'AB12CD34',
        'qr_url': 'https://goldenhr.ganeshthota656.workers.dev/p/AB12CD34',
        'qr_is_active': true,
        'blood_group': 'B+',
        'allergies': ['Sulfa'],
        'primary_contact_name': 'Kiran',
        'primary_contact_phone': '+919999900000',
      });

      expect(summary.qrUid, 'AB12CD34');
      expect(summary.bloodGroup, 'B+');
      expect(summary.allergies, ['Sulfa']);
      expect(summary.primaryContactPhone, '+919999900000');
    });
  });

  group('WearableWatchScreen Widget Tests', () {
    testWidgets('renders connected status, minimal QR + blood group, and triggers SOS',
        (tester) async {
      final fakeService = _FakeWearableService();

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            wearableServiceProvider.overrideWithValue(fakeService),
          ],
          child: const MaterialApp(
            home: WearableWatchScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Watch Connected (1 active)'), findsOneWidget);
      expect(find.text('BLOOD: O+'), findsOneWidget);
      expect(find.byType(QrImageView), findsOneWidget);
      expect(find.text('Pixel Watch 3'), findsOneWidget);

      await tester.tap(find.text('SOS ALERT'));
      await tester.pumpAndSettle();

      expect(fakeService.sosCalled, isTrue);
      expect(fakeService.lastSosSource, 'watch_button');
      expect(
        find.text('Wearable SOS sent to 2 emergency contact(s).'),
        findsOneWidget,
      );
    });

    testWidgets('WearableNotifier registers device and transitions to connected',
        (tester) async {
      final fakeService = _FakeWearableService();
      final notifier = WearableNotifier(fakeService);

      expect(notifier.state.connectionStatus,
          WearableConnectionStatus.disconnected);

      final ok = await notifier.registerWatch(
        token: 'wear-token-xyz',
        deviceName: 'Galaxy Watch 6',
      );

      expect(ok, isTrue);
      expect(fakeService.registerCalled, isTrue);
      expect(
          notifier.state.connectionStatus, WearableConnectionStatus.connected);
      expect(notifier.state.devices.first.deviceName, 'Galaxy Watch 6');
    });
  });
}

