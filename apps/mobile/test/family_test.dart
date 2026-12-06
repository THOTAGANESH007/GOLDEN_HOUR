import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:golden_hour/core/network/api_client.dart';
import 'package:golden_hour/core/services/secure_storage_service.dart';
import 'package:golden_hour/features/family/data/family_models.dart';
import 'package:golden_hour/features/family/data/family_repository.dart';
import 'package:golden_hour/features/family/presentation/family_dashboard_screen.dart';
import 'package:golden_hour/features/family/presentation/family_members_screen.dart';
import 'package:golden_hour/features/family/presentation/invite_screen.dart';
import 'package:golden_hour/features/profile/data/profile_models.dart';

class _FakeFamilyRepository extends FamilyRepository {
  final List<FamilyLink> ownedMembers = [];
  final List<FamilyLink> incomingShared = [];
  final Map<String, FamilySharedProfile> profilesByOwner = {};
  int _idCounter = 1;

  _FakeFamilyRepository()
      : super(ApiClient(storageService: SecureStorageService()));

  @override
  Future<List<FamilyLink>> fetchMembers() async =>
      List<FamilyLink>.from(ownedMembers);

  @override
  Future<List<FamilyLink>> fetchSharedProfiles() async =>
      List<FamilyLink>.from(incomingShared);

  @override
  Future<FamilyLink> inviteMember({
    required String contact,
    String? name,
    String role = 'viewer',
  }) async {
    final link = FamilyLink(
      id: 'inv-${_idCounter++}',
      userId: 'owner-1',
      invitedContact: contact,
      invitedName: name,
      role: role,
      status: 'pending',
      invitedAt: DateTime.now().toUtc(),
      inviteUrl: 'https://goldenhr.pages.dev/family/accept/inv-$_idCounter',
      ownerName: 'Ananya Rao',
      ownerBloodGroup: 'O+',
    );
    ownedMembers.insert(0, link);
    incomingShared.insert(0, link);
    return link;
  }

  @override
  Future<FamilyLink> acceptInvite(String inviteId) async {
    final idx = incomingShared.indexWhere((p) => p.id == inviteId);
    final accepted = incomingShared[idx].copyWith(
      memberId: 'member-2',
      status: 'active',
      acceptedAt: DateTime.now().toUtc(),
    );
    incomingShared[idx] = accepted;
    final ownedIdx = ownedMembers.indexWhere((m) => m.id == inviteId);
    if (ownedIdx != -1) {
      ownedMembers[ownedIdx] = accepted;
    }
    return accepted;
  }

  @override
  Future<FamilyLink> declineInvite(String inviteId) async {
    final idx = incomingShared.indexWhere((p) => p.id == inviteId);
    final declined = incomingShared[idx].copyWith(status: 'declined');
    incomingShared.removeAt(idx);
    return declined;
  }

  @override
  Future<FamilySharedProfile> fetchMemberProfile(String userId) async {
    final active = incomingShared.any(
      (l) => l.userId == userId && l.status == 'active',
    );
    if (!active || !profilesByOwner.containsKey(userId)) {
      throw Exception('Active family access link required');
    }
    return profilesByOwner[userId]!;
  }

