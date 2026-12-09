import 'package:flutter/material.dart';

import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_tokens.dart';

enum GoldenButtonVariant { primary, secondary, outlined, danger, text }

/// The app's button. Prefer this over raw Material buttons so loading states,
/// sizing and variants stay consistent.
class GoldenButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final bool isLoading;
  final IconData? icon;
  final GoldenButtonVariant variant;
  final double height;
  final bool isFullWidth;

  const GoldenButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.isLoading = false,
    this.icon,
    this.variant = GoldenButtonVariant.primary,
    this.height = 50.0,
    this.isFullWidth = true,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final tokens = context.tokens;
    final minSize = Size(isFullWidth ? double.infinity : 0, height);
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
    );

    final Color foreground = switch (variant) {
      GoldenButtonVariant.primary => colors.onPrimary,
      GoldenButtonVariant.secondary => colors.onPrimaryContainer,
      GoldenButtonVariant.outlined => colors.primary,
      GoldenButtonVariant.danger => tokens.onEmergency,
      GoldenButtonVariant.text => colors.primary,
    };

    final Widget child = isLoading
        ? SizedBox(
            width: 20,
            height: 20,
            child: CircularProgressIndicator(
              strokeWidth: 2.2,
              valueColor: AlwaysStoppedAnimation<Color>(foreground),
            ),
          )
        : Row(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (icon != null) ...[
                Icon(icon, size: 18),
                const SizedBox(width: AppSpacing.sm),
              ],
              Flexible(
                child: Text(label, overflow: TextOverflow.ellipsis),
              ),
            ],
          );

    final onTap = isLoading ? null : onPressed;

    return switch (variant) {
      GoldenButtonVariant.primary => FilledButton(
          onPressed: onTap,
          style: FilledButton.styleFrom(minimumSize: minSize, shape: shape),
          child: child,
        ),
      GoldenButtonVariant.secondary => FilledButton.tonal(
          onPressed: onTap,
          style: FilledButton.styleFrom(
            backgroundColor: colors.primaryContainer,
            foregroundColor: colors.onPrimaryContainer,
            minimumSize: minSize,
            shape: shape,
          ),
          child: child,
        ),
      GoldenButtonVariant.outlined => OutlinedButton(
          onPressed: onTap,
          style: OutlinedButton.styleFrom(
            foregroundColor: colors.primary,
            side: BorderSide(color: colors.primary),
            minimumSize: minSize,
            shape: shape,
          ),
          child: child,
        ),
      GoldenButtonVariant.danger => FilledButton(
          onPressed: onTap,
          style: FilledButton.styleFrom(
            backgroundColor: tokens.emergency,
            foregroundColor: tokens.onEmergency,
            minimumSize: minSize,
            shape: shape,
          ),
          child: child,
        ),
      GoldenButtonVariant.text => TextButton(
          onPressed: onTap,
          style: TextButton.styleFrom(
            foregroundColor: colors.primary,
            minimumSize: minSize,
          ),
          child: child,
        ),
    };
  }
}
