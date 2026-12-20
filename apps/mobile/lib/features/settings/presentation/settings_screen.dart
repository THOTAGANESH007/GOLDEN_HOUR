import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../shared/widgets/widgets.dart';
import '../../auth/domain/auth_provider.dart';
import '../../profile/domain/profile_provider.dart';
import 'widgets/account_actions_card.dart';
import 'widgets/app_version_footer.dart';
import 'widgets/appearance_section.dart';
import 'widgets/legal_info_sheet.dart';
import 'widgets/settings_account_card.dart';
import '../../../core/localization/l10n.dart';

/// Account, legal documents, safety shortcuts, appearance and account
/// actions (log out / delete).
class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final phone = ref.watch(authNotifierProvider.select((s) => s.phone));
    final fullName =
        ref.watch(profileNotifierProvider.select((s) => s.profile?.fullName));

    return Scaffold(
      appBar: AppBar(
        title: Text(context.l10n.settingsTitle),
        leading: IconButton(
          tooltip: context.l10n.settingsBack,
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () => context.pop(),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: AppSpacing.screenPadding,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SettingsAccountCard(
                phone: phone ?? l.settingsRegisteredPatient,
                fullName: fullName,
              ),
              const SizedBox(height: 20),
              SettingsSectionLabel(l.legalAndCompliance),
              AppListGroup(
                children: [
                  _legalRow(
                    context,
                    title: context.l10n.dpdpaPolicyTitle,
                    subtitle: context.l10n.dpdpaPolicySubtitle,
                    icon: Icons.shield_outlined,
                    sheetIcon: Icons.shield_rounded,
                    tone: AppTone.success,
                    body: l.legalPrivacyPolicyBody,
                  ),
                  _legalRow(
                    context,
                    title: context.l10n.settingsMedicalResponderDisclaimer,
                    subtitle: context
                        .l10n.settingsGoodSamaritanProtectionAndEmergency,
                    icon: Icons.medical_services_outlined,
                    sheetIcon: Icons.medical_services_rounded,
                    tone: AppTone.emergency,
                    body: l.legalResponderDisclaimerBody,
                  ),
                  _legalRow(
                    context,
                    title: context.l10n.termsOfService,
                    subtitle: context.l10n.termsOfServiceSubtitle,
                    icon: Icons.description_outlined,
                    sheetIcon: Icons.description_rounded,
                    tone: AppTone.info,
                    body: l.legalTermsBody,
                  ),
                ],
              ),
              const SizedBox(height: 20),
              SettingsSectionLabel(l.emergencySafetyProtocols),
              AppListGroup(
                children: [
                  for (final (title, subtitle, icon, tone, route) in [
                    (
                      l.offlineSafetyGuides,
                      l.offlineSafetyGuidesSubtitle,
                      Icons.menu_book_rounded,
                      AppTone.warning,
                      '/guides',
                    ),
                    (
                      l.safetyContactGroups,
                      l.safetyContactGroupsSubtitle,
                      Icons.groups_rounded,
                      AppTone.emergency,
                      '/contacts/groups',
                    ),
                    (
                      l.liveEmergencyRadar,
                      l.liveEmergencyRadarSubtitle,
                      Icons.radar_rounded,
                      AppTone.info,
                      '/location/map',
                    ),
                    (
                      l.settingsWearOsCompanion,
                      l.settingsWearOsCompanionSubtitle,
                      Icons.watch_rounded,
                      AppTone.emergency,
                      '/wearable',
                    ),
                  ])
                    AppListRow(
                      title: title,
                      subtitle: subtitle,
                      icon: icon,
                      tone: tone,
                      onTap: () => context.push(route),
                    ),
                ],
              ),
              const SizedBox(height: 20),
              const AppearanceSection(),
              const SizedBox(height: 20),
              SettingsSectionLabel(l.accountActions),
              const AccountActionsCard(),
              const SizedBox(height: 32),
              const AppVersionFooter(),
              const SizedBox(height: 32),
            ],
          ),
        ),
      ),
    );
  }

  Widget _legalRow(
    BuildContext context, {
    required String title,
    required String subtitle,
    required IconData icon,
    required IconData sheetIcon,
    required AppTone tone,
    required String body,
  }) {
    return AppListRow(
      title: title,
      subtitle: subtitle,
      icon: icon,
      tone: tone,
      onTap: () => showLegalInfoSheet(
        context,
        title: title,
        icon: sheetIcon,
        body: body,
      ),
    );
  }
}
