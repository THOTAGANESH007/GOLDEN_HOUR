import 'package:flutter/material.dart';

import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_tokens.dart';

/// A labelled value (e.g. "Blood group — O+"). Shows [emptyText] in a muted
/// style when there is no value, so missing data is visible but not alarming.
class KeyValueRow extends StatelessWidget {
  const KeyValueRow({
    super.key,
    required this.label,
    required this.value,
    this.emptyText = 'Not added',
    this.icon,
    this.emphasize = false,
  });

  final String label;
  final String? value;
  final String emptyText;
  final IconData? icon;

  /// Larger, bolder value — for critical facts like blood group.
  final bool emphasize;

  @override
  Widget build(BuildContext context) {
    final hasValue = value != null && value!.trim().isNotEmpty;
    final valueStyle = hasValue
        ? (emphasize ? context.text.titleMedium : context.text.bodyMedium)
        : context.text.bodyMedium?.copyWith(
            color: context.tokens.textMuted,
            fontStyle: FontStyle.italic,
          );

    return Semantics(
      label: '$label: ${hasValue ? value : emptyText}',
      excludeSemantics: true,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (icon != null) ...[
              Icon(icon, size: 18, color: context.colors.onSurfaceVariant),
              const SizedBox(width: AppSpacing.sm + 2),
            ],
            SizedBox(
              width: 120,
              child: Text(label,
                  style: context.text.bodyMedium
                      ?.copyWith(color: context.colors.onSurfaceVariant)),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Text(hasValue ? value! : emptyText, style: valueStyle),
            ),
          ],
        ),
      ),
    );
  }
}
