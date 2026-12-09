import 'package:flutter/material.dart';

import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_tokens.dart';
import 'icon_badge.dart';

/// A tappable row: icon badge, title, optional subtitle and a trailing widget
/// (chevron by default). Used for settings, feature entry points and lists.
///
/// Group several rows in an [AppListGroup] to get a single card with dividers.
class AppListRow extends StatelessWidget {
  const AppListRow({
    super.key,
    required this.title,
    this.subtitle,
    this.icon,
    this.tone,
    this.leading,
    this.trailing,
    this.onTap,
    this.showChevron = true,
    this.destructive = false,
  });

  final String title;
  final String? subtitle;
  final IconData? icon;
  final AppTone? tone;

  /// Overrides the icon badge (e.g. an avatar).
  final Widget? leading;
  final Widget? trailing;
  final VoidCallback? onTap;
  final bool showChevron;

  /// Renders the title in the emergency colour (e.g. "Delete account").
  final bool destructive;

  @override
  Widget build(BuildContext context) {
    final titleStyle = context.text.titleSmall?.copyWith(
      color: destructive ? context.tokens.emergency : null,
    );
    final lead = leading ??
        (icon != null
            ? IconBadge(
                icon: icon!,
                tone: destructive ? AppTone.emergency : tone,
                size: 40,
              )
            : null);
    final trail = trailing ??
        (showChevron && onTap != null
            ? Icon(Icons.chevron_right_rounded,
                color: context.tokens.textMuted, size: 22)
            : null);

    return Semantics(
      button: onTap != null,
      child: InkWell(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 56),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.md,
              vertical: AppSpacing.sm + 4,
            ),
            child: Row(
              children: [
                if (lead != null) ...[
                  lead,
                  const SizedBox(width: AppSpacing.md - 2),
                ],
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(title, style: titleStyle),
                      if (subtitle != null) ...[
                        const SizedBox(height: 2),
                        Text(
                          subtitle!,
                          style: context.text.bodySmall,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ],
                  ),
                ),
                if (trail != null) ...[
                  const SizedBox(width: AppSpacing.sm),
                  trail,
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// A card containing [AppListRow]s separated by inset dividers.
class AppListGroup extends StatelessWidget {
  const AppListGroup({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final items = <Widget>[];
    for (var i = 0; i < children.length; i++) {
      items.add(children[i]);
      if (i < children.length - 1) {
        items.add(Divider(
          height: 1,
          thickness: 1,
          indent: 70,
          color: tokens.divider,
        ));
      }
    }
    return Material(
      color: context.colors.surface,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
        side: BorderSide(color: tokens.border),
      ),
      child: Column(mainAxisSize: MainAxisSize.min, children: items),
    );
  }
}
