import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_colors.dart';
import '../../../shared/widgets/widgets.dart';
import '../data/profile_models.dart';
import '../domain/profile_provider.dart';
import 'contact_groups/broadcast_sheet.dart';
import 'contact_groups/contact_group_card.dart';
import 'contact_groups/group_form_sheet.dart';
import 'contact_groups/group_members_sheet.dart';
import '../../../core/localization/l10n.dart';

/// Safety contact groups (Family, Workplace…) with one-tap emergency
/// broadcasts to everyone or to a single group.
class ContactGroupScreen extends ConsumerStatefulWidget {
  const ContactGroupScreen({super.key});

  @override
  ConsumerState<ContactGroupScreen> createState() => _ContactGroupScreenState();
}

class _ContactGroupScreenState extends ConsumerState<ContactGroupScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(profileNotifierProvider.notifier).fetchContactGroups();
    });
  }

  Future<void> _confirmDelete(ContactGroup group) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(context.l10n.profileDeleteGroup),
        content: Text(
          context.l10n.profileAreYouSureYouWant(group.name),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(context.l10n.contactsCancel),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.error),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(context.l10n.delete),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    final ok = await ref
        .read(profileNotifierProvider.notifier)
        .deleteContactGroup(group.id);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(ok
            ? context.l10n.profileGroupDeleted
            : context.l10n.profileFailedToDeleteGroup),
        backgroundColor: ok ? AppColors.success : AppColors.error,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isLoading =
        ref.watch(profileNotifierProvider.select((s) => s.isLoading));
    final groups =
        ref.watch(profileNotifierProvider.select((s) => s.contactGroups));
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: Text(context.l10n.safetyContactGroups),
        actions: [
          IconButton(
            tooltip: context.l10n.profileAddGroup,
            icon: const Icon(Icons.add_circle_outline_rounded),
            onPressed: () => showGroupFormSheet(context),
          ),
        ],
      ),
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: () => ref
                  .read(profileNotifierProvider.notifier)
                  .fetchContactGroups(),
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  _BroadcastAllBanner(
                    onBroadcast: () => showBroadcastSheet(context),
                  ),
                  const SizedBox(height: 24),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Flexible(
                        child: Text(
                          context.l10n.profileOrganizedSafetyGroupsGroupsLength(
                              groups.length),
                          style: theme.textTheme.titleMedium
                              ?.copyWith(fontWeight: FontWeight.bold),
                        ),
                      ),
                      TextButton.icon(
                        icon: const Icon(Icons.add_rounded, size: 18),
                        label: Text(context.l10n.profileNewGroup),
                        onPressed: () => showGroupFormSheet(context),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  if (groups.isEmpty)
                    EmptyStateWidget(
                      icon: Icons.groups_outlined,
                      title: context.l10n.profileNoContactGroupsCreated,
                      description:
                          context.l10n.profileGroupContactsIntoFamilyWorkplace,
                      buttonLabel: context.l10n.profileCreateFirstGroup,
                      buttonIcon: Icons.add_rounded,
                      onButtonPressed: () => showGroupFormSheet(context),
                    )
                  else
                    for (final group in groups)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 14),
                        child: ContactGroupCard(
                          group: group,
                          onManageMembers: () =>
                              showGroupMembersSheet(context, group),
                          onEdit: () =>
                              showGroupFormSheet(context, group: group),
                          onDelete: () => _confirmDelete(group),
                          onBroadcast: () =>
                              showBroadcastSheet(context, targetGroup: group),
                        ),
                      ),
                ],
              ),
            ),
    );
  }
}

/// "Instant Emergency Alert" card that broadcasts to every contact.
class _BroadcastAllBanner extends StatelessWidget {
  const _BroadcastAllBanner({required this.onBroadcast});

  final VoidCallback onBroadcast;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return AppCard(
      variant: AppCardVariant.tonal,
      tone: AppTone.emergency,
      child: Row(
        children: [
          const IconBadge(
            icon: Icons.emergency_rounded,
            tone: AppTone.emergency,
            size: 44,
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  context.l10n.profileInstantEmergencyAlert,
                  style: theme.textTheme.titleSmall
                      ?.copyWith(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 2),
                Text(
                  context.l10n.profileBroadcastAnAlertToAll,
                  style: theme.textTheme.bodySmall,
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Flexible(
            child: FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.error,
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                minimumSize: const Size(48, 40),
              ),
              onPressed: onBroadcast,
              child: Text(context.l10n.profileBroadcast),
            ),
          ),
        ],
      ),
    );
  }
}
