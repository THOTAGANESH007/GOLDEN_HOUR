import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../data/scan_models.dart';
import '../../domain/scan_history_state.dart';
import '../../../../core/localization/l10n.dart';

/// Explains the audit log and shows total / emergency / false-alarm counts.
class ScanSummaryCard extends StatelessWidget {
  const ScanSummaryCard({super.key, required this.state});

  final ScanHistoryState state;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.primary.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.primary.withValues(alpha: 0.25)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.shield_outlined,
                  color: AppColors.primary, size: 20),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  context.l10n.scanHistoryResponderScanAudit,
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: AppColors.primary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            context.l10n.scanHistoryEveryTimeAParamedicOr,
            style: TextStyle(
              fontSize: 12,
              height: 1.4,
              color: theme.colorScheme.onSurface.withValues(alpha: 0.85),
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: _MetricTile(
                  label: context.l10n.scanHistoryTotalScans,
                  value: state.totalCount,
                  icon: Icons.qr_code_scanner_rounded,
                  color: AppColors.primary,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _MetricTile(
                  label: context.l10n.scanHistoryEmergencies,
                  value: state.activeScanCount,
                  icon: Icons.emergency_rounded,
                  color: AppColors.secondary,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _MetricTile(
                  label: context.l10n.scanHistoryFalseAlarms,
                  value: state.falseAlarmCount,
                  icon: Icons.check_circle_outline_rounded,
                  color: AppColors.warning,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _MetricTile extends StatelessWidget {
  const _MetricTile({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
  });

  final String label;
  final int value;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Semantics(
      label: '$label: $value',
      excludeSemantics: true,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
        decoration: BoxDecoration(
          color: theme.colorScheme.surface,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
              color: theme.colorScheme.outline.withValues(alpha: 0.18)),
        ),
        child: Column(
          children: [
            Icon(icon, size: 18, color: color),
            const SizedBox(height: 4),
            Text(
              '$value',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 16,
                color: theme.colorScheme.onSurface,
              ),
            ),
            Text(
              label,
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w500,
                color: theme.colorScheme.onSurface.withValues(alpha: 0.7),
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }
}

/// One scan in the history list: when, where, who, and which alerts fired.
class ScanHistoryCard extends StatelessWidget {
  const ScanHistoryCard({super.key, required this.item, required this.onTap});

  final ScanHistoryItem item;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final onSurface = theme.colorScheme.onSurface;
    final isFalse = item.isFalseAlarm;

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
          color: isFalse
              ? AppColors.warning.withValues(alpha: 0.4)
              : theme.colorScheme.outline.withValues(alpha: 0.18),
        ),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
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
                          ? AppColors.warningLight.withValues(alpha: 0.3)
                          : AppColors.primary.withValues(alpha: 0.1),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      isFalse
                          ? Icons.warning_amber_rounded
                          : Icons.crisis_alert_rounded,
                      size: 18,
                      color: isFalse ? AppColors.warning : AppColors.primary,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(item.formattedDate,
                            style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 13,
                                color: onSurface)),
                        Text(item.relativeTime,
                            style: TextStyle(
                                fontSize: 11,
                                color: onSurface.withValues(alpha: 0.65))),
                      ],
                    ),
                  ),
                  if (isFalse)
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: AppColors.warningLight.withValues(alpha: 0.4),
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(
                            color: AppColors.warning.withValues(alpha: 0.5)),
                      ),
                      child: Text(
                        context.l10n.scanHistoryFalseAlarm,
                        style: const TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                          color: AppColors.warning,
                        ),
                      ),
                    )
                  else
                    Icon(Icons.arrow_forward_ios_rounded,
                        size: 14, color: onSurface.withValues(alpha: 0.4)),
                ],
              ),
              const SizedBox(height: 12),
              Divider(
                  height: 1,
                  color: theme.colorScheme.outline.withValues(alpha: 0.15)),
              const SizedBox(height: 12),
              _IconLine(
                icon: Icons.location_on_outlined,
                iconColor: AppColors.secondary,
                text: item.displayLocation,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                  color: onSurface.withValues(alpha: 0.9),
                ),
              ),
              const SizedBox(height: 6),
              _IconLine(
                icon: Icons.person_outline_rounded,
                iconColor: onSurface.withValues(alpha: 0.6),
                text: item.displayResponder,
                style: TextStyle(
                    fontSize: 12, color: onSurface.withValues(alpha: 0.75)),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      children: [
                        _ChannelBadge(
                          icon: Icons.chat_bubble_outline_rounded,
                          label: context.l10n.contactsWhatsApp,
                          sent: item.whatsappSent,
                        ),
                        _ChannelBadge(
                          icon: Icons.notifications_none_rounded,
                          label: 'FCM Push',
                          sent: item.fcmSent,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    context.l10n.scanHistoryDetails,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: AppColors.primary,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _IconLine extends StatelessWidget {
  const _IconLine({
    required this.icon,
    required this.iconColor,
    required this.text,
    required this.style,
  });

  final IconData icon;
  final Color iconColor;
  final String text;
  final TextStyle style;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 16, color: iconColor),
        const SizedBox(width: 6),
        Expanded(
          child: Text(text,
              style: style, maxLines: 1, overflow: TextOverflow.ellipsis),
        ),
      ],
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
    final theme = Theme.of(context);
    final idle = theme.colorScheme.onSurface;
    final color = sent ? AppColors.success : idle.withValues(alpha: 0.6);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: sent
            ? AppColors.success.withValues(alpha: 0.12)
            : theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.5),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(
          color: sent
              ? AppColors.success.withValues(alpha: 0.3)
              : theme.colorScheme.outline.withValues(alpha: 0.15),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon,
              size: 13,
              color: sent ? AppColors.success : idle.withValues(alpha: 0.5)),
          const SizedBox(width: 4),
          Text(label,
              style: TextStyle(
                  fontSize: 11, fontWeight: FontWeight.w600, color: color)),
        ],
      ),
    );
  }
}
