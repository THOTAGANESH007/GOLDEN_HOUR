import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../core/theme/app_colors.dart';
import '../../data/notification_models.dart';
import '../../../../core/localization/l10n.dart';

/// One QR scan in the alert log: when, who responded, where, which
/// channels fired, and a "False Alarm?" action for real alerts.
class ScanAlertCard extends StatelessWidget {
  const ScanAlertCard({
    super.key,
    required this.event,
    required this.onMarkFalseAlarm,
  });

  final ScanEventItem event;
  final VoidCallback onMarkFalseAlarm;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isFalse = event.isFalseAlarm;
    final dateStr =
        DateFormat('MMM d, yyyy • h:mm a').format(event.scannedAt.toLocal());
    final mapsUrl = event.googleMapsUrl;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: isFalse
                        ? theme.colorScheme.surfaceContainerHighest
                        : AppColors.errorLight,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    isFalse
                        ? Icons.report_off_rounded
                        : Icons.emergency_rounded,
                    color: isFalse
                        ? theme.colorScheme.onSurfaceVariant
                        : AppColors.error,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        isFalse
                            ? context.l10n.notificationsScanEventFalseAlarm
                            : context.l10n.notificationsEmergencyQrScanned,
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                          color: isFalse
                              ? theme.colorScheme.onSurface
                              : AppColors.error,
                        ),
                      ),
                      Text(
                        dateStr,
                        style: TextStyle(
                          fontSize: 11,
                          color: theme.colorScheme.onSurface
                              .withValues(alpha: 0.6),
                        ),
                      ),
                    ],
                  ),
                ),
                if (isFalse)
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: theme.colorScheme.surfaceContainerHighest,
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(context.l10n.notificationsFalseAlarm,
                        style: const TextStyle(fontSize: 11)),
                  ),
              ],
            ),
            if (event.responderName != null ||
                event.responderHospital != null) ...[
              const SizedBox(height: 10),
              Row(
                children: [
                  const Icon(Icons.local_hospital_outlined, size: 16),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      '${event.responderName ?? "First Responder"} • ${event.responderHospital ?? "En route"}',
                      style: const TextStyle(
                          fontSize: 12, fontWeight: FontWeight.w600),
                    ),
                  ),
                ],
              ),
            ],
            if (mapsUrl != null) ...[
              const SizedBox(height: 6),
              InkWell(
                onTap: () => launchUrl(Uri.parse(mapsUrl)),
                child: Row(
                  children: [
                    const Icon(Icons.location_on_outlined,
                        size: 16, color: AppColors.info),
                    const SizedBox(width: 6),
                    Flexible(
                      child: Text(
                        event.locationArea ??
                            context.l10n.notificationsViewGpsLocationOnGoogle,
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.info,
                          decoration: TextDecoration.underline,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 12),
            const Divider(height: 1),
            const SizedBox(height: 10),
            Row(
              children: [
                Flexible(
                  child: Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: [
                      _ChannelBadge(
                          icon: Icons.sms_outlined,
                          label: 'SMS',
                          sent: event.smsSent),
                      _ChannelBadge(
                          icon: Icons.chat_bubble_outline,
                          label: context.l10n.contactsWhatsApp,
                          sent: event.whatsappSent),
                      _ChannelBadge(
                          icon: Icons.notifications_none,
                          label: 'FCM Push',
                          sent: event.fcmSent),
                    ],
                  ),
                ),
                if (!isFalse)
                  Flexible(
                    child: TextButton(
                      onPressed: onMarkFalseAlarm,
                      style: TextButton.styleFrom(
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                        minimumSize: const Size(48, 40),
                      ),
                      child: Text(
                        context.l10n.notificationsFalseAlarm2,
                        textAlign: TextAlign.end,
                        style: const TextStyle(
                            fontSize: 12, color: AppColors.warning),
                      ),
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _ChannelBadge extends StatelessWidget {
  const _ChannelBadge({
    required this.icon,
    required this.label,
    required this.sent,
  });

  final IconData icon;
  final String label;
  final bool sent;

  @override
  Widget build(BuildContext context) {
    final color = sent ? AppColors.success : Colors.grey;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
      decoration: BoxDecoration(
        color: sent ? AppColors.successLight : Colors.transparent,
        borderRadius: BorderRadius.circular(4),
        border: Border.all(
          color: sent
              ? AppColors.success.withValues(alpha: 0.3)
              : Colors.grey.shade300,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: color),
          const SizedBox(width: 4),
          Flexible(
            child: Text(label,
                style: TextStyle(
                    fontSize: 10, fontWeight: FontWeight.w600, color: color),
                maxLines: 1,
                overflow: TextOverflow.ellipsis),
          ),
        ],
      ),
    );
  }
}
