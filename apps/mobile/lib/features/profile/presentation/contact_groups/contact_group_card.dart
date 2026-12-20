import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../shared/widgets/widgets.dart';
import '../../data/profile_models.dart';
import '../../../../core/localization/l10n.dart';

/// One safety group: name, description, member chips, a menu (members,
/// edit, delete) and quick Members / Broadcast buttons.
class ContactGroupCard extends StatelessWidget {
  const ContactGroupCard({
    super.key,
    required this.group,
    required this.onManageMembers,
    required this.onEdit,
    required this.onDelete,
    required this.onBroadcast,
  });

  final ContactGroup group;
  final VoidCallback onManageMembers;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final VoidCallback onBroadcast;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurface;
    final description = group.description;

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const IconBadge(
                icon: Icons.folder_shared_rounded,
                tone: AppTone.emergency,
                size: 36,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  group.name,
                  style: theme.textTheme.titleMedium
                      ?.copyWith(fontWeight: FontWeight.bold),
                ),
              ),
              PopupMenuButton<VoidCallback>(
                icon: const Icon(Icons.more_vert_rounded),
                onSelected: (action) => action(),
                itemBuilder: (_) => [
                  _menuItem(onManageMembers, Icons.person_add_outlined,
                      context.l10n.groupMenuManageMembers),
                  _menuItem(
                      onEdit, Icons.edit_outlined, context.l10n.groupMenuEdit),
                  _menuItem(onDelete, Icons.delete_outline,
                      context.l10n.groupMenuDelete,
                      color: AppColors.error),
                ],
              ),
            ],
          ),
          if (description != null && description.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              description,
              style: theme.textTheme.bodySmall
                  ?.copyWith(color: muted.withValues(alpha: 0.65)),
            ),
          ],
          const SizedBox(height: 12),
          if (group.contacts.isEmpty)
            Text(
              context.l10n.profileNoMembersAssignedYet,
              style: theme.textTheme.bodySmall?.copyWith(
                fontStyle: FontStyle.italic,
                color: muted.withValues(alpha: 0.4),
              ),
            )
          else
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                for (final c in group.contacts)
                  Chip(
                    avatar: CircleAvatar(
                      backgroundColor: AppColors.primary.withValues(alpha: 0.2),
                      child: Text(
                        c.name.isNotEmpty ? c.name[0].toUpperCase() : '?',
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                          color: AppColors.primary,
                        ),
                      ),
                    ),
                    label: Text('${c.name} (${c.relation})',
                        style: const TextStyle(fontSize: 12)),
                    padding: EdgeInsets.zero,
                    visualDensity: VisualDensity.compact,
                  ),
              ],
            ),
          const SizedBox(height: 14),
          const Divider(height: 1),
          const SizedBox(height: 8),
          SizedBox(
            width: double.infinity,
            child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 8,
              runSpacing: 4,
              children: [
                TextButton.icon(
                  icon: const Icon(Icons.people_outline, size: 16),
                  label: Text(context.l10n.profileMembersGroupContactsLength(
                      group.contacts.length)),
                  onPressed: onManageMembers,
                ),
                OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.error,
                    side: const BorderSide(color: AppColors.error),
                    padding:
                        const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  ),
                  icon: const Icon(Icons.campaign_outlined, size: 16),
                  label: Text(context.l10n.profileBroadcast),
                  onPressed: onBroadcast,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  PopupMenuItem<VoidCallback> _menuItem(
    VoidCallback action,
    IconData icon,
    String label, {
    Color? color,
  }) {
    return PopupMenuItem(
      value: action,
      child: Row(
        children: [
          Icon(icon, size: 18, color: color),
          const SizedBox(width: 8),
          Text(label, style: color == null ? null : TextStyle(color: color)),
        ],
      ),
    );
  }
}
