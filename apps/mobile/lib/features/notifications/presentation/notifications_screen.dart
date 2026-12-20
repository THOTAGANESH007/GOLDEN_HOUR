import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../data/notification_models.dart';
import '../domain/notification_provider.dart';
import 'widgets/compose_push_sheet.dart';
import 'widgets/scan_alert_card.dart';
import '../../../core/localization/l10n.dart';

/// Alert history: every QR scan and which notification channels fired.
class NotificationsScreen extends ConsumerWidget {
  const NotificationsScreen({super.key});

  Future<void> _confirmFalseAlarm(
      BuildContext context, WidgetRef ref, ScanEventItem event) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(context.l10n.notificationsMarkAsFalseAlarm),
        content: Text(
          context.l10n.notificationsThisInformsEmergencyContactsThat,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(context.l10n.contactsCancel),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(context.l10n.notificationsConfirm),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      ref.read(notificationNotifierProvider.notifier).markFalseAlarm(event.id);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final state = ref.watch(notificationNotifierProvider);
    Future<void> reload() =>
        ref.read(notificationNotifierProvider.notifier).loadHistory();

    return Scaffold(
      appBar: AppBar(
        title: Text(context.l10n.notificationsNotificationsAlerts),
        leading: IconButton(
          tooltip: MaterialLocalizations.of(context).backButtonTooltip,
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () => context.pop(),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded),
            tooltip: context.l10n.nearbyRefresh,
            onPressed: reload,
          ),
        ],
      ),
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: reload,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: AppSpacing.screenPadding,
            children: [
              const _ChannelsActiveBanner(),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: () => showComposePushSheet(context),
                icon: const Icon(Icons.send_rounded, size: 18),
                label: Text(context.l10n.notificationsComposeSendFcmPushAlert),
                style: OutlinedButton.styleFrom(
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12)),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Flexible(
                    child: Text(
                      context.l10n.notificationsEmergencyScanLogStateEvents(
                          state.events.length),
                      style: theme.textTheme.titleMedium
                          ?.copyWith(fontWeight: FontWeight.bold),
                    ),
                  ),
                  if (state.isLoading)
                    const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                ],
              ),
              const SizedBox(height: 12),
              if (state.events.isEmpty && !state.isLoading)
                const _NoScansCard()
              else
                for (final event in state.events)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: ScanAlertCard(
                      event: event,
                      onMarkFalseAlarm: () =>
                          _confirmFalseAlarm(context, ref, event),
                    ),
                  ),
              const SizedBox(height: 22),
            ],
          ),
        ),
      ),
    );
  }
}

class _ChannelsActiveBanner extends StatelessWidget {
  const _ChannelsActiveBanner();

  @override
  Widget build(BuildContext context) {
    final onSurface = Theme.of(context).colorScheme.onSurface;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.primary.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.primary.withValues(alpha: 0.2)),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: const BoxDecoration(
                color: AppColors.primary, shape: BoxShape.circle),
            child: const Icon(Icons.notifications_active_rounded,
                color: Colors.white, size: 24),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  context.l10n.notificationsInstantEmergencyAlerting,
                  style: const TextStyle(
                      fontWeight: FontWeight.bold, fontSize: 15),
                ),
                const SizedBox(height: 2),
                Text(
                  context.l10n.notificationsFcmPushAndWhatsappChannels,
                  style: TextStyle(
                      fontSize: 12, color: onSurface.withValues(alpha: 0.75)),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _NoScansCard extends StatelessWidget {
  const _NoScansCard();

  @override
  Widget build(BuildContext context) {
    final onSurface = Theme.of(context).colorScheme.onSurface;
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 32),
        child: Column(
          children: [
            Icon(Icons.history_toggle_off_rounded,
                size: 44, color: onSurface.withValues(alpha: 0.4)),
            const SizedBox(height: 12),
            Text(
              context.l10n.notificationsNoEmergencyScansRecorded,
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
            ),
            const SizedBox(height: 4),
            Text(
              context.l10n.notificationsWhenFirstRespondersOrBystanders,
              textAlign: TextAlign.center,
              style: TextStyle(
                  fontSize: 12, color: onSurface.withValues(alpha: 0.65)),
            ),
          ],
        ),
      ),
    );
  }
}
