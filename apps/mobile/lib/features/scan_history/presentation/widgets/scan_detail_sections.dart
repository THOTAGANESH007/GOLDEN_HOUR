import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../core/theme/app_colors.dart';
import '../../data/scan_models.dart';
import '../../../../core/localization/l10n.dart';

/// Header card: real emergency vs false alarm, when it happened and the
/// QR that was scanned.
class ScanStatusBanner extends StatelessWidget {
  const ScanStatusBanner({super.key, required this.event});

  final ScanHistoryItem event;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isFalse = event.isFalseAlarm;
    final accent = isFalse ? AppColors.warning : AppColors.primary;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isFalse
            ? AppColors.warningLight.withValues(alpha: 0.3)
            : AppColors.primaryLight.withValues(alpha: 0.2),
        borderRadius: BorderRadius.circular(16),
        border:
            Border.all(color: accent.withValues(alpha: isFalse ? 0.4 : 0.3)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(color: accent, shape: BoxShape.circle),
            child: Icon(
              isFalse
                  ? Icons.notification_important_rounded
                  : Icons.crisis_alert_rounded,
              color: Colors.white,
              size: 24,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isFalse
                      ? context.l10n.scanHistoryFalseAlarmReported
                      : context.l10n.scanHistoryEmergencyQrScanEvent,
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 15,
                    color: isFalse
                        ? AppColors.warning
                        : theme.colorScheme.onSurface,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  context.l10n
                      .scanHistoryScannedEventRelativetimeEventFormatteddate(
                          event.relativeTime, event.formattedDate),
                  style: TextStyle(
                    fontSize: 12,
                    color: theme.colorScheme.onSurface.withValues(alpha: 0.8),
                  ),
                ),
                const SizedBox(height: 6),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.surfaceContainerHighest
                        .withValues(alpha: 0.5),
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(
                        color:
                            theme.colorScheme.outline.withValues(alpha: 0.25)),
                  ),
                  child: Text(
                    context.l10n.scanHistoryQrUidEventQruid(event.qrUid),
                    style: TextStyle(
                      fontFamily: 'monospace',
                      fontWeight: FontWeight.w700,
                      fontSize: 11,
                      color: theme.colorScheme.onSurface,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Who scanned the QR, from where, and on what device.
class ResponderInfoCard extends StatelessWidget {
  const ResponderInfoCard({super.key, required this.event});

  final ScanHistoryItem event;

  @override
  Widget build(BuildContext context) {
    return _SectionCard(
      icon: Icons.badge_rounded,
      iconColor: AppColors.primary,
      title: context.l10n.scanHistoryResponderIdentification,
      children: [
        _DetailRow(
          icon: Icons.person_outline_rounded,
          label: context.l10n.scanHistoryResponderName,
          value:
              event.responderName ?? context.l10n.scanHistoryResponderAnonymous,
        ),
        const SizedBox(height: 10),
        _DetailRow(
          icon: Icons.local_hospital_outlined,
          label: context.l10n.scanHistoryHospitalStation,
          value: event.responderHospital ?? context.l10n.scanHistoryNotRecorded,
        ),
        const SizedBox(height: 10),
        _DetailRow(
          icon: Icons.devices_rounded,
          label: context.l10n.scanHistoryScannerDevice,
          value: event.deviceType ?? context.l10n.scanHistoryWebBrowser,
        ),
      ],
    );
  }
}

/// Where the scan happened, with copyable coordinates and a maps link.
class IncidentLocationCard extends StatelessWidget {
  const IncidentLocationCard({super.key, required this.event});

  final ScanHistoryItem event;

  Future<void> _openMaps(BuildContext context, String mapsUrl) async {
    final l = context.l10n;
    if (mapsUrl.isEmpty) return;
    final messenger = ScaffoldMessenger.of(context);
    final uri = Uri.parse(mapsUrl);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } else {
      messenger.showSnackBar(
        SnackBar(content: Text(l.scanHistoryCouldNotLaunchMapsApplication)),
      );
    }
  }

  Future<void> _copy(BuildContext context, String text) async {
    final l = context.l10n;
    final messenger = ScaffoldMessenger.of(context);
    await Clipboard.setData(ClipboardData(text: text));
    messenger.showSnackBar(
      SnackBar(content: Text(l.scanHistoryGpsCoordinatesCopiedToClipboard)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final lat = event.latitude;
    final lng = event.longitude;

    return _SectionCard(
      icon: Icons.location_on_rounded,
      iconColor: AppColors.secondary,
      title: context.l10n.scanHistoryIncidentLocation,
      children: [
        _DetailRow(
          icon: Icons.place_rounded,
          label: context.l10n.scanHistoryAreaLocality,
          value: event.displayLocation,
        ),
        if (lat != null && lng != null) ...[
          const SizedBox(height: 10),
          _DetailRow(
            icon: Icons.pin_drop_outlined,
            label: context.l10n.scanHistoryExactCoordinates,
            value: '${lat.toStringAsFixed(5)}, ${lng.toStringAsFixed(5)}',
            trailing: IconButton(
              icon: const Icon(Icons.copy_rounded, size: 16),
              tooltip: context.l10n.scanHistoryCopyCoordinates,
              onPressed: () => _copy(context, '$lat,$lng'),
            ),
          ),
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            child: FilledButton.tonalIcon(
              onPressed: () => _openMaps(context, event.resolvedMapsUrl),
              icon: const Icon(Icons.navigation_rounded),
              label: Text(context.l10n.scanHistoryOpenInGoogleMaps),
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.secondary.withValues(alpha: 0.15),
                foregroundColor: AppColors.secondary,
              ),
            ),
          ),
        ],
      ],
    );
  }
}

/// Whether each alert channel (WhatsApp, push) actually fired.
class DispatchStatusCard extends StatelessWidget {
  const DispatchStatusCard({super.key, required this.event});

  final ScanHistoryItem event;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return _SectionCard(
      icon: Icons.cell_tower_rounded,
      iconColor: AppColors.info,
      title: context.l10n.scanHistoryEmergencyAlertBroadcasts,
      children: [
        _ChannelStatusRow(
          channel: 'WhatsApp',
          sent: event.whatsappSent,
          icon: Icons.chat_bubble_outline_rounded,
          description: context.l10n.scanHistoryLiveLocationMapTraumaAlert,
        ),
        const SizedBox(height: 12),
        _ChannelStatusRow(
          channel: context.l10n.scanHistoryPushChannel,
          sent: event.fcmSent,
          icon: Icons.notifications_active_outlined,
          description: context.l10n.scanHistoryHighPriorityScanAlertDispatched,
        ),
        if (event.notificationSuppressed) ...[
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: AppColors.warning.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(8),
              border:
                  Border.all(color: AppColors.warning.withValues(alpha: 0.3)),
            ),
            child: Row(
              children: [
                const Icon(Icons.info_outline,
                    size: 16, color: AppColors.warning),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    context.l10n.scanHistoryRepeatedScanWithin5Minutes,
                    style: TextStyle(
                      fontSize: 11,
                      color:
                          theme.colorScheme.onSurface.withValues(alpha: 0.85),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

/// Outlined card with an icon + title header and a divider.
class _SectionCard extends StatelessWidget {
  const _SectionCard({
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.children,
  });

  final IconData icon;
  final Color iconColor;
  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
            color: theme.colorScheme.outline.withValues(alpha: 0.15)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Semantics(
              header: true,
              child: Row(
                children: [
                  Icon(icon, color: iconColor, size: 20),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      title,
                      style: const TextStyle(
                          fontWeight: FontWeight.bold, fontSize: 14),
                    ),
                  ),
                ],
              ),
            ),
            const Divider(height: 20),
            ...children,
          ],
        ),
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({
    required this.icon,
    required this.label,
    required this.value,
    this.trailing,
  });

  final IconData icon;
  final String label;
  final String value;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final onSurface = Theme.of(context).colorScheme.onSurface;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 16, color: Theme.of(context).colorScheme.primary),
        const SizedBox(width: 8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label,
                  style: TextStyle(
                      fontSize: 11, color: onSurface.withValues(alpha: 0.65))),
              Text(value,
                  style: TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 13,
                      color: onSurface)),
            ],
          ),
        ),
        if (trailing != null) trailing!,
      ],
    );
  }
}

