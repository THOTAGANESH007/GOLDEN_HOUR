import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:timezone/data/latest_all.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

import '../data/reminder_models.dart';

class ReminderActionEvent {
  final String actionId; // 'taken' | 'snooze' | 'open'
  final String reminderId;
  final String medicationName;
  final String? scheduledTime;
  final int snoozeMinutes;

  const ReminderActionEvent({
    required this.actionId,
    required this.reminderId,
    required this.medicationName,
    this.scheduledTime,
    this.snoozeMinutes = 15,
  });
}

abstract class ReminderNotificationAdapter {
  Future<void> initialize({
    required void Function(ReminderActionEvent event) onAction,
  });

  Future<void> showPersistentAlert({
    required int notificationId,
    required String title,
    required String body,
    required String payload,
    required int snoozeMinutes,
  });

  Future<void> zonedSchedule({
    required int notificationId,
    required String title,
    required String body,
    required DateTime scheduledDateTime,
    required String payload,
    required int snoozeMinutes,
    required bool repeatWeekly,
  });

  Future<void> cancel(int notificationId);
}

class FlutterReminderNotificationAdapter implements ReminderNotificationAdapter {
  final FlutterLocalNotificationsPlugin _plugin;
  bool _initialized = false;

  FlutterReminderNotificationAdapter({FlutterLocalNotificationsPlugin? plugin})
      : _plugin = plugin ?? FlutterLocalNotificationsPlugin();

  static const String channelId = 'medication_reminders_channel';
  static const String channelName = 'Medication Reminders';
  static const String channelDescription =
      'Persistent reminders for scheduled medications with Taken and Snooze actions';

  NotificationDetails _buildDetails(int snoozeMinutes) {
    final androidDetails = AndroidNotificationDetails(
      channelId,
      channelName,
      channelDescription: channelDescription,
      importance: Importance.max,
      priority: Priority.high,
      ongoing: true,
      autoCancel: false,
      actions: <AndroidNotificationAction>[
        const AndroidNotificationAction(
          'taken',
          'Taken',
          showsUserInterface: true,
          cancelNotification: true,
        ),
        AndroidNotificationAction(
          'snooze',
          'Snooze ${snoozeMinutes}min',
          showsUserInterface: true,
          cancelNotification: true,
        ),
      ],
    );
    const darwinDetails = DarwinNotificationDetails(
      presentAlert: true,
      presentBadge: true,
      presentSound: true,
    );
    return NotificationDetails(android: androidDetails, iOS: darwinDetails);
  }

  @override
  Future<void> initialize({
    required void Function(ReminderActionEvent event) onAction,
  }) async {
    if (_initialized) return;
    tz_data.initializeTimeZones();

    const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
    const darwinInit = DarwinInitializationSettings();
    const linuxInit = LinuxInitializationSettings(
      defaultActionName: 'Open Golden Hour',
    );
    const settings = InitializationSettings(
      android: androidInit,
      iOS: darwinInit,
      linux: linuxInit,
    );

    await _plugin.initialize(
      settings: settings,
      onDidReceiveNotificationResponse: (response) {
        final rawPayload = response.payload;
        if (rawPayload == null || rawPayload.isEmpty) return;
        try {
          final decoded = jsonDecode(rawPayload) as Map<String, dynamic>;
          onAction(
            ReminderActionEvent(
              actionId: response.actionId?.isNotEmpty == true
                  ? response.actionId!
                  : 'open',
              reminderId: decoded['reminder_id']?.toString() ?? '',
              medicationName: decoded['medication_name']?.toString() ?? '',
              scheduledTime: decoded['scheduled_time']?.toString(),
              snoozeMinutes:
                  (decoded['snooze_minutes'] as num?)?.toInt() ?? 15,
            ),
          );
        } catch (_) {}
      },
    );
    _initialized = true;
  }

  @override
  Future<void> showPersistentAlert({
    required int notificationId,
    required String title,
    required String body,
    required String payload,
    required int snoozeMinutes,
  }) async {
    await _plugin.show(
      id: notificationId,
      title: title,
      body: body,
      notificationDetails: _buildDetails(snoozeMinutes),
      payload: payload,
    );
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
    tz_data.initializeTimeZones();
    final tzDate = tz.TZDateTime.from(scheduledDateTime, tz.local);
    await _plugin.zonedSchedule(
      id: notificationId,
      title: title,
      body: body,
      scheduledDate: tzDate,
      notificationDetails: _buildDetails(snoozeMinutes),
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      payload: payload,
      matchDateTimeComponents:
          repeatWeekly ? DateTimeComponents.dayOfWeekAndTime : null,
    );
  }

  @override
  Future<void> cancel(int notificationId) async {
    await _plugin.cancel(id: notificationId);
  }
}

final reminderNotificationServiceProvider =
    Provider<ReminderNotificationService>((ref) {
  final service = ReminderNotificationService();
  ref.onDispose(service.dispose);
  return service;
});

class ReminderNotificationService {
  final ReminderNotificationAdapter _adapter;
  final StreamController<ReminderActionEvent> _actionController =
      StreamController<ReminderActionEvent>.broadcast();

