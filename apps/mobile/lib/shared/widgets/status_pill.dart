import 'package:flutter/material.dart';

import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_tokens.dart';

enum StatusPillType { success, warning, error, info, neutral }

/// Small status label ("Active", "Delivered", "Expired"…).
class StatusPill extends StatelessWidget {
  final String label;
  final IconData? icon;
  final StatusPillType type;
  final bool isSolid;

  const StatusPill({
    super.key,
    required this.label,
    this.icon,
    this.type = StatusPillType.info,
    this.isSolid = false,
  });

  AppTone get _tone => switch (type) {
        StatusPillType.success => AppTone.success,
        StatusPillType.warning => AppTone.warning,
        StatusPillType.error => AppTone.error,
        StatusPillType.info => AppTone.info,
        StatusPillType.neutral => AppTone.neutral,
      };

  @override
  Widget build(BuildContext context) {
    final c = context.tone(_tone);
    final bg = isSolid ? c.solid : c.background;
    final fg = isSolid ? c.onSolid : c.foreground;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(AppSpacing.radiusRound),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 12, color: fg),
            const SizedBox(width: AppSpacing.xs),
          ],
          Text(
            label,
            style: context.text.labelSmall?.copyWith(color: fg),
          ),
        ],
      ),
    );
  }
}
