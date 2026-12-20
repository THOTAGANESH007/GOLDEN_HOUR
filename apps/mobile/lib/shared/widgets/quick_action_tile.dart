import 'package:flutter/material.dart';

import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_tokens.dart';
import 'icon_badge.dart';
import '../../core/localization/l10n.dart';

/// A compact square action (icon + label) for grids of shortcuts.
class QuickActionTile extends StatelessWidget {
  const QuickActionTile({
    super.key,
    required this.icon,
    required this.label,
    required this.onTap,
    this.tone,
    this.badgeCount,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final AppTone? tone;

  /// Small counter shown on the icon (e.g. unread items). Hidden when 0/null.
  final int? badgeCount;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final radius = BorderRadius.circular(AppSpacing.radiusLg);
    Widget iconWidget = IconBadge(icon: icon, tone: tone, size: 44);
    if ((badgeCount ?? 0) > 0) {
      iconWidget = Badge.count(count: badgeCount!, child: iconWidget);
    }

    // Collapse icon + text into one node, and give that node the tap action
    // (excludeSemantics would otherwise hide the InkWell's action from
    // TalkBack/VoiceOver).
    return Semantics(
      button: true,
      label: (badgeCount ?? 0) > 0
          ? context.l10n.commonLabelBadgecountNew(label, badgeCount!)
          : label,
      onTap: onTap,
      excludeSemantics: true,
      child: Material(
        color: context.colors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: radius,
          side: BorderSide(color: tokens.border),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          borderRadius: radius,
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.sm,
              vertical: AppSpacing.md,
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                iconWidget,
                const SizedBox(height: AppSpacing.sm + 2),
                Text(
                  label,
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: context.text.labelMedium,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
