import 'package:flutter/material.dart';

import '../../profile/data/profile_models.dart';

class MedicationLog {
  final String id;
  final String reminderId;
  final String userId;
  final String status; // 'taken' | 'snoozed' | 'skipped'
  final String? scheduledTime;
  final DateTime takenAt;
  final String? notes;

  const MedicationLog({
    required this.id,
    required this.reminderId,
    required this.userId,
    required this.status,
    required this.takenAt,
    this.scheduledTime,
    this.notes,
  });

  factory MedicationLog.fromJson(Map<String, dynamic> json) {
    return MedicationLog(
      id: json['id']?.toString() ?? '',
      reminderId: json['reminder_id']?.toString() ?? '',
      userId: json['user_id']?.toString() ?? '',
      status: json['status'] as String? ?? 'taken',
      scheduledTime: json['scheduled_time'] as String?,
      takenAt: DateTime.tryParse(json['taken_at']?.toString() ?? '') ??
          DateTime.now().toUtc(),
      notes: json['notes'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'reminder_id': reminderId,
      'user_id': userId,
      'status': status,
      'scheduled_time': scheduledTime,
      'taken_at': takenAt.toUtc().toIso8601String(),
      'notes': notes,
    };
  }
}

class MedicationReminder {
  final String id;
  final String userId;
  final String medicationName;
  final String? dosage;
  final List<TimeOfDay> times;
  final List<int> days; // 1 = Mon .. 7 = Sun
  final int snoozeMinutes;
  final bool isActive;
  final DateTime createdAt;
  final DateTime updatedAt;
  final List<MedicationLog> logs;

  const MedicationReminder({
    required this.id,
    required this.userId,
    required this.medicationName,
    required this.times,
    required this.days,
    required this.createdAt,
    required this.updatedAt,
    this.dosage,
    this.snoozeMinutes = 15,
    this.isActive = true,
    this.logs = const [],
  });

  List<String> get formattedTimes => times.map(formatTimeOfDay).toList();

  static String formatTimeOfDay(TimeOfDay time) {
    final hh = time.hour.toString().padLeft(2, '0');
    final mm = time.minute.toString().padLeft(2, '0');
    return '$hh:$mm';
  }

  static TimeOfDay parseTimeOfDay(String hhmm) {
    final parts = hhmm.trim().split(':');
    if (parts.length != 2) return const TimeOfDay(hour: 8, minute: 0);
    final hour = int.tryParse(parts[0])?.clamp(0, 23) ?? 8;
    final minute = int.tryParse(parts[1])?.clamp(0, 59) ?? 0;
    return TimeOfDay(hour: hour, minute: minute);
  }

  factory MedicationReminder.fromMedicationItem(
    MedicationItem item, {
    String id = '',
    String userId = '',
  }) {
    final now = DateTime.now().toUtc();
    final parsedTimes = item.reminderTimes.isNotEmpty
        ? item.reminderTimes.map(parseTimeOfDay).toList()
        : const [TimeOfDay(hour: 8, minute: 0)];
    return MedicationReminder(
      id: id,
      userId: userId,
      medicationName: item.name,
      dosage: item.dosage.isNotEmpty ? item.dosage : null,
      times: parsedTimes,
      days: const [1, 2, 3, 4, 5, 6, 7],
      snoozeMinutes: 15,
      isActive: true,
      createdAt: now,
      updatedAt: now,
    );
  }

  factory MedicationReminder.fromJson(Map<String, dynamic> json) {
    final rawTimes = json['times'] as List<dynamic>? ?? const [];
    final rawDays = json['days'] as List<dynamic>? ?? const [1, 2, 3, 4, 5, 6, 7];
    final rawLogs = json['logs'] as List<dynamic>? ?? const [];

    return MedicationReminder(
      id: json['id']?.toString() ?? '',
      userId: json['user_id']?.toString() ?? '',
      medicationName: json['medication_name'] as String? ?? '',
      dosage: json['dosage'] as String?,
      times: rawTimes.map((t) => parseTimeOfDay(t.toString())).toList(),
      days: rawDays.map((d) => int.tryParse(d.toString()) ?? 1).toList(),
      snoozeMinutes: (json['snooze_minutes'] as num?)?.toInt() ?? 15,
      isActive: json['is_active'] as bool? ?? true,
      createdAt: DateTime.tryParse(json['created_at']?.toString() ?? '') ??
          DateTime.now().toUtc(),
      updatedAt: DateTime.tryParse(json['updated_at']?.toString() ?? '') ??
          DateTime.now().toUtc(),
      logs: rawLogs
          .whereType<Map<String, dynamic>>()
          .map(MedicationLog.fromJson)
          .toList(),
    );
  }

  Map<String, dynamic> toCreatePayload() {
    return {
      'medication_name': medicationName,
      if (dosage != null && dosage!.isNotEmpty) 'dosage': dosage,
      'times': formattedTimes,
      'days': days,
      'snooze_minutes': snoozeMinutes,
      'is_active': isActive,
    };
  }

  MedicationReminder copyWith({
    String? id,
    String? userId,
    String? medicationName,
    String? dosage,
    List<TimeOfDay>? times,
    List<int>? days,
    int? snoozeMinutes,
    bool? isActive,
    DateTime? createdAt,
    DateTime? updatedAt,
    List<MedicationLog>? logs,
  }) {
    return MedicationReminder(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      medicationName: medicationName ?? this.medicationName,
      dosage: dosage ?? this.dosage,
      times: times ?? this.times,
      days: days ?? this.days,
      snoozeMinutes: snoozeMinutes ?? this.snoozeMinutes,
      isActive: isActive ?? this.isActive,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      logs: logs ?? this.logs,
    );
  }
}
