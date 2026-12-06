import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:golden_hour/features/id_card/presentation/emergency_id_card_screen.dart';
import 'package:golden_hour/features/insurance/data/insurance_models.dart';
import 'package:golden_hour/features/insurance/presentation/insurance_form_screen.dart';
import 'package:golden_hour/features/profile/data/profile_models.dart';
import 'package:golden_hour/features/profile/domain/profile_provider.dart';
import 'package:golden_hour/features/profile/domain/profile_state.dart';

class _StubProfileNotifier extends StateNotifier<ProfileState>
    implements ProfileNotifier {
  Map<String, dynamic>? savedUpdates;
  InsuranceInfo? savedInsurance;

  _StubProfileNotifier(super.state);

  @override
  Future<void> loadProfileData() async {}

  @override
  Future<bool> updateProfile(Map<String, dynamic> updates) async {
    savedUpdates = updates;
    if (updates['insurance_info'] is Map<String, dynamic>) {
      savedInsurance = InsuranceInfo.fromJson(
        updates['insurance_info'] as Map<String, dynamic>,
      );
      final p = state.profile;
      if (p != null) {
        state = state.copyWith(profile: p.copyWith(insuranceInfo: savedInsurance));
      }
    }
    return true;
  }

  @override
  Future<bool> updatePrivacy({
    bool? showName,
    bool? showDob,
    bool? showPhoto,
    bool? showInsurance,
  }) async {
    final p = state.profile;
    if (p != null) {
      state = state.copyWith(
        profile: p.copyWith(
          showName: showName ?? p.showName,
          showDob: showDob ?? p.showDob,
          showPhoto: showPhoto ?? p.showPhoto,
          showInsurance: showInsurance ?? p.showInsurance,
        ),
      );
    }
    return true;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Phase 15 Widget Tests — Insurance Form & Emergency ID Card', () {
    testWidgets('insurance form validates required fields and saves data',
        (tester) async {
      final notifier = _StubProfileNotifier(
        const ProfileState(
          profile: PatientProfile(
            id: 'p1',
            userId: 'u1',
            fullName: 'Karthik Verma',
          ),
        ),
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [profileNotifierProvider.overrideWith((ref) => notifier)],
          child: const MaterialApp(home: InsuranceFormScreen()),
        ),
      );
      await tester.pumpAndSettle();

      final saveBtn = find.byKey(const Key('save_insurance_button'));
      await tester.ensureVisible(saveBtn);
      await tester.tap(saveBtn);
      await tester.pumpAndSettle();

      expect(find.text('Provider name is required'), findsOneWidget);
      expect(find.text('Policy number is required'), findsOneWidget);

      await tester.enterText(
        find.byKey(const Key('insurance_provider_field')),
        'Star Health Insurance',
      );
      await tester.enterText(
        find.byKey(const Key('insurance_policy_field')),
        'SH-8842-9910',
      );
      await tester.enterText(
        find.byKey(const Key('insurance_group_field')),
        'CORP-42',
      );

      await tester.ensureVisible(saveBtn);
      await tester.tap(saveBtn);
      await tester.pumpAndSettle();

      expect(notifier.savedInsurance?.providerName, 'Star Health Insurance');
      expect(notifier.savedInsurance?.policyNumber, 'SH-8842-9910');
      expect(notifier.savedInsurance?.groupNumber, 'CORP-42');
    });

    testWidgets(
        'emergency ID card renders all details and downloads valid PNG bytes',
        (tester) async {
      final notifier = _StubProfileNotifier(
        const ProfileState(
          profile: PatientProfile(
            id: 'p1',
            userId: 'u1',
            qrUid: 'IDCARD77',
            fullName: 'Meera Nair',
            bloodGroup: 'O-',
            allergies: ['Penicillin', 'Peanuts'],
            insuranceInfo: InsuranceInfo(
              providerName: 'HDFC Ergo',
              policyNumber: 'HE-9901-22',
              validUntil: '2029-05-01',
            ),
          ),
          contacts: [
            EmergencyContact(
              name: 'Vikram Nair',
              relation: 'Spouse',
              phone: '+919876543210',
            ),
          ],
        ),
      );

      Uint8List? downloadedBytes;
      Uint8List? sharedBytes;

      await tester.pumpWidget(
        ProviderScope(
          overrides: [profileNotifierProvider.overrideWith((ref) => notifier)],
          child: MaterialApp(
            home: EmergencyIdCardScreen(
              onDownloadedPng: (bytes) async {
                downloadedBytes = bytes;
              },
              onSharedPng: (bytes) async {
                sharedBytes = bytes;
              },
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('GOLDEN HOUR EMERGENCY ID'), findsOneWidget);
      expect(find.text('Meera Nair'), findsOneWidget);
      expect(find.text('O-'), findsOneWidget);
      expect(find.textContaining('Penicillin, Peanuts'), findsOneWidget);
      expect(find.textContaining('Vikram Nair (+919876543210)'), findsOneWidget);
      expect(
        find.textContaining('HDFC Ergo • Policy HE-9901-22 • Exp 2029-05-01'),
        findsOneWidget,
      );

      // Verify PNG capture produces real PNG magic header bytes (89 50 4E 47)
      final downloadBtn = find.byKey(const Key('download_id_card_button'));
      await tester.ensureVisible(downloadBtn);
      await tester.runAsync(() async {
        await tester.tap(downloadBtn);
        for (var i = 0; i < 40 && downloadedBytes == null; i++) {
          await Future<void>.delayed(const Duration(milliseconds: 50));
        }
      });
      await tester.pumpAndSettle();

      expect(downloadedBytes, isNotNull);
      expect(downloadedBytes!.length, greaterThan(100));
      expect(downloadedBytes!.sublist(0, 4), [0x89, 0x50, 0x4E, 0x47]);

      final shareBtn = find.byKey(const Key('share_id_card_button'));
      await tester.ensureVisible(shareBtn);
      await tester.runAsync(() async {
        await tester.tap(shareBtn);
        for (var i = 0; i < 40 && sharedBytes == null; i++) {
          await Future<void>.delayed(const Duration(milliseconds: 50));
        }
      });
      await tester.pumpAndSettle();

      expect(sharedBytes, isNotNull);
      expect(sharedBytes!.sublist(0, 4), [0x89, 0x50, 0x4E, 0x47]);
    });
  });
}
