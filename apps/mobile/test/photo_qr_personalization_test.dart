import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:golden_hour/features/profile/data/profile_models.dart';
import 'package:golden_hour/features/profile/domain/profile_provider.dart';
import 'package:golden_hour/features/profile/domain/profile_state.dart';
import 'package:golden_hour/features/profile/presentation/edit_profile_screen.dart';
import 'package:golden_hour/features/qr/domain/qr_provider.dart';
import 'package:golden_hour/features/qr/domain/qr_state.dart';
import 'package:golden_hour/features/qr/presentation/personalized_qr_card.dart';
import 'package:golden_hour/features/qr/presentation/qr_display_screen.dart';

// 1x1 transparent PNG
final _samplePng = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mP8/x8AAwMCAO+ip1sAAAAASUVORK5CYII=',
);

class _StubProfileNotifier extends StateNotifier<ProfileState>
    implements ProfileNotifier {
  String? uploadedPath;
  bool deletedCalled = false;

  _StubProfileNotifier(super.state);

  @override
  Future<void> loadProfileData() async {}

  @override
  Future<bool> uploadPhoto(String filePath) async {
    uploadedPath = filePath;
    final p = state.profile;
    if (p != null) {
      state = state.copyWith(
        profile: p.copyWith(photoUrl: 'https://cdn.example.com/avatar.png'),
      );
    }
    return true;
  }

  @override
  Future<bool> deletePhoto() async {
    deletedCalled = true;
    final p = state.profile;
    if (p != null) {
      state = state.copyWith(
        profile: PatientProfile(
          id: p.id,
          userId: p.userId,
          qrUid: p.qrUid,
          fullName: p.fullName,
          bloodGroup: p.bloodGroup,
          showPhoto: p.showPhoto,
          photoUrl: null,
        ),
      );
    }
    return true;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _StubQRNotifier extends StateNotifier<QRState> implements QRNotifier {
  _StubQRNotifier(super.state);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Phase 16 Widget Tests — Photo Upload & Personalized QR Card', () {
    testWidgets('photo picker, circular crop, upload, and delete flow updates profile',
        (tester) async {
      final profileNotifier = _StubProfileNotifier(
        const ProfileState(
          profile: PatientProfile(
            id: 'p1',
            userId: 'u1',
            fullName: 'Priya Nair',
            bloodGroup: 'A+',
          ),
        ),
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            profileNotifierProvider.overrideWith((ref) => profileNotifier),
          ],
          child: MaterialApp(
            home: EditProfileScreen(
              photoPickerOverride: (source) async => '/tmp/cropped_512.png',
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Pick & upload cropped photo
      await tester.tap(find.text('Add Profile Photo'));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('pick_photo_gallery')));
      await tester.pumpAndSettle();

      expect(profileNotifier.uploadedPath, '/tmp/cropped_512.png');
      expect(find.text('Change Profile Photo'), findsOneWidget);

      // Remove photo clears URL
      await tester.tap(find.text('Change Profile Photo'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('remove_photo_tile')));
      await tester.pumpAndSettle();

      expect(profileNotifier.deletedCalled, isTrue);
      expect(find.text('Add Profile Photo'), findsOneWidget);
    });

    testWidgets(
        'personalized QR card renders photo + details and respects showPhoto toggle + downloads PNG',
        (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Column(
              children: [
                PersonalizedQrCard(
                  fullName: 'Ananya Rao',
                  bloodGroup: 'O+',
                  qrUid: 'QRPERS99',
                  qrUrl: 'https://goldenhr.pages.dev/p/QRPERS99',
                  showPhoto: true,
                  avatarOverride: MemoryImage(_samplePng),
                ),
              ],
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('personalized_qr_card')), findsOneWidget);
      expect(find.text('Ananya Rao'), findsOneWidget);
      expect(find.text('O+'), findsOneWidget);
      expect(find.text('ID: QRPERS99'), findsOneWidget);

      final avatarWithPhoto = tester.widget<CircleAvatar>(
        find.byKey(const Key('personalized_qr_avatar')),
      );
      expect(avatarWithPhoto.backgroundImage, isNotNull);

      // When showPhoto=false, hides avatar image and renders initial instead
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: PersonalizedQrCard(
              fullName: 'Ananya Rao',
              bloodGroup: 'O+',
              qrUid: 'QRPERS99',
              qrUrl: 'https://goldenhr.pages.dev/p/QRPERS99',
              photoUrl: 'https://cdn.example.com/avatar.png',
              showPhoto: false,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('A'), findsOneWidget);

      // QRDisplayScreen Download QR Card produces valid PNG bytes
      final profileNotifier = _StubProfileNotifier(
        const ProfileState(
          profile: PatientProfile(
            id: 'p1',
            userId: 'u1',
            qrUid: 'QRPERS99',
            fullName: 'Ananya Rao',
            bloodGroup: 'O+',
            showPhoto: false,
          ),
        ),
      );
      final qrNotifier = _StubQRNotifier(
        const QRState(
          qrUid: 'QRPERS99',
          qrUrl: 'https://goldenhr.pages.dev/p/QRPERS99',
        ),
      );
      Uint8List? downloadedPng;

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            profileNotifierProvider.overrideWith((ref) => profileNotifier),
            qrNotifierProvider.overrideWith((ref) => qrNotifier),
          ],
          child: MaterialApp(
            home: QRDisplayScreen(
              onDownloadedQrPng: (bytes) async {
                downloadedPng = bytes;
              },
            ),
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      final downloadBtn = find.byKey(const Key('download_qr_card_button'));
      await tester.ensureVisible(downloadBtn);
      await tester.runAsync(() async {
        await tester.tap(downloadBtn);
        for (var i = 0; i < 40 && downloadedPng == null; i++) {
          await Future<void>.delayed(const Duration(milliseconds: 50));
        }
      });
      await tester.pump(const Duration(milliseconds: 200));

      expect(downloadedPng, isNotNull);
      expect(downloadedPng!.sublist(0, 4), [0x89, 0x50, 0x4E, 0x47]);
    });
  });
}
