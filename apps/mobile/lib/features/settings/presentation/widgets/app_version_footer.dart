import 'package:flutter/material.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../../../../core/theme/app_colors.dart';

/// Tagline plus the real app version and build number (read from the
/// installed package, so it can't drift from pubspec.yaml).
class AppVersionFooter extends StatelessWidget {
  const AppVersionFooter({super.key});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.favorite_rounded,
                  color: AppColors.primary, size: 16),
              const SizedBox(width: 6),
              Text(
                'Golden Hour — Every Second Counts',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color: Colors.grey.shade700,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          FutureBuilder<PackageInfo>(
            future: PackageInfo.fromPlatform(),
            builder: (context, snap) {
              final info = snap.data;
              return Text(
                info == null
                    ? 'App Version'
                    : 'App Version ${info.version} (Build ${info.buildNumber})',
                style: TextStyle(fontSize: 11, color: Colors.grey.shade500),
              );
            },
          ),
          const SizedBox(height: 4),
          Text(
            'DPDPA 2023 Compliant • Secure 256-bit AES Vault',
            style: TextStyle(fontSize: 10, color: Colors.grey.shade400),
          ),
        ],
      ),
    );
  }
}
