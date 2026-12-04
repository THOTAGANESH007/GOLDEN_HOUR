class SosEventModel {
  final String id;
  final String userId;
  final double? lat;
  final double? lon;
  final int? batteryPercent;
  final String? profileLink;
  final String? mapsUrl;
  final String status;
  final DateTime triggeredAt;
  final DateTime? resolvedAt;
  final int graceSecondsRemaining;
  final int notifiedContacts;

  const SosEventModel({
    required this.id,
    required this.userId,
    this.lat,
    this.lon,
    this.batteryPercent,
    this.profileLink,
    this.mapsUrl,
    required this.status,
    required this.triggeredAt,
    this.resolvedAt,
    this.graceSecondsRemaining = 0,
    this.notifiedContacts = 0,
  });

  factory SosEventModel.fromJson(Map<String, dynamic> json) {
    return SosEventModel(
      id: json['id']?.toString() ?? '',
      userId: json['user_id']?.toString() ?? '',
      lat: (json['lat'] as num?)?.toDouble(),
      lon: (json['lon'] as num?)?.toDouble(),
      batteryPercent: (json['battery_percent'] as num?)?.toInt(),
      profileLink: json['profile_link'] as String?,
      mapsUrl: json['maps_url'] as String?,
      status: json['status'] as String? ?? 'active',
      triggeredAt: json['triggered_at'] != null
          ? DateTime.parse(json['triggered_at'].toString()).toUtc()
          : DateTime.now().toUtc(),
      resolvedAt: json['resolved_at'] != null
          ? DateTime.tryParse(json['resolved_at'].toString())?.toUtc()
          : null,
      graceSecondsRemaining:
          (json['grace_seconds_remaining'] as num?)?.toInt() ?? 0,
      notifiedContacts: (json['notified_contacts'] as num?)?.toInt() ?? 0,
    );
  }
}