  @override
  Future<void> revokeLink(String linkId) async {
    ownedMembers.removeWhere((m) => m.id == linkId);
    incomingShared.removeWhere((p) => p.id == linkId);
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Phase 12 Widget Tests — Family Members & Shared Dashboard', () {
    testWidgets('family members screen lists linked members and shared profiles',
        (tester) async {
      final repo = _FakeFamilyRepository()
        ..ownedMembers.add(
          FamilyLink(
            id: 'link-1',
            userId: 'me',
            memberId: 'fam-1',
            invitedContact: '+919876543210',
            invitedName: 'Ravi Rao',
            role: 'guardian',
            status: 'active',
            invitedAt: DateTime.now().toUtc(),
          ),
        )
        ..incomingShared.add(
          FamilyLink(
            id: 'link-2',
            userId: 'mom-uid-123',
            memberId: 'me',
            invitedContact: '+919900001111',
            role: 'viewer',
            status: 'active',
            invitedAt: DateTime.now().toUtc(),
            ownerName: 'Lakshmi Rao',
            ownerBloodGroup: 'B+',
          ),
        );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [familyRepositoryProvider.overrideWithValue(repo)],
          child: const MaterialApp(home: FamilyMembersScreen()),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Profiles Shared With Me (1)'), findsOneWidget);
      expect(find.text('Lakshmi Rao'), findsOneWidget);
      expect(find.text('My Linked Family Members (1)'), findsOneWidget);
      expect(find.text('Ravi Rao'), findsOneWidget);
    });

    testWidgets(
        'family dashboard displays emergency profile info read-only respecting privacy',
        (tester) async {
      final repo = _FakeFamilyRepository()
        ..incomingShared.add(
          FamilyLink(
            id: 'link-g',
            userId: 'owner-99',
            memberId: 'me',
            invitedContact: '+919876500000',
            role: 'guardian',
            status: 'active',
            invitedAt: DateTime.now().toUtc(),
          ),
        )
        ..profilesByOwner['owner-99'] = FamilySharedProfile(
          userId: 'owner-99',
          role: 'guardian',
          fullName: null, // hidden via privacy toggle show_name=False
          bloodGroup: 'AB+',
          allergies: const ['Penicillin'],
          chronicConditions: const ['Hypertension'],
          medications: const [
            MedicationItem(
              name: 'Amlodipine',
              dosage: '5mg',
              frequency: 'Daily',
            ),
          ],
          recentScans: [
            FamilyScanSummary(
              id: 'sc-1',
              qrUid: 'FAM99',
              scannedAt: DateTime.now().toUtc(),
              locationArea: 'Apollo Hospital, Bengaluru',
              responderName: 'Dr. Nair',
            ),
          ],
          liveLocation: const FamilyLocationSummary(
            latitude: 12.9716,
            longitude: 77.5946,
            timestamp: '2026-12-06T12:00:00Z',
          ),
        );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [familyRepositoryProvider.overrideWithValue(repo)],
          child: const MaterialApp(
            home: FamilyDashboardScreen(memberUserId: 'owner-99'),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Protected Name (Private)'), findsOneWidget);
      expect(
        find.text('Read-Only Access • Role: GUARDIAN'),
        findsOneWidget,
      );
      expect(find.text('AB+'), findsOneWidget);
      expect(find.textContaining('Penicillin'), findsOneWidget);
      expect(find.textContaining('Amlodipine (5mg)'), findsOneWidget);
      expect(find.text('Apollo Hospital, Bengaluru'), findsOneWidget);
      expect(find.text('Live Shared Location'), findsOneWidget);
    });
  });

  group('Phase 12 Integration Test — Invite -> Accept -> View -> Revoke', () {
    testWidgets(
        'invite -> accept -> view read-only profile -> revoke removes access',
        (tester) async {
      final repo = _FakeFamilyRepository()
        ..profilesByOwner['owner-1'] = const FamilySharedProfile(
          userId: 'owner-1',
          role: 'guardian',
          fullName: 'Ananya Rao',
          bloodGroup: 'O+',
          allergies: ['Dust'],
          medications: [
            MedicationItem(
              name: 'Cetirizine',
              dosage: '10mg',
              frequency: 'Daily',
            ),
          ],
        );

      final router = GoRouter(
        initialLocation: '/family',
        routes: [
          GoRoute(
            path: '/family',
            builder: (context, state) => const FamilyMembersScreen(),
          ),
          GoRoute(
            path: '/family/invite',
            builder: (context, state) => const InviteScreen(),
          ),
          GoRoute(
            path: '/family/dashboard/:userId',
            builder: (context, state) => FamilyDashboardScreen(
              memberUserId: state.pathParameters['userId'] ?? '',
            ),
          ),
        ],
      );
      addTearDown(router.dispose);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [familyRepositoryProvider.overrideWithValue(repo)],
          child: MaterialApp.router(routerConfig: router),
        ),
      );
      await tester.pumpAndSettle();

      // 1. Navigate to InviteScreen & invite family member
      await tester.tap(find.byKey(const Key('invite_family_fab')));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byKey(const Key('invite_contact_field')),
        '+919911223344',
      );
      await tester.enterText(
        find.byKey(const Key('invite_name_field')),
        'Ravi',
      );
      final sendBtn = find.byKey(const Key('send_invite_button'));
      await tester.ensureVisible(sendBtn);
      await tester.tap(sendBtn);
      await tester.pumpAndSettle();

      expect(find.text('Share QR or Invite Link'), findsOneWidget);

      // 2. Return to FamilyMembersScreen -> accept pending invite
      router.pop();
      await tester.pumpAndSettle();

      final acceptBtn = find.byKey(const Key('accept_invite_inv-1'));
      await tester.ensureVisible(acceptBtn);
      await tester.tap(acceptBtn);
      await tester.pumpAndSettle();

      // 3. View shared safety dashboard
      final viewBtn = find.byKey(const Key('view_dashboard_owner-1'));
      await tester.ensureVisible(viewBtn);
      await tester.tap(viewBtn);
      await tester.pumpAndSettle();

      expect(find.text('Ananya Rao'), findsOneWidget);
      expect(find.textContaining('Dust'), findsOneWidget);

      // 4. Return to FamilyMembersScreen & revoke access
      router.pop();
      await tester.pumpAndSettle();

      final revokeBtn = find.byKey(const Key('revoke_link_inv-1'));
      await tester.scrollUntilVisible(
        revokeBtn,
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(revokeBtn);
      await tester.pumpAndSettle();

      expect(find.text('My Linked Family Members (0)'), findsOneWidget);
      expect(find.text('Profiles Shared With Me (0)'), findsOneWidget);
    });
  });
}
