import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:golden_hour/core/network/api_client.dart';
import 'package:golden_hour/core/services/secure_storage_service.dart';
import 'package:golden_hour/features/notifications/data/notification_inbox_models.dart';
import 'package:golden_hour/features/notifications/data/notification_inbox_repository.dart';
import 'package:golden_hour/features/notifications/data/notification_local_cache.dart';
import 'package:golden_hour/features/notifications/presentation/notification_bell_button.dart';
import 'package:golden_hour/features/notifications/presentation/notification_centre_screen.dart';

class _InMemoryLocalCache implements NotificationLocalCache {
  final List<InAppNotificationItem> stored = [];

  @override
  Future<void> markAllRead() async {
    for (var i = 0; i < stored.length; i++) {
      stored[i] = stored[i].copyWith(read: true);
    }
  }

  @override
  Future<void> markRead(String notificationId) async {
    for (var i = 0; i < stored.length; i++) {
      if (stored[i].id == notificationId) {
        stored[i] = stored[i].copyWith(read: true);
      }
    }
  }

  @override
  Future<List<InAppNotificationItem>> readCached({bool unreadOnly = false}) async {
    return unreadOnly ? stored.where((n) => !n.read).toList() : List.from(stored);
  }

  @override
  Future<void> upsertAll(List<InAppNotificationItem> items) async {
    stored
      ..clear()
      ..addAll(items);
  }
}

class _FakeInboxRepository extends NotificationInboxRepository {
  final List<InAppNotificationItem> store;
  final List<String> markedReadIds = [];
  bool markedAll = false;

  _FakeInboxRepository(this.store)
      : super(
          ApiClient(storageService: SecureStorageService()),
          _InMemoryLocalCache(),
        );

  @override
  Future<InboxPageResponse> fetchInbox({
    int page = 1,
    int pageSize = 20,
    bool unreadOnly = false,
  }) async {
    final unread = store.where((n) => !n.read).length;
    final filtered =
        unreadOnly ? store.where((n) => !n.read).toList() : List<InAppNotificationItem>.from(store);
    return InboxPageResponse(
      items: filtered,
      total: filtered.length,
      unreadCount: unread,
      page: page,
      pageSize: pageSize,
      hasMore: false,
    );
  }

  @override
  Future<InAppNotificationItem> markAsRead(String notificationId) async {
    markedReadIds.add(notificationId);
    final idx = store.indexWhere((n) => n.id == notificationId);
    store[idx] = store[idx].copyWith(read: true);
    return store[idx];
  }

  @override
  Future<void> markAllRead() async {
    markedAll = true;
    for (var i = 0; i < store.length; i++) {
      store[i] = store[i].copyWith(read: true);
    }
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final now = DateTime.now().toUtc();

  List<InAppNotificationItem> buildSampleItems() => [
        InAppNotificationItem(
          id: 'n1',
          userId: 'u1',
          type: 'sos_alert',
          title: 'SOS Triggered',
          body: 'Emergency contacts notified with GPS',
          read: false,
          createdAt: now,
        ),
        InAppNotificationItem(
          id: 'n2',
          userId: 'u1',
          type: 'scan_event',
          title: 'QR Scanned Nearby',
          body: 'Responder opened your card',
          read: false,
          createdAt: now.subtract(const Duration(minutes: 10)),
        ),
        InAppNotificationItem(
          id: 'n3',
          userId: 'u1',
          type: 'medication_reminder',
          title: 'Metformin Dose',
          body: 'Scheduled at 08:00',
          read: true,
          createdAt: now.subtract(const Duration(hours: 2)),
        ),
      ];

  group('Phase 17 Widget Tests — Notification Centre & Bell Badge', () {
    testWidgets(
        'notification centre renders read/unread styling and tap navigation',
        (tester) async {
      final repo = _FakeInboxRepository(buildSampleItems());
      String? navigatedRoute;

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            notificationInboxRepositoryProvider.overrideWithValue(repo),
          ],
          child: MaterialApp(
            home: NotificationCentreScreen(
              onNavigateRoute: (route) => navigatedRoute = route,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Unread notifications have unread dots; read notification does not
      expect(find.byKey(const Key('unread_dot_n1')), findsOneWidget);
      expect(find.byKey(const Key('unread_dot_n2')), findsOneWidget);
      expect(find.byKey(const Key('unread_dot_n3')), findsNothing);
      expect(find.text('Unread (2)'), findsOneWidget);

      // Tap scan_event notification routes to /scan-history & marks read
      await tester.tap(find.text('QR Scanned Nearby'));
      await tester.pumpAndSettle();
      expect(navigatedRoute, '/scan-history');
      expect(repo.markedReadIds, contains('n2'));
    });

    testWidgets('unread badge shows accurate unread count in AppBar',
        (tester) async {
      final repo = _FakeInboxRepository(buildSampleItems());

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            notificationInboxRepositoryProvider.overrideWithValue(repo),
          ],
          child: MaterialApp(
            home: Builder(
              builder: (context) => Scaffold(
                appBar: AppBar(actions: const [NotificationBellButton()]),
                body: const NotificationCentreScreen(),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Bell badge shows '2' unread
      final badge = tester.widget<Badge>(
        find.byKey(const Key('inbox_unread_badge')),
      );
      expect(badge.isLabelVisible, isTrue);
      expect(find.text('2'), findsOneWidget);

      // Tapping Mark All Read clears badge
      await tester.tap(find.byKey(const Key('mark_all_read_button')));
      await tester.pumpAndSettle();

      final clearedBadge = tester.widget<Badge>(
        find.byKey(const Key('inbox_unread_badge')),
      );
      expect(clearedBadge.isLabelVisible, isFalse);
      expect(repo.markedAll, isTrue);
    });

    testWidgets('swipe-to-dismiss marks notification as read', (tester) async {
      final repo = _FakeInboxRepository(buildSampleItems());

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            notificationInboxRepositoryProvider.overrideWithValue(repo),
          ],
          child: const MaterialApp(home: NotificationCentreScreen()),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('unread_dot_n1')), findsOneWidget);

      // Swipe left on n1
      await tester.drag(
        find.byKey(const Key('inbox_item_n1')),
        const Offset(-500, 0),
      );
      await tester.pumpAndSettle();

      expect(repo.markedReadIds, contains('n1'));
      expect(find.byKey(const Key('unread_dot_n1')), findsNothing);
      expect(find.text('Unread (1)'), findsOneWidget);
    });
  });
}
