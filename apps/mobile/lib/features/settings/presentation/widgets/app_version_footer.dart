import 'package:flutter/material.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/localization/l10n.dart';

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
              Flexible(
                child: Text(context.l10n.settingsGoldenHourEverySecondCounts,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: Colors.grey.shade700,
                    ),
                    textAlign: TextAlign.center),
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
                    ? context.l10n.settingsAppVersion
                    : context.l10n.settingsAppVersionInfoVersionBuild(
                        info.version, info.buildNumber),
                style: TextStyle(fontSize: 11, color: Colors.grey.shade500),
              );
            },
          ),
          const SizedBox(height: 4),
          Text(
            context.l10n.settingsDpdpa2023CompliantSecure256,
            style: TextStyle(fontSize: 10, color: Colors.grey.shade400),
          ),
        ],
      ),
    );
  }
}
