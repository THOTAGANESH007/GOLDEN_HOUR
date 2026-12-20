import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/localization/l10n.dart';
import '../../shared/widgets/widgets.dart';
import 'hub_page.dart';

/// Health tab: the user's medical profile, records and ongoing care.
class HealthTab extends StatelessWidget {
  const HealthTab({super.key});

  static List<HubSection> sections(AppLocalizations l) => [
        HubSection(title: l.hubSectionMedicalProfile, items: [
          HubItem(
            title: l.hubMedicalDetails,
            subtitle: l.hubMedicalDetailsSubtitle,
            icon: Icons.monitor_heart_rounded,
            tone: AppTone.emergency,
            route: '/profile/wizard',
          ),
          HubItem(
            title: l.hubEmergencyIdCard,
            subtitle: l.hubEmergencyIdCardSubtitle,
            icon: Icons.badge_rounded,
            route: '/id-card',
          ),
          HubItem(
            title: l.hubInsurance,
            subtitle: l.hubInsuranceSubtitle,
            icon: Icons.health_and_safety_rounded,
            tone: AppTone.success,
            route: '/profile/insurance',
          ),
        ]),
        HubSection(title: l.hubSectionRecords, items: [
          HubItem(
            title: l.hubDocuments,
            subtitle: l.hubDocumentsSubtitle,
            icon: Icons.folder_rounded,
            tone: AppTone.info,
            route: '/documents',
          ),
          HubItem(
            title: l.hubHealthReport,
            subtitle: l.hubHealthReportSubtitle,
            icon: Icons.picture_as_pdf_rounded,
            tone: AppTone.info,
            route: '/profile/health-report',
          ),
          HubItem(
            title: l.hubTimeline,
            subtitle: l.hubTimelineSubtitle,
            icon: Icons.timeline_rounded,
            tone: AppTone.neutral,
            route: '/timeline',
          ),
        ]),
        HubSection(title: l.hubSectionCare, items: [
          HubItem(
            title: l.hubReminders,
            subtitle: l.hubRemindersSubtitle,
            icon: Icons.medication_rounded,
            tone: AppTone.warning,
            route: '/reminders',
          ),
        ]),
      ];

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return HubPage(
      title: l.tabHealth,
      subtitle: l.hubHealthSubtitle,
      sections: sections(l),
      onOpen: (route) => context.push(route),
    );
  }
}
