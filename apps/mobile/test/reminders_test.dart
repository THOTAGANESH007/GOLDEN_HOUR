import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:golden_hour/core/network/api_client.dart';
import 'package:golden_hour/core/services/secure_storage_service.dart';
import 'package:golden_hour/features/profile/data/profile_models.dart';
import 'package:golden_hour/features/profile/domain/profile_provider.dart';
import 'package:golden_hour/features/profile/domain/profile_state.dart';
import 'package:golden_hour/features/reminders/data/reminder_models.dart';
import 'package:golden_hour/features/reminders/data/reminder_repository.dart';
import 'package:golden_hour/features/reminders/presentation/add_reminder_screen.dart';
import 'package:golden_hour/features/reminders/presentation/reminders_screen.dart';
import 'package:golden_hour/features/reminders/services/reminder_notification_service.dart';

class _ScheduledRecord {
  final int notificationId;
  final String title;
  final String body;
  final DateTime scheduledDateTime;
  final String payload;
  final int snoozeMinutes;
  final bool repeatWeekly;

  _ScheduledRecord({
    required this.notificationId,
    required this.title,
    required this.body,
    required this.scheduledDateTime,
    required this.payload,
    required this.snoozeMinutes,
    required this.repeatWeekly,
  });
}

class _InMemoryNotificationAdapter implements ReminderNotificationAdapter {
  bool initialized = false;
  void Function(ReminderActionEvent event)? _onAction;
  final List<_ScheduledRecord> scheduled = [];
  final List<int> cancelledIds = [];
  final List<int> shownIds = [];

  @override
  Future<void> initialize({
    required void Function(ReminderActionEvent event) onAction,
  }) async {
    initialized = true;
    _onAction = onAction;
  }

  @override
  Future<void> zonedSchedule({
    required int notificationId,
    required String title,
    required String body,
    required DateTime scheduledDateTime,
    required String payload,
    required int snoozeMinutes,
    required bool repeatWeekly,
  }) async {
    scheduled.add(
      _ScheduledRecord(
        notificationId: notificationId,
        title: title,
        body: body,
        scheduledDateTime: scheduledDateTime,
        payload: payload,
        snoozeMinutes: snoozeMinutes,
        repeatWeekly: repeatWeekly,
      ),
    );
  }

  @override
  Future<void> showPersistentAlert({
    required int notificationId,
    required String title,
    required String body,
    required String payload,
    required int snoozeMinutes,
  }) async {
    shownIds.add(notificationId);
  }

  @override
  Future<void> cancel(int notificationId) async {
    cancelledIds.add(notificationId);
    scheduled.removeWhere((s) => s.notificationId == notificationId);
  }

  void simulateAction(ReminderActionEvent event) {
    _onAction?.call(event);
  }
}

class _FakeReminderRepository extends ReminderRepository {
  final List<MedicationReminder> _store = [];
  final List<MedicationLog> adherenceLogs = [];
  int _nextId = 1;

  _FakeReminderRepository({List<MedicationReminder>? initial})
      : super(ApiClient(storageService: SecureStorageService())) {
    if (initial != null) {
      _store.addAll(initial);
    }
  }

  @override
  Future<List<MedicationReminder>> fetchReminders() async {
    return List<MedicationReminder>.from(_store);
  }

  @override
  Future<MedicationReminder> createReminder({
    required String medicationName,
    String? dosage,
    required List<TimeOfDay> times,
    required List<int> days,
    int snoozeMinutes = 15,
    bool isActive = true,
  }) async {
    final now = DateTime.now().toUtc();
    final created = MedicationReminder(
      id: 'rem-${_nextId++}',
      userId: 'user-1',
      medicationName: medicationName,
      dosage: dosage,
      times: times,
      days: days,
      snoozeMinutes: snoozeMinutes,
      isActive: isActive,
      createdAt: now,
      updatedAt: now,
    );
    _store.insert(0, created);
    return created;
  }

  @override
  Future<MedicationReminder> updateReminder(
    String reminderId, {
    String? medicationName,
    String? dosage,
    List<TimeOfDay>? times,
    List<int>? days,
    int? snoozeMinutes,
    bool? isActive,
  }) async {
    final idx = _store.indexWhere((r) => r.id == reminderId);
    final updated = _store[idx].copyWith(
      medicationName: medicationName,
      dosage: dosage,
      times: times,
      days: days,
      snoozeMinutes: snoozeMinutes,
      isActive: isActive,
      updatedAt: DateTime.now().toUtc(),
    );
    _store[idx] = updated;
    return updated;
  }

