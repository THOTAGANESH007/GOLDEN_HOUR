import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/localization/l10n.dart';

class PersonalizedQrCard extends StatelessWidget {
  final String fullName;
  final String bloodGroup;
  final String qrUid;
  final String qrUrl;
  final String? photoUrl;
  final bool showPhoto;
  final ImageProvider? avatarOverride;

  const PersonalizedQrCard({
    super.key,
    required this.fullName,
    required this.bloodGroup,
    required this.qrUid,
    required this.qrUrl,
    this.photoUrl,
    this.showPhoto = true,
    this.avatarOverride,
  });

  @override
  Widget build(BuildContext context) {
    final hasPhoto =
        showPhoto && (avatarOverride != null || (photoUrl?.isNotEmpty == true));
    final initial =
        fullName.trim().isNotEmpty ? fullName.trim()[0].toUpperCase() : 'P';

    return Container(
      key: const Key('personalized_qr_card'),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColors.primary.withValues(alpha: 0.2)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.06),
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Header with photo avatar + name + blood group
          Row(
            children: [
              CircleAvatar(
                key: const Key('personalized_qr_avatar'),
                radius: 28,
                backgroundColor: AppColors.primaryLight,
                backgroundImage: avatarOverride ??
                    (hasPhoto ? NetworkImage(photoUrl!) : null),
                onBackgroundImageError: hasPhoto ? (_, __) {} : null,
                child: hasPhoto
                    ? null
                    : Text(
                        initial,
                        style: const TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                          color: AppColors.primary,
                        ),
                      ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      fullName,
                      style: const TextStyle(
                        color: Color(0xFF1A202C),
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                    Text(
                      context.l10n.qrIdQruid(qrUid),
                      style: const TextStyle(
                        color: Colors.black54,
                        fontFamily: 'monospace',
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: AppColors.primary,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  bloodGroup,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w900,
                    fontSize: 15,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          QrImageView(
            data: qrUrl,
            version: QrVersions.auto,
            size: 200.0,
            backgroundColor: Colors.white,
            eyeStyle: const QrEyeStyle(
              eyeShape: QrEyeShape.square,
              color: Color(0xFF1A202C),
            ),
            dataModuleStyle: const QrDataModuleStyle(
              dataModuleShape: QrDataModuleShape.square,
              color: Color(0xFF1A202C),
            ),
          ),
          const SizedBox(height: 10),
          Text(
            context.l10n.qrScanForEmergencyMedicalProfile,
            style: const TextStyle(
              color: AppColors.primary,
              fontSize: 11,
              fontWeight: FontWeight.bold,
              letterSpacing: 0.8,
            ),
          ),
        ],
      ),
    );
  }
}