class _ChannelStatusRow extends StatelessWidget {
  const _ChannelStatusRow({
    required this.channel,
    required this.sent,
    required this.icon,
    required this.description,
  });

  final String channel;
  final bool sent;
  final IconData icon;
  final String description;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final onSurface = theme.colorScheme.onSurface;
    final idleBg =
        theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.5);

    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: sent ? AppColors.success.withValues(alpha: 0.12) : idleBg,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(icon,
              size: 18,
              color:
                  sent ? AppColors.success : onSurface.withValues(alpha: 0.5)),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(channel,
                  style: TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 13,
                      color: onSurface)),
              Text(description,
                  style: TextStyle(
                      fontSize: 11, color: onSurface.withValues(alpha: 0.7))),
            ],
          ),
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: BoxDecoration(
            color: sent ? AppColors.success.withValues(alpha: 0.12) : idleBg,
            borderRadius: BorderRadius.circular(6),
            border: Border.all(
              color: sent
                  ? AppColors.success.withValues(alpha: 0.3)
                  : theme.colorScheme.outline.withValues(alpha: 0.2),
            ),
          ),
          child: Text(
            sent
                ? context.l10n.scanHistoryDelivered
                : context.l10n.scanHistoryNotTriggered,
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.bold,
              color:
                  sent ? AppColors.success : onSurface.withValues(alpha: 0.6),
            ),
          ),
        ),
      ],
    );
  }
}
