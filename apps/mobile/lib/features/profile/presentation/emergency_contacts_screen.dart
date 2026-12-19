import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/localization/l10n.dart';
import '../../../shared/widgets/widgets.dart';
import '../data/profile_models.dart';
import '../domain/profile_provider.dart';
import 'widgets/add_contact_sheet.dart';

/// All emergency contacts: call, remove, add, and a link to contact groups.
class EmergencyContactsScreen extends ConsumerWidget {
  const EmergencyContactsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final contacts =
        ref.watch(profileNotifierProvider.select((s) => s.contacts));
    final atLimit = contacts.length >= maxEmergencyContacts;

    return Scaffold(
      appBar: AppBar(title: Text(l.contactsTitle)),
      floatingActionButton: atLimit
          ? null
          : FloatingActionButton.extended(
              onPressed: () => showAddContactSheet(context),
              icon: const Icon(Icons.person_add_alt_1_rounded),
              label: Text(l.contactsAdd),
            ),
      body: RefreshIndicator(
        onRefresh: () =>
            ref.read(profileNotifierProvider.notifier).loadProfileData(),
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(
              AppSpacing.gutter, AppSpacing.sm, AppSpacing.gutter, 104),
          children: [
            Text(
              l.contactsSubtitle(contacts.length, maxEmergencyContacts),
              style: context.text.bodyMedium
                  ?.copyWith(color: context.colors.onSurfaceVariant),
            ),
            const SizedBox(height: AppSpacing.md),
            if (atLimit) ...[
              InfoBanner(
                message: l.contactsLimitReached(maxEmergencyContacts),
              ),
              const SizedBox(height: AppSpacing.md),
            ],
            if (contacts.isEmpty)
              EmptyStateWidget(
                icon: Icons.contact_emergency_rounded,
                title: l.homeContactsEmptyTitle,
                description: l.homeContactsEmptyMessage,
                buttonLabel: l.contactsAdd,
                buttonIcon: Icons.person_add_alt_1_rounded,
                onButtonPressed: () => showAddContactSheet(context),
              )
            else
              AppListGroup(
                children: [
                  for (final (i, c) in contacts.indexed)
                    EmergencyContactRow(
                      contact: c,
                      isPrimary: i == 0,
                      onRemove: c.id == null
                          ? null
                          : () => _confirmRemove(context, ref, c),
                    ),
                ],
              ),
            const SizedBox(height: AppSpacing.sectionGap),
            AppListGroup(
              children: [
                AppListRow(
                  title: l.contactsGroups,
                  subtitle: l.hubEmergencyContactsSubtitle,
                  icon: Icons.groups_rounded,
                  onTap: () => context.push('/contacts/groups'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _confirmRemove(
      BuildContext context, WidgetRef ref, EmergencyContact contact) async {
    final l = context.l10n;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l.contactsRemoveTitle),
        content: Text(l.contactsRemoveMessage(contact.name)),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(l.contactsCancel),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: context.tokens.emergency,
              foregroundColor: context.tokens.onEmergency,
            ),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(l.contactsRemoveConfirm),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;

    final ok = await ref
        .read(profileNotifierProvider.notifier)
        .deleteEmergencyContact(contact.id!);
    if (!context.mounted) return;
    final err = ref.read(profileNotifierProvider).errorMessage;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(ok
          ? l.contactsRemoved(contact.name)
          : (err ?? l.contactsRemoveFailed)),
    ));
  }
}

/// One contact: avatar, name, relation and phone, and a call button (plus a
/// remove button when [onRemove] is set). Shared by Home and this screen.
class EmergencyContactRow extends StatelessWidget {
  const EmergencyContactRow({
    super.key,
    required this.contact,
    this.isPrimary = false,
    this.onRemove,
    this.onTap,
  });

  final EmergencyContact contact;
  final bool isPrimary;
  final VoidCallback? onRemove;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final details = [
      if (isPrimary) l.homePrimary,
      relationLabel(l, contact.relation),
      contact.phone,
    ].join(' · ');

    return AppListRow(
      title: contact.name,
      subtitle: details,
      leading: AppAvatar(name: contact.name, size: 40),
      onTap: onTap,
      showChevron: false,
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton(
            tooltip: l.contactsCall(contact.name),
            icon: Icon(Icons.call_rounded, color: context.tokens.success),
            onPressed: () => launchUrl(Uri.parse('tel:${contact.phone}')),
          ),
          if (onRemove != null)
            IconButton(
              tooltip: l.contactsRemove(contact.name),
              icon: Icon(Icons.delete_outline_rounded,
                  color: context.tokens.textMuted),
              onPressed: onRemove,
            ),
        ],
      ),
    );
  }
}
