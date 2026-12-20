import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_colors.dart';
import '../../data/profile_models.dart';
import '../../domain/profile_provider.dart';
import '../../../../core/localization/l10n.dart';

/// Opens the sheet to tick which emergency contacts belong to [group].
Future<void> showGroupMembersSheet(BuildContext context, ContactGroup group) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => _GroupMembersSheet(group: group),
  );
}

class _GroupMembersSheet extends ConsumerWidget {
  const _GroupMembersSheet({required this.group});

  /// The group as it was when the sheet opened; live membership is read
  /// from the provider so ticks update as soon as the server confirms.
  final ContactGroup group;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final allContacts =
        ref.watch(profileNotifierProvider.select((s) => s.contacts));
    final current = ref.watch(profileNotifierProvider.select((s) =>
        s.contactGroups.where((g) => g.id == group.id).firstOrNull ?? group));
    final memberIds = current.contacts.map((c) => c.id).toSet();

    Future<void> toggle(EmergencyContact c, bool member) async {
      if (c.id == null) return;
      final notifier = ref.read(profileNotifierProvider.notifier);
      if (member) {
        await notifier.addContactToGroup(group.id, c.id!);
      } else {
        await notifier.removeContactFromGroup(group.id, c.id!);
      }
    }

    return Container(
      padding: const EdgeInsets.all(24),
      constraints:
          BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * 0.75),
      decoration: BoxDecoration(
        color: theme.scaffoldBackgroundColor,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  context.l10n.profileManageGroupNameMembers(group.name),
                  style: theme.textTheme.titleMedium
                      ?.copyWith(fontWeight: FontWeight.bold),
                ),
              ),
              IconButton(
                tooltip: MaterialLocalizations.of(context).closeButtonTooltip,
                icon: const Icon(Icons.close_rounded),
                onPressed: () => Navigator.of(context).pop(),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            context.l10n.profileSelectContactsThatBelongTo,
            style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurface.withValues(alpha: 0.6)),
          ),
          const SizedBox(height: 16),
          Expanded(
            child: allContacts.isEmpty
                ? Center(
                    child:
                        Text(context.l10n.profileNoEmergencyContactsFoundAdd),
                  )
                : ListView.separated(
                    itemCount: allContacts.length,
                    separatorBuilder: (_, __) => const Divider(height: 1),
                    itemBuilder: (_, i) {
                      final c = allContacts[i];
                      return CheckboxListTile(
                        title: Text(c.name,
                            style:
                                const TextStyle(fontWeight: FontWeight.w600)),
                        subtitle: Text('${c.relation} • ${c.phone}'),
                        value: memberIds.contains(c.id),
                        activeColor: AppColors.primary,
                        onChanged: (v) => v == null ? null : toggle(c, v),
                      );
                    },
                  ),
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            height: 46,
            child: FilledButton(
              onPressed: () => Navigator.of(context).pop(),
              child: Text(context.l10n.nfcDone),
            ),
          ),
        ],
      ),
    );
  }
}