  ReminderNotificationService({ReminderNotificationAdapter? adapter})
      : _adapter = adapter ?? FlutterReminderNotificationAdapter();

  Stream<ReminderActionEvent> get actionStream => _actionController.stream;

  Future<void> initialize() async {
    await _adapter.initialize(onAction: _handleActionEvent);
  }

  void _handleActionEvent(ReminderActionEvent event) {
    if (!_actionController.isClosed) {
      _actionController.add(event);
    }
  }

  @visibleForTesting
  void dispatchActionForTest(ReminderActionEvent event) {
    _handleActionEvent(event);
  }

  static int buildNotificationId(
    String reminderId,
    int weekday,
    TimeOfDay time,
  ) {
    final hash = reminderId.hashCode & 0x0FFFFFFF;
    return (hash % 100000) * 1000 + weekday * 100 + time.hour + time.minute;
  }

  static int buildSnoozeNotificationId(String reminderId) {
    final hash = reminderId.hashCode & 0x0FFFFFFF;
    return (hash % 100000) * 1000 + 999;
  }

  static DateTime nextOccurrence(
    int weekday,
    TimeOfDay time, {
    DateTime? now,
  }) {
    final refNow = now ?? DateTime.now();
    var candidate = DateTime(
      refNow.year,
      refNow.month,
      refNow.day,
      time.hour,
      time.minute,
    );
    while (candidate.weekday != weekday || !candidate.isAfter(refNow)) {
      candidate = candidate.add(const Duration(days: 1));
    }
    return candidate;
  }

  Future<void> syncReminderNotifications(MedicationReminder reminder) async {
    await initialize();
    await cancelReminderNotifications(reminder);
    if (!reminder.isActive) return;

    final doseText = reminder.dosage != null && reminder.dosage!.isNotEmpty
        ? ' (${reminder.dosage})'
        : '';

    for (final time in reminder.times) {
      final hhmm = MedicationReminder.formatTimeOfDay(time);
      final payload = jsonEncode({
        'reminder_id': reminder.id,
        'medication_name': reminder.medicationName,
        'scheduled_time': hhmm,
        'snooze_minutes': reminder.snoozeMinutes,
      });

      for (final weekday in reminder.days) {
        final notifId = buildNotificationId(reminder.id, weekday, time);
        final nextTime = nextOccurrence(weekday, time);
        await _adapter.zonedSchedule(
          notificationId: notifId,
          title: 'Medication Reminder: ${reminder.medicationName}$doseText',
          body: 'Scheduled for $hhmm. Tap Taken once ingested or Snooze.',
          scheduledDateTime: nextTime,
          payload: payload,
          snoozeMinutes: reminder.snoozeMinutes,
          repeatWeekly: true,
        );
      }
    }
  }

  Future<void> triggerImmediateReminder(MedicationReminder reminder) async {
    await initialize();
    final hhmm = reminder.formattedTimes.isNotEmpty
        ? reminder.formattedTimes.first
        : MedicationReminder.formatTimeOfDay(TimeOfDay.now());
    final doseText = reminder.dosage != null && reminder.dosage!.isNotEmpty
        ? ' (${reminder.dosage})'
        : '';
    await _adapter.showPersistentAlert(
      notificationId: buildSnoozeNotificationId(reminder.id),
      title: 'Time for ${reminder.medicationName}$doseText',
      body: 'Scheduled dose ($hhmm). Tap Taken or Snooze ${reminder.snoozeMinutes}min.',
      payload: jsonEncode({
        'reminder_id': reminder.id,
        'medication_name': reminder.medicationName,
        'scheduled_time': hhmm,
        'snooze_minutes': reminder.snoozeMinutes,
      }),
      snoozeMinutes: reminder.snoozeMinutes,
    );
  }

  Future<void> scheduleSnooze({
    required String reminderId,
    required String medicationName,
    String? scheduledTime,
    int snoozeMinutes = 15,
    DateTime? now,
  }) async {
    await initialize();
    final targetTime = (now ?? DateTime.now()).add(Duration(minutes: snoozeMinutes));
    await _adapter.zonedSchedule(
      notificationId: buildSnoozeNotificationId(reminderId),
      title: 'Snoozed Reminder: $medicationName',
      body: 'Time to take your medication ($snoozeMinutes min snooze elapsed).',
      scheduledDateTime: targetTime,
      payload: jsonEncode({
        'reminder_id': reminderId,
        'medication_name': medicationName,
        'scheduled_time': scheduledTime,
        'snooze_minutes': snoozeMinutes,
      }),
      snoozeMinutes: snoozeMinutes,
      repeatWeekly: false,
    );
  }

  Future<void> cancelReminderNotifications(MedicationReminder reminder) async {
    for (final time in reminder.times) {
      for (final weekday in const [1, 2, 3, 4, 5, 6, 7]) {
        await _adapter.cancel(buildNotificationId(reminder.id, weekday, time));
      }
    }
    await _adapter.cancel(buildSnoozeNotificationId(reminder.id));
  }

  void dispose() {
    _actionController.close();
  }
}
