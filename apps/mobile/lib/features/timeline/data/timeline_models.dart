import 'package:flutter/material.dart';

enum TimelineEventType {
  profileUpdate('PROFILE_UPDATE', 'Profile', '🩺', Icons.medical_information_rounded),
  documentUpload('DOCUMENT_UPLOAD', 'Document', '📄', Icons.description_rounded),
  qrScan('QR_SCAN', 'QR Scan', '📱', Icons.qr_code_scanner_rounded),
  sosTrigger('SOS_TRIGGER', 'SOS', '🚨', Icons.emergency_rounded),
  medicationChange('MEDICATION_CHANGE', 'Medication', '💊', Icons.medication_rounded);

  final String apiValue;
  final String label;
  final String emoji;
  final IconData icon;

  const TimelineEventType(this.apiValue, this.label, this.emoji, this.icon);

  static TimelineEventType fromApi(String raw) {
    for (final val in values) {
      if (val.apiValue == raw) return val;
    }
    return TimelineEventType.profileUpdate;
  }
}

class TimelineEvent {
  final String id;
  final TimelineEventType eventType;
  final String title;
  final String description;
  final DateTime timestamp;
  final String? sourceId;
  final Map<String, dynamic> metadata;

  const TimelineEvent({
    required this.id,
    required this.eventType,
    required this.title,
    required this.description,
    required this.timestamp,
    this.sourceId,
    this.metadata = const {},
  });

  factory TimelineEvent.fromJson(Map<String, dynamic> json) {
    return TimelineEvent(
      id: json['id']?.toString() ?? '',
      eventType: TimelineEventType.fromApi(json['event_type']?.toString() ?? ''),
      title: json['title'] as String? ?? 'Safety Event',
      description: json['description'] as String? ?? '',
      timestamp: DateTime.tryParse(json['timestamp']?.toString() ?? '') ??
          DateTime.now().toUtc(),
      sourceId: json['source_id']?.toString(),
      metadata: json['metadata'] is Map<String, dynamic>
          ? Map<String, dynamic>.from(json['metadata'] as Map)
          : const {},
    );
  }
}

class TimelinePage {
  final List<TimelineEvent> items;
  final int total;
  final int page;
  final int perPage;
  final bool hasMore;

  const TimelinePage({
    required this.items,
    required this.total,
    required this.page,
    required this.perPage,
    required this.hasMore,
  });

  factory TimelinePage.fromJson(Map<String, dynamic> json) {
    final rawItems = json['items'] as List<dynamic>? ?? const [];
    return TimelinePage(
      items: rawItems
          .whereType<Map<String, dynamic>>()
          .map(TimelineEvent.fromJson)
          .toList(),
      total: (json['total'] as num?)?.toInt() ?? 0,
      page: (json['page'] as num?)?.toInt() ?? 1,
      perPage: (json['per_page'] as num?)?.toInt() ?? 20,
      hasMore: json['has_more'] as bool? ?? false,
    );
  }
}
