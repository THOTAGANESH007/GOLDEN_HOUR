import 'package:flutter/material.dart';

/// The app's single type scale (Material 3 roles, tuned for a dense,
/// information-heavy health app). Screens use `context.text.titleMedium`
/// etc. — never raw `fontSize:` values.
///
/// | Role            | Use                                        |
/// |-----------------|--------------------------------------------|
/// | displaySmall    | Hero numbers (readiness %, big counters)   |
/// | headlineMedium  | Screen hero titles                         |
/// | headlineSmall   | Large section titles                       |
/// | titleLarge      | App bar / page titles                      |
/// | titleMedium     | Card titles, list row titles               |
/// | titleSmall      | Section headers, emphasised labels         |
/// | bodyLarge       | Primary reading text, inputs               |
/// | bodyMedium      | Default body text                          |
/// | bodySmall       | Secondary text, captions                   |
/// | labelLarge      | Buttons                                    |
/// | labelMedium     | Chips, tabs, navigation labels             |
/// | labelSmall      | Pills, overlines, metadata                 |
abstract final class AppTypography {
  static TextTheme textTheme({
    required Color primaryText,
    required Color secondaryText,
  }) {
    TextStyle s(double size, FontWeight weight, double height,
            {double spacing = 0, Color? color}) =>
        TextStyle(
          fontSize: size,
          fontWeight: weight,
          height: height,
          letterSpacing: spacing,
          color: color ?? primaryText,
        );

    return TextTheme(
      displayLarge: s(48, FontWeight.w700, 1.10, spacing: -1.0),
      displayMedium: s(40, FontWeight.w700, 1.12, spacing: -0.8),
      displaySmall: s(32, FontWeight.w700, 1.15, spacing: -0.6),
      headlineLarge: s(28, FontWeight.w700, 1.20, spacing: -0.5),
      headlineMedium: s(24, FontWeight.w700, 1.25, spacing: -0.4),
      headlineSmall: s(20, FontWeight.w700, 1.30, spacing: -0.2),
      titleLarge: s(18, FontWeight.w700, 1.30, spacing: -0.2),
      titleMedium: s(16, FontWeight.w600, 1.35, spacing: -0.1),
      titleSmall: s(14, FontWeight.w600, 1.40),
      bodyLarge: s(16, FontWeight.w400, 1.50),
      bodyMedium: s(14, FontWeight.w400, 1.45),
      bodySmall: s(12, FontWeight.w400, 1.40, color: secondaryText),
      labelLarge: s(15, FontWeight.w600, 1.20, spacing: 0.1),
      labelMedium: s(13, FontWeight.w600, 1.20, spacing: 0.1),
      labelSmall: s(11, FontWeight.w600, 1.20, spacing: 0.4),
    );
  }
}
