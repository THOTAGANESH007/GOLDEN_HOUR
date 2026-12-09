import 'package:flutter/material.dart';

import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_tokens.dart';

/// An inline message inside a screen (not a toast): incomplete profile,
/// offline mode, permission needed, etc.
class InfoBanner extends StatelessWidget {
  const InfoBanner({
    super.key,
    required this.message,
    this.title,
    this.tone = AppTone.info,
    this.icon,
    this.actionLabel,
    this.onAction,
    this.onDismiss,
  });

  final String message;
  final String? title;
  final AppTone tone;
  final IconData? icon;
  final String? actionLabel;
  final VoidCallback? onAction;
  final VoidCallback? onDismiss;

  IconData get _defaultIcon => switch (tone) {
        AppTone.success => Icons.check_circle_rounded,
        AppTone.warning => Icons.warning_amber_rounded,
        AppTone.error => Icons.error_rounded,
        AppTone.emergency => Icons.emergency_rounded,
        AppTone.info || AppTone.neutral => Icons.info_rounded,
      };

  @override
  Widget build(BuildContext context) {
    final c = context.tone(tone);
    final iconColor = tone == AppTone.neutral ? c.foreground : c.solid;

    return Semantics(
      container: true,
      liveRegion: tone == AppTone.error || tone == AppTone.emergency,
      child: Container(
        decoration: BoxDecoration(
          color: c.background,
          borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
          border: Border.all(color: c.solid.withValues(alpha: 0.20)),
        ),
        padding: const EdgeInsets.fromLTRB(
            AppSpacing.md, AppSpacing.sm + 4, AppSpacing.sm, AppSpacing.sm + 4),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.only(top: 1),
              child: Icon(icon ?? _defaultIcon, color: iconColor, size: 20),
            ),
            const SizedBox(width: AppSpacing.sm + 4),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (title != null) ...[
                    Text(title!,
                        style: context.text.titleSmall
                            ?.copyWith(color: c.foreground)),
                    const SizedBox(height: 2),
                  ],
                  Text(message,
                      style: context.text.bodyMedium
                          ?.copyWith(color: c.foreground)),
                  if (actionLabel != null && onAction != null) ...[
                    const SizedBox(height: AppSpacing.xs),
                    TextButton(
                      onPressed: onAction,
                      style: TextButton.styleFrom(
                        foregroundColor: c.foreground,
                        padding: EdgeInsets.zero,
                        minimumSize: const Size(48, 36),
                        textStyle: context.text.labelLarge,
                      ),
                      child: Text(actionLabel!),
                    ),
                  ],
                ],
              ),
            ),
            if (onDismiss != null)
              IconButton(
                onPressed: onDismiss,
                tooltip: MaterialLocalizations.of(context).closeButtonTooltip,
                icon: Icon(Icons.close_rounded, size: 18, color: c.foreground),
                visualDensity: VisualDensity.compact,
              )
            else
              const SizedBox(width: AppSpacing.sm),
          ],
        ),
      ),
    );
  }
}
