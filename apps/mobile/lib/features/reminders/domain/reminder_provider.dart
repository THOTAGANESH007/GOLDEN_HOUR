import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/reminder_models.dart';
import '../data/reminder_repository.dart';
import '../services/reminder_notification_service.dart';

class ReminderState {
  final List<MedicationReminder> reminders;
  final bool isLoading;
  final bool isSaving;
  final String? errorMessage;
  final String? statusMessage;

  const ReminderState({
    this.reminders = const [],
    this.isLoading = false,
    this.isSaving = false,
    this.errorMessage,
    this.statusMessage,
  });

  ReminderState copyWith({
    List<MedicationReminder>? reminders,
    bool? isLoading,
    bool? isSaving,
    String? errorMessage,
    bool clearError = false,
    String? statusMessage,
    bool clearStatus = false,
  }) {
    return ReminderState(
      reminders: reminders ?? this.reminders,
      isLoading: isLoading ?? this.isLoading,
      isSaving: isSaving ?? this.isSaving,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      statusMessage: clearStatus ? null : (statusMessage ?? this.statusMessage),
    );
  }
}

final reminderNotifierProvider =
    StateNotifierProvider<ReminderNotifier, ReminderState>((ref) {
  final repo = ref.watch(reminderRepositoryProvider);
  final notifService = ref.watch(reminderNotificationServiceProvider);
  return ReminderNotifier(repo, notifService);
});

class ReminderNotifier extends StateNotifier<ReminderState> {
  final ReminderRepository _repository;
  final ReminderNotificationService _notificationService;
  StreamSubscription<ReminderActionEvent>? _actionSub;

  ReminderNotifier(this._repository, this._notificationService)
      : super(const ReminderState()) {
    _listenToNotificationActions();
  }

  void _listenToNotificationActions() {
    _notificationService.initialize();
    _actionSub = _notificationService.actionStream.listen((event) async {
      if (event.reminderId.isEmpty) return;
      if (event.actionId == 'taken') {
        await logTaken(
          event.reminderId,
          scheduledTime: event.scheduledTime,
        );
      } else if (event.actionId == 'snooze') {
        await snoozeReminder(
          reminderId: event.reminderId,
          medicationName: event.medicationName,
          scheduledTime: event.scheduledTime,
          snoozeMinutes: event.snoozeMinutes,
        );
      }
    });
  }

  Future<void> loadReminders() async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final list = await _repository.fetchReminders();
      for (final r in list) {
        await _notificationService.syncReminderNotifications(r);
      }
      state = state.copyWith(reminders: list, isLoading: false);
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: e.toString().replaceAll('Exception: ', ''),
      );
    }
  }

  Future<MedicationReminder?> createReminder({
    required String medicationName,
    String? dosage,
    required List<TimeOfDay> times,
    required List<int> days,
    int snoozeMinutes = 15,
  }) async {
    state = state.copyWith(isSaving: true, clearError: true, clearStatus: true);
    try {
      final created = await _repository.createReminder(
        medicationName: medicationName,
        dosage: dosage,
        times: times,
        days: days,
        snoozeMinutes: snoozeMinutes,
      );
      await _notificationService.syncReminderNotifications(created);
      state = state.copyWith(
        reminders: [created, ...state.reminders],
        isSaving: false,
        statusMessage: 'Reminder set for ${created.medicationName}',
      );
      return created;
    } catch (e) {
      state = state.copyWith(
        isSaving: false,
        errorMessage: e.toString().replaceAll('Exception: ', ''),
      );
      return null;
    }
  }

  Future<bool> toggleActive(MedicationReminder reminder, bool active) async {
    state = state.copyWith(clearError: true, clearStatus: true);
    try {
      final updated = await _repository.updateReminder(
        reminder.id,
        isActive: active,
      );
      await _notificationService.syncReminderNotifications(updated);
      state = state.copyWith(
        reminders: state.reminders
            .map((r) => r.id == updated.id ? updated : r)
            .toList(),
      );
      return true;
    } catch (e) {
      state = state.copyWith(
        errorMessage: e.toString().replaceAll('Exception: ', ''),
      );
      return false;
    }
  }

  Future<bool> deleteReminder(MedicationReminder reminder) async {
    state = state.copyWith(clearError: true, clearStatus: true);
    try {
      await _repository.deleteReminder(reminder.id);
      await _notificationService.cancelReminderNotifications(reminder);
      state = state.copyWith(
        reminders:
            state.reminders.where((r) => r.id != reminder.id).toList(),
        statusMessage: 'Removed reminder for ${reminder.medicationName}',
      );
      return true;
    } catch (e) {
      state = state.copyWith(
        errorMessage: e.toString().replaceAll('Exception: ', ''),
      );
      return false;
    }
  }

  Future<MedicationLog?> logTaken(
    String reminderId, {
    String? scheduledTime,
    String? notes,
  }) async {
    try {
      final log = await _repository.logAdherence(
        reminderId: reminderId,
        status: 'taken',
        scheduledTime: scheduledTime,
        takenAt: DateTime.now().toUtc(),
        notes: notes,
      );
      state = state.copyWith(
        reminders: state.reminders.map((r) {
          if (r.id != reminderId) return r;
          return r.copyWith(logs: [log, ...r.logs]);
        }).toList(),
        statusMessage: 'Medication dose logged as Taken',
      );
      return log;
    } catch (e) {
      state = state.copyWith(
        errorMessage: e.toString().replaceAll('Exception: ', ''),
      );
      return null;
    }
  }

  Future<void> snoozeReminder({
    required String reminderId,
    required String medicationName,
    String? scheduledTime,
    int snoozeMinutes = 15,
  }) async {
    await _notificationService.scheduleSnooze(
      reminderId: reminderId,
      medicationName: medicationName,
      scheduledTime: scheduledTime,
      snoozeMinutes: snoozeMinutes,
    );
    try {
      final log = await _repository.logAdherence(
        reminderId: reminderId,
        status: 'snoozed',
        scheduledTime: scheduledTime,
        takenAt: DateTime.now().toUtc(),
        notes: 'Snoozed for $snoozeMinutes min',
      );
      state = state.copyWith(
        reminders: state.reminders.map((r) {
          if (r.id != reminderId) return r;
          return r.copyWith(logs: [log, ...r.logs]);
        }).toList(),
        statusMessage: 'Snoozed $medicationName for $snoozeMinutes min',
      );
    } catch (_) {}
  }

  @override
  void dispose() {
    _actionSub?.cancel();
    super.dispose();
  }
}