  @override
  Future<void> deleteReminder(String reminderId) async {
    _store.removeWhere((r) => r.id == reminderId);
  }

  @override
  Future<MedicationLog> logAdherence({
    required String reminderId,
    String status = 'taken',
    String? scheduledTime,
    DateTime? takenAt,
    String? notes,
  }) async {
    final log = MedicationLog(
      id: 'log-${adherenceLogs.length + 1}',
      reminderId: reminderId,
      userId: 'user-1',
      status: status,
      scheduledTime: scheduledTime,
      takenAt: takenAt ?? DateTime.now().toUtc(),
      notes: notes,
    );
    adherenceLogs.add(log);
    return log;
  }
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

  group('Phase 11 Unit Tests — Models & Notification Scheduling', () {
    test('MedicationReminder links MedicationItem and schedules weekly alerts',
        () async {
      const med = MedicationItem(
        name: 'Aspirin',
        dosage: '75mg',
        frequency: 'Twice daily',
        reminderTimes: ['08:00', '20:30'],
      );
      final reminder = MedicationReminder.fromMedicationItem(
        med,
        id: 'rem-1',
        userId: 'u-1',
      );
      expect(reminder.medicationName, 'Aspirin');
      expect(reminder.dosage, '75mg');
      expect(reminder.formattedTimes, ['08:00', '20:30']);

      final adapter = _InMemoryNotificationAdapter();
      final service = ReminderNotificationService(adapter: adapter);
      addTearDown(service.dispose);

      await service.syncReminderNotifications(reminder);
      // 2 times * 7 days = 14 weekly scheduled notifications
      expect(adapter.scheduled.length, 14);
      expect(
        adapter.scheduled.first.title,
        contains('Aspirin (75mg)'),
      );
    });
  });

