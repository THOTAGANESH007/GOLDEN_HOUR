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

/// Account, legal documents, safety shortcuts, appearance and account
/// actions (log out / delete).
class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final phone = ref.watch(authNotifierProvider.select((s) => s.phone));
    final fullName =
        ref.watch(profileNotifierProvider.select((s) => s.profile?.fullName));

    return Scaffold(
      appBar: AppBar(
        title: const Text('Settings & Privacy'),
        leading: IconButton(
          tooltip: 'Back',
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
                phone: phone ?? 'Registered Patient',
                fullName: fullName,
              ),
              const SizedBox(height: 20),
              const SettingsSectionLabel('LEGAL & COMPLIANCE (INDIA DPDPA)'),
              AppListGroup(
                children: [
                  _legalRow(
                    context,
                    title: 'DPDPA 2023 Privacy Policy',
                    subtitle:
                        'Purpose limitation, data minimization, consent records',
                    icon: Icons.shield_outlined,
                    sheetIcon: Icons.shield_rounded,
                    tone: AppTone.success,
                    body: LegalTexts.privacyPolicy,
                  ),
                  _legalRow(
                    context,
                    title: 'Medical Responder Disclaimer',
                    subtitle:
                        'Good Samaritan protection and emergency triage rules',
                    icon: Icons.medical_services_outlined,
                    sheetIcon: Icons.medical_services_rounded,
                    tone: AppTone.emergency,
                    body: LegalTexts.responderDisclaimer,
                  ),
                  _legalRow(
                    context,
                    title: 'Terms of Service',
                    subtitle: 'Golden Hour platform terms and limitations',
                    icon: Icons.description_outlined,
                    sheetIcon: Icons.description_rounded,
                    tone: AppTone.info,
                    body: LegalTexts.termsOfService,
                  ),
                ],
              ),
              const SizedBox(height: 20),
              const SettingsSectionLabel('EMERGENCY SAFETY PROTOCOLS'),
              AppListGroup(
                children: [
                  for (final (title, subtitle, icon, tone, route) in const [
                    (
                      'Offline Emergency Safety Guides',
                      'Step-by-step guidance available without internet',
                      Icons.menu_book_rounded,
                      AppTone.warning,
                      '/guides',
                    ),
                    (
                      'Safety Contact Groups',
                      'Organize contacts & broadcast emergency alerts',
                      Icons.groups_rounded,
                      AppTone.emergency,
                      '/contacts/groups',
                    ),
                    (
                      'Live Emergency Radar & Map',
                      'Real-time responder radar & safe-zone alerts',
                      Icons.radar_rounded,
                      AppTone.info,
                      '/location/map',
                    ),
                    (
                      'Wear OS & Watch Companion',
                      'Pair smartwatch, wrist QR display & SOS trigger',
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
              const SettingsSectionLabel('ACCOUNT ACTIONS'),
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
