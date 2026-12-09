import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/localization/l10n.dart';
import '../../features/auth/domain/auth_provider.dart';
import '../../features/profile/domain/profile_provider.dart';
import '../../shared/widgets/widgets.dart';
import 'hub_page.dart';

/// Account tab: the user's identity, the people around them, notifications,
/// privacy and app settings.
class AccountTab extends ConsumerWidget {
  const AccountTab({super.key});

  static List<HubSection> sections(AppLocalizations l) => [
        HubSection(title: l.hubSectionPeople, items: [
          HubItem(
            title: l.hubEmergencyContacts,
            subtitle: l.hubEmergencyContactsSubtitle,
            icon: Icons.contact_phone_rounded,
            tone: AppTone.emergency,
            route: '/contacts/groups',
          ),
          HubItem(
            title: l.hubFamily,
            subtitle: l.hubFamilySubtitle,
            icon: Icons.family_restroom_rounded,
            tone: AppTone.info,
            route: '/family',
          ),
        ]),
        HubSection(title: l.hubSectionNotifications, items: [
          HubItem(
            title: l.hubInbox,
            subtitle: l.hubInboxSubtitle,
            icon: Icons.inbox_rounded,
            route: '/notifications/inbox',
          ),
          HubItem(
            title: l.hubAlertHistory,
            subtitle: l.hubAlertHistorySubtitle,
            icon: Icons.mark_chat_read_rounded,
            tone: AppTone.success,
            route: '/notifications',
          ),
        ]),
        HubSection(title: l.hubSectionPrivacy, items: [
          HubItem(
            title: l.hubPrivacy,
            subtitle: l.hubPrivacySubtitle,
            icon: Icons.lock_rounded,
            tone: AppTone.success,
            route: '/profile/privacy',
          ),
        ]),
        HubSection(title: l.hubSectionCommunity, items: [
          HubItem(
            title: l.hubForum,
            subtitle: l.hubForumSubtitle,
            icon: Icons.forum_rounded,
            tone: AppTone.info,
            route: '/forum',
          ),
        ]),
        HubSection(title: l.hubSectionApp, items: [
          HubItem(
            title: l.hubSettings,
            subtitle: l.hubSettingsSubtitle,
            icon: Icons.settings_rounded,
            tone: AppTone.neutral,
            route: '/settings',
          ),
        ]),
      ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final profile =
        ref.watch(profileNotifierProvider.select((s) => s.profile));
    final phone = ref.watch(authNotifierProvider.select((s) => s.phone));
    final name = (profile?.fullName?.trim().isNotEmpty ?? false)
        ? profile!.fullName!.trim()
        : l.hubYourProfile;

    return HubPage(
      title: l.tabAccount,
      header: AppCard(
        onTap: () => context.push('/profile/edit'),
        semanticLabel: '$name, ${l.hubEditProfile}',
        child: Row(
          children: [
            AppAvatar(name: name, imageUrl: profile?.photoUrl, size: 56),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(name,
                      style: context.text.titleMedium,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis),
                  if (phone != null && phone.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(phone, style: context.text.bodySmall),
                  ],
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    l.hubEditProfile,
                    style: context.text.labelMedium
                        ?.copyWith(color: context.colors.primary),
                  ),
                ],
              ),
            ),
            Icon(Icons.chevron_right_rounded, color: context.tokens.textMuted),
          ],
        ),
      ),
      sections: sections(l),
      onOpen: (route) => context.push(route),
    );
  }
}
