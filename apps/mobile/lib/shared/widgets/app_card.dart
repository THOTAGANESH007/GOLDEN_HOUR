import 'package:flutter/material.dart';

import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_tokens.dart';

enum AppCardVariant {
  /// White surface with a hairline border (default).
  outlined,

  /// Subtle tinted surface, no border — for nested/secondary content.
  filled,

  /// Tinted with a tone colour — for highlighted states.
  tonal,
}

/// The single card container used across the app.
class AppCard extends StatelessWidget {
  const AppCard({
    super.key,
    required this.child,
    this.onTap,
    this.padding = const EdgeInsets.all(AppSpacing.md),
    this.variant = AppCardVariant.outlined,
    this.tone = AppTone.info,
    this.semanticLabel,
  });

  final Widget child;
  final VoidCallback? onTap;
  final EdgeInsetsGeometry padding;
  final AppCardVariant variant;

  /// Only used when [variant] is [AppCardVariant.tonal].
  final AppTone tone;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final radius = BorderRadius.circular(AppSpacing.radiusLg);

    final (Color bg, BorderSide side) = switch (variant) {
      AppCardVariant.outlined => (
          context.colors.surface,
          BorderSide(color: tokens.border),
        ),
      AppCardVariant.filled => (tokens.surfaceSubtle, BorderSide.none),
      AppCardVariant.tonal => (
          context.tone(tone).background,
          BorderSide(color: context.tone(tone).solid.withValues(alpha: 0.18)),
        ),
    };

    Widget content = Padding(padding: padding, child: child);
    if (onTap != null) {
      content = InkWell(onTap: onTap, borderRadius: radius, child: content);
    }

    return Semantics(
      container: true,
      button: onTap != null,
      label: semanticLabel,
      child: Material(
        color: bg,
        shape: RoundedRectangleBorder(borderRadius: radius, side: side),
        clipBehavior: Clip.antiAlias,
        child: content,
      ),
    );
  }
}