  group('Phase 11 Widget Tests — Creation Form & Reminder List', () {
    testWidgets('reminder creation form validates name, times, and days',
        (tester) async {
      final repo = _FakeReminderRepository();
      final adapter = _InMemoryNotificationAdapter();
      final service = ReminderNotificationService(adapter: adapter);
      addTearDown(service.dispose);

      final profileNotifier = _StubProfileNotifier(
        const ProfileState(
          profile: PatientProfile(
            id: 'p1',
            userId: 'u1',
            medications: [
              MedicationItem(
                name: 'Metformin',
                dosage: '500mg',
                frequency: 'Twice daily',
                reminderTimes: ['08:00', '20:00'],
              ),
            ],
          ),
        ),
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            reminderRepositoryProvider.overrideWithValue(repo),
            reminderNotificationServiceProvider.overrideWithValue(service),
            profileNotifierProvider.overrideWith((ref) => profileNotifier),
          ],
          child: const MaterialApp(home: AddReminderScreen()),
        ),
      );
      await tester.pumpAndSettle();

      // Empty name triggers FormField validator
      final saveBtn = find.byKey(const Key('save_reminder_button'));
      await tester.ensureVisible(saveBtn);
      await tester.tap(saveBtn);
      await tester.pumpAndSettle();
      expect(find.text('Medication name is required'), findsOneWidget);

      // Selecting profile medication chip pre-fills name, dosage, and times
      final medChip = find.text('Metformin (500mg)');
      await tester.ensureVisible(medChip);
      await tester.tap(medChip);
      await tester.pumpAndSettle();
      expect(find.text('08:00'), findsOneWidget);
      expect(find.text('20:00'), findsOneWidget);

      // Removing all reminder times triggers custom validation message
      final deleteIcons = find.byIcon(Icons.close);
      while (deleteIcons.evaluate().isNotEmpty) {
        await tester.ensureVisible(deleteIcons.first);
        await tester.tap(deleteIcons.first);
        await tester.pumpAndSettle();
      }
      await tester.ensureVisible(saveBtn);
      await tester.tap(saveBtn);
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('reminder_validation_error')), findsOneWidget);
      expect(find.text('Add at least one reminder time.'), findsOneWidget);
    });

    testWidgets('reminder list displays correct times and medications',
        (tester) async {
      final now = DateTime.now().toUtc();
      final initial = [
        MedicationReminder(
          id: 'rem-list-1',
          userId: 'u1',
          medicationName: 'Atorvastatin',
          dosage: '20mg',
          times: const [TimeOfDay(hour: 21, minute: 30)],
          days: const [1, 2, 3, 4, 5],
          snoozeMinutes: 15,
          isActive: true,
          createdAt: now,
          updatedAt: now,
          logs: [
            MedicationLog(
              id: 'l1',
              reminderId: 'rem-list-1',
              userId: 'u1',
              status: 'taken',
              takenAt: now,
            ),
          ],
        ),
      ];
      final repo = _FakeReminderRepository(initial: initial);
      final adapter = _InMemoryNotificationAdapter();
      final service = ReminderNotificationService(adapter: adapter);
      addTearDown(service.dispose);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            reminderRepositoryProvider.overrideWithValue(repo),
            reminderNotificationServiceProvider.overrideWithValue(service),
          ],
          child: const MaterialApp(home: RemindersScreen()),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Atorvastatin (20mg)'), findsOneWidget);
      expect(find.text('21:30'), findsOneWidget);
      expect(find.text('Weekdays • Snooze 15 min'), findsOneWidget);
      expect(find.text('1 dose taken'), findsOneWidget);
    });
  });

  group('Phase 11 Integration Test — Create -> Fire -> Taken & Snooze', () {
    testWidgets(
        'create reminder -> notification fires at scheduled time -> Taken logs adherence',
        (tester) async {
      final repo = _FakeReminderRepository();
      final adapter = _InMemoryNotificationAdapter();
      final service = ReminderNotificationService(adapter: adapter);
      addTearDown(service.dispose);

      final router = GoRouter(
        initialLocation: '/reminders',
        routes: [
          GoRoute(
            path: '/reminders',
            builder: (context, state) => const RemindersScreen(),
          ),
          GoRoute(
            path: '/reminders/add',
            builder: (context, state) => const AddReminderScreen(),
          ),
        ],
      );
      addTearDown(router.dispose);

      final profileNotifier = _StubProfileNotifier(const ProfileState());
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            reminderRepositoryProvider.overrideWithValue(repo),
            reminderNotificationServiceProvider.overrideWithValue(service),
            profileNotifierProvider.overrideWith((ref) => profileNotifier),
          ],
          child: MaterialApp.router(routerConfig: router),
        ),
      );
      await tester.pumpAndSettle();

      // Open Add Reminder screen
      await tester.tap(find.byKey(const Key('add_reminder_fab')));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byKey(const Key('reminder_med_name_field')),
        'Insulin Glargine',
      );
      await tester.enterText(
        find.byKey(const Key('reminder_dosage_field')),
        '10 IU',
      );
      await tester.tap(find.byKey(const Key('save_reminder_button')));
      await tester.pumpAndSettle();

      // Verify back on RemindersScreen & scheduled in notification adapter
      expect(find.text('Insulin Glargine (10 IU)'), findsOneWidget);
      expect(adapter.scheduled.length, 7); // default 08:00 across 7 weekdays
      final scheduledTime = adapter.scheduled.first.scheduledDateTime;
      expect(scheduledTime.hour, 8);
      expect(scheduledTime.minute, 0);

      // Simulate scheduled notification firing -> trigger Snooze 15min then Taken
      adapter.simulateAction(
        const ReminderActionEvent(
          actionId: 'snooze',
          reminderId: 'rem-1',
          medicationName: 'Insulin Glargine',
          scheduledTime: '08:00',
          snoozeMinutes: 15,
        ),
      );
      await tester.pumpAndSettle();
      expect(
        repo.adherenceLogs.any((l) => l.status == 'snoozed'),
        isTrue,
      );

      adapter.simulateAction(
        const ReminderActionEvent(
          actionId: 'taken',
          reminderId: 'rem-1',
          medicationName: 'Insulin Glargine',
          scheduledTime: '08:00',
        ),
      );
      await tester.pumpAndSettle();

      expect(
        repo.adherenceLogs.any(
          (l) => l.reminderId == 'rem-1' && l.status == 'taken',
        ),
        isTrue,
      );
      expect(find.text('1 dose taken'), findsOneWidget);
    });
  });
}
