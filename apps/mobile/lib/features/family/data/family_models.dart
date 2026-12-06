import '../../profile/data/profile_models.dart';

class FamilyLink {
  final String id;
  final String userId;
  final String? memberId;
  final String invitedContact;
  final String? invitedName;
  final String role; // 'viewer' | 'guardian'
  final String status; // 'pending' | 'active' | 'declined'
  final DateTime invitedAt;
  final DateTime? acceptedAt;
  final String? inviteUrl;
  final String? ownerName;
  final String? ownerBloodGroup;
  final String? ownerQrUid;

  const FamilyLink({
    required this.id,
    required this.userId,
    required this.invitedContact,
    required this.role,
    required this.status,
    required this.invitedAt,
    this.memberId,
    this.invitedName,
    this.acceptedAt,
    this.inviteUrl,
    this.ownerName,
    this.ownerBloodGroup,
    this.ownerQrUid,
  });

  bool get isPending => status == 'pending';
  bool get isActive => status == 'active';
  bool get isGuardian => role == 'guardian';

  factory FamilyLink.fromJson(Map<String, dynamic> json) {
    return FamilyLink(
      id: json['id']?.toString() ?? '',
      userId: json['user_id']?.toString() ?? '',
      memberId: json['member_id']?.toString(),
      invitedContact: json['invited_contact'] as String? ?? '',
      invitedName: json['invited_name'] as String?,
      role: json['role'] as String? ?? 'viewer',
      status: json['status'] as String? ?? 'pending',
      invitedAt: DateTime.tryParse(json['invited_at']?.toString() ?? '') ??
          DateTime.now().toUtc(),
      acceptedAt: json['accepted_at'] != null
          ? DateTime.tryParse(json['accepted_at'].toString())
          : null,
      inviteUrl: json['invite_url'] as String?,
      ownerName: json['owner_name'] as String?,
      ownerBloodGroup: json['owner_blood_group'] as String?,
      ownerQrUid: json['owner_qr_uid'] as String?,
    );
  }

  FamilyLink copyWith({
    String? id,
    String? userId,
    String? memberId,
    String? invitedContact,
    String? invitedName,
    String? role,
    String? status,
    DateTime? invitedAt,
    DateTime? acceptedAt,
    String? inviteUrl,
    String? ownerName,
    String? ownerBloodGroup,
    String? ownerQrUid,
  }) {
    return FamilyLink(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      memberId: memberId ?? this.memberId,
      invitedContact: invitedContact ?? this.invitedContact,
      invitedName: invitedName ?? this.invitedName,
      role: role ?? this.role,
      status: status ?? this.status,
      invitedAt: invitedAt ?? this.invitedAt,
      acceptedAt: acceptedAt ?? this.acceptedAt,
      inviteUrl: inviteUrl ?? this.inviteUrl,
      ownerName: ownerName ?? this.ownerName,
      ownerBloodGroup: ownerBloodGroup ?? this.ownerBloodGroup,
      ownerQrUid: ownerQrUid ?? this.ownerQrUid,
    );
  }
}

class FamilyScanSummary {
  final String id;
  final String qrUid;
  final DateTime scannedAt;
  final String? locationArea;
  final String? googleMapsUrl;
  final String? responderName;
  final String? responderHospital;

  const FamilyScanSummary({
    required this.id,
    required this.qrUid,
    required this.scannedAt,
    this.locationArea,
    this.googleMapsUrl,
    this.responderName,
    this.responderHospital,
  });

  factory FamilyScanSummary.fromJson(Map<String, dynamic> json) {
    return FamilyScanSummary(
      id: json['id']?.toString() ?? '',
      qrUid: json['qr_uid'] as String? ?? '',
      scannedAt: DateTime.tryParse(json['scanned_at']?.toString() ?? '') ??
          DateTime.now().toUtc(),
      locationArea: json['location_area'] as String?,
      googleMapsUrl: json['google_maps_url'] as String?,
      responderName: json['responder_name'] as String?,
      responderHospital: json['responder_hospital'] as String?,
    );
  }
}

class FamilyLocationSummary {
  final double latitude;
  final double longitude;
  final String timestamp;
  final bool isSharing;

  const FamilyLocationSummary({
    required this.latitude,
    required this.longitude,
    required this.timestamp,
    this.isSharing = true,
  });

  factory FamilyLocationSummary.fromJson(Map<String, dynamic> json) {
    return FamilyLocationSummary(
      latitude: (json['latitude'] as num?)?.toDouble() ?? 0.0,
      longitude: (json['longitude'] as num?)?.toDouble() ?? 0.0,
      timestamp: json['timestamp']?.toString() ?? '',
      isSharing: json['is_sharing'] as bool? ?? true,
    );
  }
}

class FamilySharedProfile {
  final String userId;
  final String role; // 'viewer' | 'guardian'
  final String? qrUid;
  final String? fullName;
  final String? dateOfBirth;
  final String? gender;
  final String? photoUrl;
  final String? bloodGroup;
  final List<String> allergies;
  final List<String> chronicConditions;
  final List<MedicationItem> medications;
  final String? doctorName;
  final String? doctorPhone;
  final List<FamilyScanSummary> recentScans;
  final FamilyLocationSummary? liveLocation;

  const FamilySharedProfile({
    required this.userId,
    required this.role,
    this.qrUid,
    this.fullName,
    this.dateOfBirth,
    this.gender,
    this.photoUrl,
    this.bloodGroup,
    this.allergies = const [],
    this.chronicConditions = const [],
    this.medications = const [],
    this.doctorName,
    this.doctorPhone,
    this.recentScans = const [],
    this.liveLocation,
  });

  bool get isGuardian => role == 'guardian';

  factory FamilySharedProfile.fromJson(Map<String, dynamic> json) {
    final rawAllergies = json['allergies'] as List<dynamic>? ?? const [];
    final rawConditions =
        json['chronic_conditions'] as List<dynamic>? ?? const [];
    final rawMeds = json['medications'] as List<dynamic>? ?? const [];
    final rawScans = json['recent_scans'] as List<dynamic>? ?? const [];

    return FamilySharedProfile(
      userId: json['user_id']?.toString() ?? '',
      role: json['role'] as String? ?? 'viewer',
      qrUid: json['qr_uid'] as String?,
      fullName: json['full_name'] as String?,
      dateOfBirth: json['date_of_birth']?.toString(),
      gender: json['gender'] as String?,
      photoUrl: json['photo_url'] as String?,
      bloodGroup: json['blood_group'] as String?,
      allergies: rawAllergies.map((e) => e.toString()).toList(),
      chronicConditions: rawConditions.map((e) => e.toString()).toList(),
      medications: rawMeds
          .whereType<Map<String, dynamic>>()
          .map(MedicationItem.fromJson)
          .toList(),
      doctorName: json['doctor_name'] as String?,
      doctorPhone: json['doctor_phone'] as String?,
      recentScans: rawScans
          .whereType<Map<String, dynamic>>()
          .map(FamilyScanSummary.fromJson)
          .toList(),
      liveLocation: json['live_location'] is Map<String, dynamic>
          ? FamilyLocationSummary.fromJson(
              json['live_location'] as Map<String, dynamic>,
            )
          : null,
    );
  }
}
