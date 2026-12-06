import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:golden_hour/features/nfc/data/nfc_service.dart';
import 'package:golden_hour/features/nfc/presentation/nfc_read_screen.dart';
import 'package:golden_hour/features/nfc/presentation/nfc_write_screen.dart';
import 'package:golden_hour/features/profile/data/profile_models.dart';
import 'package:golden_hour/features/profile/domain/profile_provider.dart';
import 'package:golden_hour/features/profile/domain/profile_state.dart';
import 'package:golden_hour/features/qr/domain/qr_provider.dart';
import 'package:golden_hour/features/qr/domain/qr_state.dart';
import 'package:golden_hour/features/qr/presentation/qr_display_screen.dart';
import 'package:nfc_manager/ndef_record.dart';
import 'package:nfc_manager/nfc_manager.dart';

class _InMemoryNfcAdapter implements NfcAdapter {
  NfcAvailability availability;
  Object? writeError;
  NdefMessage? storedMessage;

  _InMemoryNfcAdapter({
    this.availability = NfcAvailability.enabled,
  });

  @override
  Future<NfcAvailability> checkAvailability() async => availability;

  @override
  Future<void> writeNdef(NdefMessage message) async {
    if (writeError != null) throw writeError!;
    storedMessage = message;
  }

  @override
  Future<NdefMessage?> readNdef() async => storedMessage;

  @override
  Future<void> stopSession() async {}
}

class _StubQRNotifier extends StateNotifier<QRState> implements QRNotifier {
  _StubQRNotifier(super.state);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _StubProfileNotifier extends StateNotifier<ProfileState>
    implements ProfileNotifier {
  _StubProfileNotifier(super.state);

  @override
  Future<void> loadProfileData() async {}

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('NfcService Unit Tests', () {
    test('formats and decodes Well-Known URI NDEF record accurately', () {
      const uid = 'X7K2M9QP';
      final url = NfcService.buildTagUrl(uid);
      expect(url, 'https://goldenhr.pages.dev/p/X7K2M9QP');

      final message = NfcService.createUriNdefMessage(url);
      expect(message.records.length, 1);

      final record = message.records.first;
      expect(record.typeNameFormat, TypeNameFormat.wellKnown);
      expect(record.type, [0x55]); // URI RTD 'U'
      expect(record.payload.first, 0x04); // 'https://' prefix identifier code

      final decodedUrl = NfcService.parseUriFromNdefMessage(message);
      expect(decodedUrl, url);
      expect(NfcService.extractQrUid(decodedUrl!), uid);
    });
  });

  group('NfcWriteScreen & QRDisplayScreen Widget Tests', () {
    testWidgets('write screen handles success dialog and error states',
        (tester) async {
      final adapter = _InMemoryNfcAdapter();
      final service = NfcService(adapter: adapter);
      final qrNotifier = _StubQRNotifier(
        const QRState(
          qrUid: 'UID-NFC-1',
          qrUrl: 'https://goldenhr.pages.dev/p/UID-NFC-1',
        ),
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            nfcServiceProvider.overrideWithValue(service),
            qrNotifierProvider.overrideWith((ref) => qrNotifier),
          ],
          child: const MaterialApp(home: NfcWriteScreen()),
        ),
      );
      await tester.pumpAndSettle();

      // Write success shows confirmation dialog
      await tester.tap(find.byKey(const Key('start_nfc_write_button')));
      await tester.pumpAndSettle();

      expect(find.text('NFC Tag Ready!'), findsOneWidget);
      expect(find.text('https://goldenhr.pages.dev/p/UID-NFC-1'), findsOneWidget);

      await tester.tap(find.text('Done'));
      await tester.pumpAndSettle();

      // Simulate write failure (e.g., read-only tag)
      adapter.writeError = StateError('This NFC tag is read-only.');
      await tester.tap(find.byKey(const Key('start_nfc_write_button')));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('nfc_write_error')), findsOneWidget);
      expect(find.textContaining('read-only'), findsOneWidget);
    });

    testWidgets('write screen shows warning banner when NFC is disabled/unsupported',
        (tester) async {
      final adapter = _InMemoryNfcAdapter(
        availability: NfcAvailability.disabled,
      );
      final service = NfcService(adapter: adapter);
      final qrNotifier = _StubQRNotifier(
        const QRState(
          qrUid: 'UID-NFC-2',
          qrUrl: 'https://goldenhr.pages.dev/p/UID-NFC-2',
        ),
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            nfcServiceProvider.overrideWithValue(service),
            qrNotifierProvider.overrideWith((ref) => qrNotifier),
          ],
          child: const MaterialApp(home: NfcWriteScreen()),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('nfc_unavailable_banner')), findsOneWidget);
      final button = tester.widget<FilledButton>(
        find.byKey(const Key('start_nfc_write_button')),
      );
      expect(button.onPressed, isNull);
    });

    testWidgets(
        'integration flow: Write NFC Tag from QRDisplayScreen -> write -> verify tag URL matches QR UID',
        (tester) async {
      final adapter = _InMemoryNfcAdapter();
      final service = NfcService(adapter: adapter);
      final qrNotifier = _StubQRNotifier(
        const QRState(
          qrUid: 'UID-VERIFY-9',
          qrUrl: 'https://goldenhr.pages.dev/p/UID-VERIFY-9',
        ),
      );
      final profileNotifier = _StubProfileNotifier(
        const ProfileState(
          profile: PatientProfile(
            id: 'p1',
            userId: 'u1',
            qrUid: 'UID-VERIFY-9',
            fullName: 'Riya Sharma',
            bloodGroup: 'A+',
          ),
        ),
      );

      final router = GoRouter(
        initialLocation: '/qr',
        routes: [
          GoRoute(
            path: '/qr',
            builder: (context, state) => const QRDisplayScreen(),
          ),
          GoRoute(
            path: '/nfc/write',
            builder: (context, state) => const NfcWriteScreen(),
          ),
          GoRoute(
            path: '/nfc/read',
            builder: (context, state) => const NfcReadScreen(),
          ),
        ],
      );
      addTearDown(router.dispose);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            nfcServiceProvider.overrideWithValue(service),
            qrNotifierProvider.overrideWith((ref) => qrNotifier),
            profileNotifierProvider.overrideWith((ref) => profileNotifier),
          ],
          child: MaterialApp.router(routerConfig: router),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      final writeNfcBtn = find.text('Write NFC Tag');
      await tester.ensureVisible(writeNfcBtn);
      await tester.tap(writeNfcBtn);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      expect(find.text('Write NFC Emergency Tag'), findsOneWidget);

      await tester.tap(find.byKey(const Key('start_nfc_write_button')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.text('NFC Tag Ready!'), findsOneWidget);

      await tester.tap(find.text('Verify Tag'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.text('Verify NFC Tag'), findsOneWidget);

      await tester.tap(find.byKey(const Key('start_nfc_read_button')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.text('Verified: Matches Your Profile'), findsOneWidget);
      expect(
        find.text('Stored URL: https://goldenhr.pages.dev/p/UID-VERIFY-9'),
        findsOneWidget,
      );
      expect(find.text('Detected UID: UID-VERIFY-9'), findsOneWidget);
    });
  });
}
