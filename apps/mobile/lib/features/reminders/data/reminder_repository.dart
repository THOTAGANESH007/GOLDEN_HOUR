import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client.dart';
import 'reminder_models.dart';

final reminderRepositoryProvider = Provider<ReminderRepository>((ref) {
  return ReminderRepository(ref.watch(apiClientProvider));
});

class ReminderRepository {
  final ApiClient _apiClient;

  ReminderRepository(this._apiClient);

  Future<List<MedicationReminder>> fetchReminders() async {
    try {
      final response = await _apiClient.dio.get('/reminders');
      final list = response.data as List<dynamic>? ?? const [];
      return list
          .whereType<Map<String, dynamic>>()
          .map(MedicationReminder.fromJson)
          .toList();
    } catch (e) {
      throw Exception(ApiClient.getErrorMessage(e));
    }
  }

  Future<MedicationReminder> createReminder({
    required String medicationName,
    String? dosage,
    required List<TimeOfDay> times,
    required List<int> days,
    int snoozeMinutes = 15,
    bool isActive = true,
  }) async {
    try {
      final response = await _apiClient.dio.post(
        '/reminders',
        data: {
          'medication_name': medicationName.trim(),
          if (dosage != null && dosage.trim().isNotEmpty)
            'dosage': dosage.trim(),
          'times': times.map(MedicationReminder.formatTimeOfDay).toList(),
          'days': days,
          'snooze_minutes': snoozeMinutes,
          'is_active': isActive,
        },
      );
      return MedicationReminder.fromJson(response.data as Map<String, dynamic>);
    } catch (e) {
      throw Exception(ApiClient.getErrorMessage(e));
    }
  }

  Future<MedicationReminder> updateReminder(
    String reminderId, {
    String? medicationName,
    String? dosage,
    List<TimeOfDay>? times,
    List<int>? days,
    int? snoozeMinutes,
    bool? isActive,
  }) async {
    try {
      final response = await _apiClient.dio.put(
        '/reminders/$reminderId',
        data: {
          if (medicationName != null) 'medication_name': medicationName.trim(),
          if (dosage != null) 'dosage': dosage.trim(),
          if (times != null)
            'times': times.map(MedicationReminder.formatTimeOfDay).toList(),
          if (days != null) 'days': days,
          if (snoozeMinutes != null) 'snooze_minutes': snoozeMinutes,
          if (isActive != null) 'is_active': isActive,
        },
      );
      return MedicationReminder.fromJson(response.data as Map<String, dynamic>);
    } catch (e) {
      throw Exception(ApiClient.getErrorMessage(e));
    }
  }

  Future<void> deleteReminder(String reminderId) async {
    try {
      await _apiClient.dio.delete('/reminders/$reminderId');
    } catch (e) {
      throw Exception(ApiClient.getErrorMessage(e));
    }
  }

  Future<MedicationLog> logAdherence({
    required String reminderId,
    String status = 'taken',
    String? scheduledTime,
    DateTime? takenAt,
    String? notes,
  }) async {
    try {
      final response = await _apiClient.dio.post(
        '/reminders/$reminderId/log',
        data: {
          'status': status,
          if (scheduledTime != null) 'scheduled_time': scheduledTime,
          if (takenAt != null) 'taken_at': takenAt.toUtc().toIso8601String(),
          if (notes != null && notes.trim().isNotEmpty) 'notes': notes.trim(),
        },
      );
      return MedicationLog.fromJson(response.data as Map<String, dynamic>);
    } catch (e) {
      throw Exception(ApiClient.getErrorMessage(e));
    }
  }
}
