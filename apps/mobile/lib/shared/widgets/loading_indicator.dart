import 'package:flutter/material.dart';

import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_tokens.dart';
import '../../core/localization/l10n.dart';

/// Centered spinner with an optional message. For lists and cards prefer
/// skeletons (`SkeletonBox` / `SkeletonListRow`) so the layout doesn't jump.
class GoldenLoadingIndicator extends StatelessWidget {
  final String? message;
  final double size;

  const GoldenLoadingIndicator({
    super.key,
    this.message,
    this.size = 36.0,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Semantics(
        label: message ?? context.l10n.commonLoading,
        liveRegion: true,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              width: size,
              height: size,
              child: CircularProgressIndicator(
                strokeWidth: 3.0,
                valueColor:
                    AlwaysStoppedAnimation<Color>(context.colors.primary),
              ),
            ),
            if (message != null) ...[
              const SizedBox(height: AppSpacing.md - 2),
              Text(
                message!,
                style: context.text.bodyMedium
                    ?.copyWith(color: context.colors.onSurfaceVariant),
                textAlign: TextAlign.center,
              ),
            ],
          ],
        ),
      ),
    );
  }
}
