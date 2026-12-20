import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/services/analytics_service.dart';
import '../../../../core/theme/app_colors.dart';
import '../../data/profile_models.dart';
import '../../domain/profile_provider.dart';
import '../../../../core/localization/l10n.dart';

/// Opens the emergency broadcast sheet for [targetGroup], or for all
/// contacts when it is null.
Future<void> showBroadcastSheet(BuildContext context,
    {ContactGroup? targetGroup}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => _BroadcastSheet(targetGroup: targetGroup),
  );
}

class _BroadcastSheet extends ConsumerStatefulWidget {
  const _BroadcastSheet({this.targetGroup});

  final ContactGroup? targetGroup;

  @override
  ConsumerState<_BroadcastSheet> createState() => _BroadcastSheetState();
}

class _BroadcastSheetState extends ConsumerState<_BroadcastSheet> {
  final _note = TextEditingController();
  final _address = TextEditingController();
  bool _sending = false;

  @override
  void dispose() {
    _note.dispose();
    _address.dispose();
    super.dispose();
  }

  String? _valueOrNull(TextEditingController c) {
    final v = c.text.trim();
    return v.isEmpty ? null : v;
  }

  Future<void> _send() async {
    final messenger = ScaffoldMessenger.of(context);
    final group = widget.targetGroup;
    setState(() => _sending = true);
    final res = await ref
        .read(profileNotifierProvider.notifier)
        .broadcastEmergencyAlert(
          groupId: group?.id,
          message: _valueOrNull(_note),
          address: _valueOrNull(_address),
        );
    if (!mounted) return;
    setState(() => _sending = false);
    Navigator.of(context).pop();

    if (res != null) {
      ref.read(analyticsServiceProvider).logContactBroadcast(
            groupId: group?.id,
            contactCount: res.whatsappSentCount + res.fcmSentCount,
            urgency: 'high',
          );
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            context.l10n.profileBroadcastSentResWhatsappsentcountWhatsapp(
                res.whatsappSentCount, res.fcmSentCount),
          ),
          backgroundColor: AppColors.success,
        ),
      );
    } else {
      final err = ref.read(profileNotifierProvider).errorMessage;
      messenger.showSnackBar(
        SnackBar(
          content: Text(err ?? context.l10n.profileBroadcastFailed),
          backgroundColor: AppColors.error,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final group = widget.targetGroup;
    final title = group != null
        ? context.l10n.broadcastToGroup(group.name)
        : context.l10n.broadcastToAll;

    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: Container(
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: theme.scaffoldBackgroundColor,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: AppColors.error.withValues(alpha: 0.12),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.campaign_rounded,
                      color: AppColors.error, size: 24),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    title,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: AppColors.error,
                    ),
                  ),
                ),
                IconButton(
                  tooltip: MaterialLocalizations.of(context).closeButtonTooltip,
                  icon: const Icon(Icons.close_rounded),
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              context.l10n.profileSendsAnAutomatedEmergencySafety,
              style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurface.withValues(alpha: 0.7)),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _note,
              decoration: InputDecoration(
                labelText: context.l10n.profileEmergencyNoteOptional,
                hintText: context.l10n.profileEGMinorVehicleMishap,
                prefixIcon: const Icon(Icons.edit_note_rounded),
              ),
              maxLines: 2,
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _address,
              decoration: InputDecoration(
                labelText: context.l10n.profileCurrentLocationLandmarkOptional,
                hintText: context.l10n.profileEGNearMetroStation,
                prefixIcon: const Icon(Icons.place_outlined),
              ),
            ),
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              height: 48,
              child: FilledButton.icon(
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.error,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12)),
                ),
                icon: _sending
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                            strokeWidth: 2, color: Colors.white),
                      )
                    : const Icon(Icons.send_rounded),
                label: Text(_sending
                    ? context.l10n.profileBroadcasting
                    : context.l10n.profileSendEmergencyBroadcast),
                onPressed: _sending ? null : _send,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
