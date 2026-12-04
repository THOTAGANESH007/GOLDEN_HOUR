import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:golden_hour/core/network/api_client.dart';
import 'package:golden_hour/core/services/secure_storage_service.dart';
import 'package:golden_hour/features/sos/data/sos_repository.dart';
import 'package:golden_hour/features/sos/domain/sos_provider.dart';
import 'package:golden_hour/features/sos/presentation/sos_active_screen.dart';
import 'package:golden_hour/features/sos/presentation/sos_button_widget.dart';

class _FakeSosHttpAdapter implements HttpClientAdapter {
  final List<String> calls = [];
  String lastStatus = 'active';

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    calls.add('${options.method} ${options.path}');
    if (options.path == '/sos/trigger') {
      lastStatus = 'active';
      return ResponseBody.fromString(
        jsonEncode({
          'id': 'sos-evt-1',
          'user_id': 'u-1',
          'lat': 12.9716,
          'lon': 77.5946,
          'battery_percent': 80,
          'maps_url': 'https://maps.google.com/?q=12.971600,77.594600',
          'status': 'active',
          'triggered_at': DateTime.now().toUtc().toIso8601String(),
          'grace_seconds_remaining': 10,
          'notified_contacts': 2,
        }),
        201,
        headers: {
          Headers.contentTypeHeader: [Headers.jsonContentType],
        },
      );
    }
    if (options.path == '/sos/cancel') {
      lastStatus = 'cancelled';
      return ResponseBody.fromString(
        jsonEncode({
          'id': 'sos-evt-1',
          'user_id': 'u-1',
          'lat': 12.9716,
          'lon': 77.5946,
          'status': 'cancelled',
          'triggered_at': DateTime.now().toUtc().toIso8601String(),
          'resolved_at': DateTime.now().toUtc().toIso8601String(),
          'grace_seconds_remaining': 0,
          'notified_contacts': 2,
        }),
        200,
        headers: {
          Headers.contentTypeHeader: [Headers.jsonContentType],
        },
      );
    }
    return ResponseBody.fromString(
      'null',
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

class _FakeAlarmController implements SosAlarmController {
  bool playing = false;
  int startCount = 0;
  int stopCount = 0;

  @override
  Future<void> startAlarm() async {
    playing = true;
    startCount++;
  }

  @override
  Future<void> stopAlarm() async {
    playing = false;
    stopCount++;
  }

  @override
  void dispose() {
    playing = false;
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  SosNotifier buildNotifier(_FakeSosHttpAdapter adapter, _FakeAlarmController alarm) {
    final dio = Dio(BaseOptions(baseUrl: 'https://api.test'))
      ..httpClientAdapter = adapter;
    final repo = SosRepository(_FakeApiClient(dio));
    return SosNotifier(
      repo: repo,
      locationFetcher: () async => (lat: 12.9716, lon: 77.5946),
      alarmController: alarm,
    );
  }

  group('Phase 9 SOS Panic Button Widget & Integration Tests', () {
    testWidgets(
        'short tap does not trigger SOS, while continuous 3s hold shows countdown and activates SOS',
        (tester) async {
      final adapter = _FakeSosHttpAdapter();
      final alarm = _FakeAlarmController();
      final notifier = buildNotifier(adapter, alarm);
      bool navigatedToActive = false;

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sosNotifierProvider.overrideWith((ref) => notifier),
          ],
          child: MaterialApp(
            home: Scaffold(
              floatingActionButton: SosButtonWidget(
                onActivated: () => navigatedToActive = true,
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final btn = find.byKey(const Key('sos_panic_button'));
      expect(btn, findsOneWidget);

      // 1) Short tap does nothing except guide the user
      await tester.tap(btn);
      await tester.pump();
      expect(adapter.calls, isEmpty);
      expect(navigatedToActive, isFalse);
      expect(
        find.text('Hold SOS button for 3 seconds to activate emergency alert'),
        findsOneWidget,
      );

      // Dismiss snackbar before testing 3s hold
      await tester.pump(const Duration(seconds: 3));

      // 2) Continuous 3-second hold activates countdown overlay then triggers SOS
      final gesture = await tester.startGesture(tester.getCenter(btn));
      await tester.pump(const Duration(seconds: 1));
      expect(find.byKey(const Key('sos_countdown_overlay')), findsOneWidget);
      expect(adapter.calls, isEmpty);

      await tester.pump(const Duration(seconds: 2, milliseconds: 200));
      await gesture.up();
      await tester.pump();

      expect(adapter.calls, ['POST /sos/trigger']);
      expect(alarm.startCount, 1);
      expect(navigatedToActive, isTrue);
    });

    testWidgets('cancel button stops SOS within grace window', (tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      final adapter = _FakeSosHttpAdapter();
      final alarm = _FakeAlarmController();
      final notifier = buildNotifier(adapter, alarm);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sosNotifierProvider.overrideWith((ref) => notifier),
          ],
          child: const MaterialApp(home: SosActiveScreen()),
        ),
      );
      await tester.runAsync(() => notifier.triggerSos());
      await tester.pump();

      expect(find.text('Emergency Contacts Notified'), findsOneWidget);
      expect(find.text('GPS: 12.9716, 77.5946'), findsOneWidget);
      expect(find.textContaining('Cancel SOS'), findsOneWidget);

      await tester.tap(find.byKey(const Key('sos_cancel_button')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(adapter.calls, ['POST /sos/trigger', 'POST /sos/cancel']);
      expect(alarm.stopCount, 1);
      expect(find.text('SOS Cancelled (False Alarm)'), findsOneWidget);
    });

    testWidgets(
        'integration flow: hold SOS button -> navigate to SosActiveScreen -> notify -> cancel within grace period',
        (tester) async {
      final adapter = _FakeSosHttpAdapter();
      final alarm = _FakeAlarmController();
      final notifier = buildNotifier(adapter, alarm);

      final router = GoRouter(
        initialLocation: '/home',
        routes: [
          GoRoute(
            path: '/home',
            builder: (context, state) => const Scaffold(
              floatingActionButton: SosButtonWidget(),
            ),
          ),
          GoRoute(
            path: '/sos-active',
            builder: (context, state) => const SosActiveScreen(),
          ),
        ],
      );
      addTearDown(router.dispose);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sosNotifierProvider.overrideWith((ref) => notifier),
          ],
          child: MaterialApp.router(routerConfig: router),
        ),
      );
      await tester.pumpAndSettle();

      // Trigger via 3s hold on home button
      final btn = find.byKey(const Key('sos_panic_button'));
      final gesture = await tester.startGesture(tester.getCenter(btn));
      await tester.pump(const Duration(seconds: 3, milliseconds: 200));
      await gesture.up();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      // Verify SosActiveScreen opened & contacts notified
      expect(find.text('SOS EMERGENCY ACTIVE'), findsOneWidget);
      expect(find.text('Emergency Contacts Notified'), findsOneWidget);
      expect(adapter.calls, ['POST /sos/trigger']);

      // Cancel SOS within 10s grace window
      await tester.tap(find.byKey(const Key('sos_cancel_button')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(adapter.calls, ['POST /sos/trigger', 'POST /sos/cancel']);
      expect(alarm.playing, isFalse);
    });
  });
}

