import 'package:flutter/material.dart';

import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_tokens.dart';

/// An icon on a softly tinted rounded square — the standard leading visual for
/// list rows, quick actions and cards.
class IconBadge extends StatelessWidget {
  const IconBadge({
    super.key,
    required this.icon,
    this.tone,
    this.size = 40,
    this.iconSize,
  });

  final IconData icon;

  /// Colour role. `null` uses the brand primary colour.
  final AppTone? tone;
  final double size;
  final double? iconSize;

  @override
  Widget build(BuildContext context) {
    final Color fg;
    final Color bg;
    if (tone == null) {
      fg = context.colors.primary;
      bg = context.colors.primary.withValues(alpha: 0.10);
    } else {
      final t = context.tone(tone!);
      fg = tone == AppTone.neutral ? context.colors.onSurfaceVariant : t.solid;
      bg = t.background;
    }
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(
          size >= 48 ? AppSpacing.radiusLg : AppSpacing.radiusMd,
        ),
      ),
      alignment: Alignment.center,
      child: Icon(icon, size: iconSize ?? size * 0.5, color: fg),
    );
  }
}
