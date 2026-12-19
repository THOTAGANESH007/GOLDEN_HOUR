import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/localization/l10n.dart';
import '../../../../shared/widgets/widgets.dart';
import '../../data/profile_models.dart';
import '../../domain/nudge_banner_provider.dart';
import '../emergency_contacts_screen.dart';
import '../widgets/add_contact_sheet.dart';

/// "Finish setup" and "complete your profile" prompts. Shows at most one so
/// Home never opens with a stack of warnings.
class HomeSetupPrompt extends ConsumerWidget {
  const HomeSetupPrompt({super.key, this.profile, this.completion});

  final PatientProfile? profile;
  final ProfileCompletion? completion;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final nudgeDismissed = ref.watch(
      nudgeBannerProvider.select((s) => s.isDismissedWithinCooldown),
    );

    if (profile != null && !profile!.wizardCompleted) {
      return _spaced(InfoBanner(
        tone: AppTone.emergency,
        icon: Icons.assignment_late_outlined,
        title: l.homeSetupTitle,
        message: l.homeSetupMessage,
        actionLabel: l.homeSetupAction,
        onAction: () => context.push('/profile/wizard'),
      ));
    }

    final score = completion?.score;
    if (score != null && score < 80 && !nudgeDismissed) {
      final c = context.tone(AppTone.warning);
      return _spaced(Container(
        key: const Key('profile_nudge_banner'),
        padding: const EdgeInsets.fromLTRB(
            AppSpacing.md, AppSpacing.sm + 4, AppSpacing.sm, AppSpacing.xs),
        decoration: BoxDecoration(
          color: c.background,
          borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
          border: Border.all(color: c.solid.withValues(alpha: 0.20)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.tips_and_updates_rounded, color: c.solid, size: 20),
                const SizedBox(width: AppSpacing.sm + 4),
                Expanded(
                  child: Text(
                    l.homeNudgeMessage,
                    style:
                        context.text.titleSmall?.copyWith(color: c.foreground),
                  ),
                ),
              ],
            ),
            Wrap(
              alignment: WrapAlignment.end,
              spacing: AppSpacing.xs,
              children: [
                TextButton(
                  key: const Key('nudge_later_button'),
                  style: TextButton.styleFrom(foregroundColor: c.foreground),
                  onPressed: () => ref
                      .read(nudgeBannerProvider.notifier)
                      .dismissForSevenDays(),
                  child: Text(l.homeNudgeLater),
                ),
                TextButton(
                  key: const Key('nudge_complete_now_button'),
                  style: TextButton.styleFrom(foregroundColor: c.foreground),
                  onPressed: () => context.push('/profile/edit'),
                  child: Text(l.homeNudgeCompleteNow),
                ),
              ],
            ),
          ],
        ),
      ));
    }
    return const SizedBox.shrink();
  }

  Widget _spaced(Widget banner) => Padding(
        padding: const EdgeInsets.only(bottom: AppSpacing.md),
        child: banner,
      );
}

/// Four shortcuts for the moments that matter, in one row.
class HomeQuickActions extends StatelessWidget {
  const HomeQuickActions({super.key});

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final actions = [
      (
        Icons.local_hospital_rounded,
        l.homeActionNearby,
        AppTone.emergency,
        '/nearby'
      ),
      (
        Icons.medical_services_rounded,
        l.homeActionFirstAid,
        AppTone.success,
        '/guides'
      ),
      (
        Icons.my_location_rounded,
        l.homeActionLocation,
        AppTone.info,
        '/location/map'
      ),
      (
        Icons.picture_as_pdf_rounded,
        l.homeActionHealthReport,
        AppTone.warning,
        '/profile/health-report'
      ),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionHeader(title: l.homeQuickActions),
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final (i, a) in actions.indexed) ...[
                if (i > 0) const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: QuickActionTile(
                    icon: a.$1,
                    label: a.$2,
                    tone: a.$3,
                    onTap: () => context.push(a.$4),
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

/// The first few emergency contacts with one-tap calling.
class HomeContactsPreview extends StatelessWidget {
  const HomeContactsPreview({super.key, required this.contacts});

  final List<EmergencyContact> contacts;

  static const _shown = 3;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionHeader(
          title: l.homeContacts,
          actionLabel: contacts.isEmpty ? null : l.homeSeeAll,
          onAction: contacts.isEmpty ? null : () => context.push('/contacts'),
        ),
        if (contacts.isEmpty)
          AppCard(
            child: Column(
              children: [
                const IconBadge(
                  icon: Icons.contact_emergency_rounded,
                  tone: AppTone.emergency,
                  size: 48,
                ),
                const SizedBox(height: AppSpacing.sm + 4),
                Text(
                  l.homeContactsEmptyTitle,
                  style: context.text.titleSmall,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  l.homeContactsEmptyMessage,
                  style: context.text.bodySmall,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: AppSpacing.md),
                FilledButton.icon(
                  onPressed: () => showAddContactSheet(context),
                  icon: const Icon(Icons.person_add_alt_1_rounded),
                  label: Text(l.contactsAdd),
                ),
              ],
            ),
          )
        else
          AppListGroup(
            children: [
              for (final (i, c) in contacts.take(_shown).indexed)
                EmergencyContactRow(
                  contact: c,
                  isPrimary: i == 0,
                  onTap: () => context.push('/contacts'),
                ),
            ],
          ),
      ],
    );
  }
}
