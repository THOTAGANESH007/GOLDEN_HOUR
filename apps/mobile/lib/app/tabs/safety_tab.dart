import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/localization/l10n.dart';
import '../../shared/widgets/widgets.dart';
import 'hub_page.dart';

/// Safety tab: getting help now, and being prepared before it's needed.
class SafetyTab extends StatelessWidget {
  const SafetyTab({super.key});

  static List<HubSection> sections(AppLocalizations l) => [
        HubSection(title: l.hubSectionGetHelp, items: [
          HubItem(
            title: l.hubNearby,
            subtitle: l.hubNearbySubtitle,
            icon: Icons.local_hospital_rounded,
            tone: AppTone.emergency,
            route: '/nearby',
          ),
          HubItem(
            title: l.hubLiveLocation,
            subtitle: l.hubLiveLocationSubtitle,
            icon: Icons.my_location_rounded,
            tone: AppTone.info,
            route: '/location/map',
          ),
          HubItem(
            title: l.hubAiGuidance,
            subtitle: l.hubAiGuidanceSubtitle,
            icon: Icons.support_agent_rounded,
            route: '/ai-guidance',
          ),
        ]),
        HubSection(title: l.hubSectionBePrepared, items: [
          HubItem(
            title: l.hubGuides,
            subtitle: l.hubGuidesSubtitle,
            icon: Icons.menu_book_rounded,
            tone: AppTone.success,
            route: '/guides',
          ),
          HubItem(
            title: l.hubNfcTag,
            subtitle: l.hubNfcTagSubtitle,
            icon: Icons.nfc_rounded,
            tone: AppTone.neutral,
            route: '/nfc/write',
          ),
          HubItem(
            title: l.hubSmartwatch,
            subtitle: l.hubSmartwatchSubtitle,
            icon: Icons.watch_rounded,
            tone: AppTone.neutral,
            route: '/wearable',
          ),
        ]),
        HubSection(title: l.hubSectionActivity, items: [
          HubItem(
            title: l.hubScanHistory,
            subtitle: l.hubScanHistorySubtitle,
            icon: Icons.history_rounded,
            tone: AppTone.info,
            route: '/scan-history',
          ),
        ]),
      ];

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return HubPage(
      title: l.tabSafety,
      subtitle: l.hubSafetySubtitle,
      header: InfoBanner(
        tone: AppTone.emergency,
        icon: Icons.sos_rounded,
        message: l.hubSosHint,
      ),
      sections: sections(l),
      onOpen: (route) => context.push(route),
    );
  }
}
