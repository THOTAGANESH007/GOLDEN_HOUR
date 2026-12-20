import 'dart:convert';
import 'package:flutter/material.dart';

enum InboxCategory {
  sosAlert('sos_alert', 'SOS Alert', Icons.emergency_rounded, '/sos-active'),
  scanEvent(
      'scan_event', 'QR Scan', Icons.qr_code_scanner_rounded, '/scan-history'),
  medicationReminder('medication_reminder', 'Medication',
      Icons.medication_rounded, '/reminders'),
  systemUpdate(
      'system_update', 'System', Icons.system_update_rounded, '/settings'),
  profileNudge('profile_nudge', 'Profile Nudge', Icons.tips_and_updates_rounded,
      '/profile/edit');

  final String apiValue;
  final String label;
  final IconData icon;
  final String routePath;

  const InboxCategory(this.apiValue, this.label, this.icon, this.routePath);

  static InboxCategory fromApi(String raw) {
    for (final val in values) {
      if (val.apiValue == raw) return val;
    }
    return InboxCategory.systemUpdate;
  }
}

class InAppNotificationItem {
  final String id;
  final String userId;
  final String type;
  final String title;
  final String body;
  final Map<String, dynamic> data;
  final bool read;
  final DateTime createdAt;

  const InAppNotificationItem({
    required this.id,
    required this.userId,
    required this.type,
    required this.title,
    required this.body,
    required this.createdAt,
    this.data = const {},
    this.read = false,
  });

  InboxCategory get category => InboxCategory.fromApi(type);

  factory InAppNotificationItem.fromJson(Map<String, dynamic> json) {
    return InAppNotificationItem(
      id: json['id']?.toString() ?? '',
      userId: json['user_id']?.toString() ?? '',
      type: json['type'] as String? ?? 'system_update',
      title: json['title'] as String? ?? 'Notification',
      body: json['body'] as String? ?? '',
      data: json['data'] is Map<String, dynamic>
          ? Map<String, dynamic>.from(json['data'] as Map)
          : const {},
      read: json['read'] as bool? ?? false,
      createdAt: DateTime.tryParse(json['created_at']?.toString() ?? '') ??
          DateTime.now().toUtc(),
    );
  }

  Map<String, dynamic> toSqliteRow() {
    return {
      'id': id,
      'user_id': userId,
      'type': type,
      'title': title,
      'body': body,
      'data_json': jsonEncode(data),
      'is_read': read ? 1 : 0,
      'created_at': createdAt.toUtc().toIso8601String(),
    };
  }

  factory InAppNotificationItem.fromSqliteRow(Map<String, Object?> row) {
    Map<String, dynamic> parsedData = const {};
    final rawData = row['data_json']?.toString();
    if (rawData != null && rawData.isNotEmpty) {
      try {
        final decoded = jsonDecode(rawData);
        if (decoded is Map<String, dynamic>) parsedData = decoded;
      } catch (_) {}
    }
    return InAppNotificationItem(
      id: row['id']?.toString() ?? '',
      userId: row['user_id']?.toString() ?? '',
      type: row['type']?.toString() ?? 'system_update',
      title: row['title']?.toString() ?? '',
      body: row['body']?.toString() ?? '',
      data: parsedData,
      read: (row['is_read'] as int? ?? 0) == 1,
      createdAt: DateTime.tryParse(row['created_at']?.toString() ?? '') ??
          DateTime.now().toUtc(),
    );
  }

  InAppNotificationItem copyWith({bool? read}) {
    return InAppNotificationItem(
      id: id,
      userId: userId,
      type: type,
      title: title,
      body: body,
      data: data,
      read: read ?? this.read,
      createdAt: createdAt,
    );
  }
}

class InboxPageResponse {
  final List<InAppNotificationItem> items;
  final int total;
  final int unreadCount;
  final int page;
  final int pageSize;
  final bool hasMore;

  const InboxPageResponse({
    required this.items,
    required this.total,
    required this.unreadCount,
    required this.page,
    required this.pageSize,
    required this.hasMore,
  });

  factory InboxPageResponse.fromJson(Map<String, dynamic> json) {
    final rawItems = json['items'] as List<dynamic>? ?? const [];
    return InboxPageResponse(
      items: rawItems
          .whereType<Map<String, dynamic>>()
          .map(InAppNotificationItem.fromJson)
          .toList(),
      total: (json['total'] as num?)?.toInt() ?? 0,
      unreadCount: (json['unread_count'] as num?)?.toInt() ?? 0,
      page: (json['page'] as num?)?.toInt() ?? 1,
      pageSize: (json['page_size'] as num?)?.toInt() ?? 20,
      hasMore: json['has_more'] as bool? ?? false,
    );
  }
}
