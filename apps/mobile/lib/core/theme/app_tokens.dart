import 'package:flutter/material.dart';

import 'app_colors.dart';

/// Semantic design tokens that Material's [ColorScheme] does not cover.
///
/// Access them with `context.tokens`. Widgets must use these (or the
/// [ColorScheme] / [TextTheme]) instead of hard-coded colors, so that light,
/// dark and accent variants all stay consistent.
@immutable
class AppTokens extends ThemeExtension<AppTokens> {
  const AppTokens({
    required this.emergency,
    required this.onEmergency,
    required this.emergencyContainer,
    required this.onEmergencyContainer,
    required this.success,
    required this.onSuccess,
    required this.successContainer,
    required this.onSuccessContainer,
    required this.warning,
    required this.onWarning,
    required this.warningContainer,
    required this.onWarningContainer,
    required this.info,
    required this.onInfo,
    required this.infoContainer,
    required this.onInfoContainer,
    required this.textMuted,
    required this.border,
    required this.divider,
    required this.surfaceSubtle,
    required this.skeleton,
    required this.shadow,
  });

  /// Life-safety actions (SOS, emergency alerts). Deliberately independent of
  /// the user's accent colour so an emergency always looks like an emergency.
  final Color emergency;
  final Color onEmergency;
  final Color emergencyContainer;
  final Color onEmergencyContainer;

  final Color success;
  final Color onSuccess;
  final Color successContainer;
  final Color onSuccessContainer;

  final Color warning;
  final Color onWarning;
  final Color warningContainer;
  final Color onWarningContainer;

  final Color info;
  final Color onInfo;
  final Color infoContainer;
  final Color onInfoContainer;

  /// Lowest-emphasis text (captions, placeholders). WCAG AA on [surface].
  final Color textMuted;
  final Color border;
  final Color divider;

  /// Slightly tinted background for grouped content inside a card.
  final Color surfaceSubtle;

  /// Base colour for loading skeletons.
  final Color skeleton;
  final Color shadow;

  static const light = AppTokens(
    emergency: AppColors.primary,
    onEmergency: Colors.white,
    emergencyContainer: Color(0xFFFEE2E2),
    onEmergencyContainer: Color(0xFF7F1D1D),
    success: Color(0xFF15803D),
    onSuccess: Colors.white,
    successContainer: Color(0xFFDCFCE7),
    onSuccessContainer: Color(0xFF14532D),
    warning: Color(0xFFB45309),
    onWarning: Colors.white,
    warningContainer: Color(0xFFFEF3C7),
    onWarningContainer: Color(0xFF78350F),
    info: Color(0xFF1D4ED8),
    onInfo: Colors.white,
    infoContainer: Color(0xFFDBEAFE),
    onInfoContainer: Color(0xFF1E3A8A),
    textMuted: AppColors.textMuted,
    border: AppColors.border,
    divider: AppColors.divider,
    surfaceSubtle: Color(0xFFF8FAFC),
    skeleton: Color(0xFFE2E8F0),
    shadow: Color(0x140F172A),
  );

  static const dark = AppTokens(
    // Stays a saturated red in dark mode: an SOS control must read as urgent.
    emergency: Color(0xFFDC2626),
    onEmergency: Colors.white,
    emergencyContainer: Color(0xFF4C1D1D),
    onEmergencyContainer: Color(0xFFFECACA),
    success: Color(0xFF4ADE80),
    onSuccess: Color(0xFF052E16),
    successContainer: Color(0xFF14532D),
    onSuccessContainer: Color(0xFFBBF7D0),
    warning: Color(0xFFFBBF24),
    onWarning: Color(0xFF451A03),
    warningContainer: Color(0xFF4A3410),
    onWarningContainer: Color(0xFFFDE68A),
    info: Color(0xFF60A5FA),
    onInfo: Color(0xFF172554),
    infoContainer: Color(0xFF1E3A5F),
    onInfoContainer: Color(0xFFBFDBFE),
    textMuted: Color(0xFF94A3B8),
    border: AppColors.borderDark,
    divider: Color(0xFF263244),
    surfaceSubtle: Color(0xFF172033),
    skeleton: Color(0xFF334155),
    shadow: Color(0x66000000),
  );

  @override
  AppTokens copyWith({
    Color? emergency,
    Color? onEmergency,
    Color? emergencyContainer,
    Color? onEmergencyContainer,
    Color? success,
    Color? onSuccess,
    Color? successContainer,
    Color? onSuccessContainer,
    Color? warning,
    Color? onWarning,
    Color? warningContainer,
    Color? onWarningContainer,
    Color? info,
    Color? onInfo,
    Color? infoContainer,
    Color? onInfoContainer,
    Color? textMuted,
    Color? border,
    Color? divider,
    Color? surfaceSubtle,
    Color? skeleton,
    Color? shadow,
  }) {
    return AppTokens(
      emergency: emergency ?? this.emergency,
      onEmergency: onEmergency ?? this.onEmergency,
      emergencyContainer: emergencyContainer ?? this.emergencyContainer,
      onEmergencyContainer: onEmergencyContainer ?? this.onEmergencyContainer,
      success: success ?? this.success,
      onSuccess: onSuccess ?? this.onSuccess,
      successContainer: successContainer ?? this.successContainer,
      onSuccessContainer: onSuccessContainer ?? this.onSuccessContainer,
      warning: warning ?? this.warning,
      onWarning: onWarning ?? this.onWarning,
      warningContainer: warningContainer ?? this.warningContainer,
      onWarningContainer: onWarningContainer ?? this.onWarningContainer,
      info: info ?? this.info,
      onInfo: onInfo ?? this.onInfo,
      infoContainer: infoContainer ?? this.infoContainer,
      onInfoContainer: onInfoContainer ?? this.onInfoContainer,
      textMuted: textMuted ?? this.textMuted,
      border: border ?? this.border,
      divider: divider ?? this.divider,
      surfaceSubtle: surfaceSubtle ?? this.surfaceSubtle,
      skeleton: skeleton ?? this.skeleton,
      shadow: shadow ?? this.shadow,
    );
  }

  @override
  AppTokens lerp(ThemeExtension<AppTokens>? other, double t) {
    if (other is! AppTokens) return this;
    Color l(Color a, Color b) => Color.lerp(a, b, t)!;
    return AppTokens(
      emergency: l(emergency, other.emergency),
      onEmergency: l(onEmergency, other.onEmergency),
      emergencyContainer: l(emergencyContainer, other.emergencyContainer),
      onEmergencyContainer: l(onEmergencyContainer, other.onEmergencyContainer),
      success: l(success, other.success),
      onSuccess: l(onSuccess, other.onSuccess),
      successContainer: l(successContainer, other.successContainer),
      onSuccessContainer: l(onSuccessContainer, other.onSuccessContainer),
      warning: l(warning, other.warning),
      onWarning: l(onWarning, other.onWarning),
      warningContainer: l(warningContainer, other.warningContainer),
      onWarningContainer: l(onWarningContainer, other.onWarningContainer),
      info: l(info, other.info),
      onInfo: l(onInfo, other.onInfo),
      infoContainer: l(infoContainer, other.infoContainer),
      onInfoContainer: l(onInfoContainer, other.onInfoContainer),
      textMuted: l(textMuted, other.textMuted),
      border: l(border, other.border),
      divider: l(divider, other.divider),
      surfaceSubtle: l(surfaceSubtle, other.surfaceSubtle),
      skeleton: l(skeleton, other.skeleton),
      shadow: l(shadow, other.shadow),
    );
  }
}

/// A status/tone used by banners, pills and icons.
enum AppTone { success, warning, error, info, neutral, emergency }

/// Foreground/background pair for an [AppTone].
@immutable
class ToneColors {
  const ToneColors(this.foreground, this.background, this.onSolid, this.solid);

  /// Text/icon colour on [background].
  final Color foreground;
  final Color background;

  /// Text/icon colour on [solid].
  final Color onSolid;
  final Color solid;
}

extension AppThemeContext on BuildContext {
  /// Semantic tokens for the current theme. Falls back to defaults matching
  /// the ambient brightness, so widgets also render inside a bare
  /// `MaterialApp` (e.g. in tests).
  AppTokens get tokens {
    final theme = Theme.of(this);
    return theme.extension<AppTokens>() ??
        (theme.brightness == Brightness.dark ? AppTokens.dark : AppTokens.light);
  }

  ColorScheme get colors => Theme.of(this).colorScheme;
  TextTheme get text => Theme.of(this).textTheme;

  ToneColors tone(AppTone tone) {
    final t = tokens;
    final c = colors;
    switch (tone) {
      case AppTone.success:
        return ToneColors(t.onSuccessContainer, t.successContainer, t.onSuccess, t.success);
      case AppTone.warning:
        return ToneColors(t.onWarningContainer, t.warningContainer, t.onWarning, t.warning);
      case AppTone.error:
        return ToneColors(c.onErrorContainer, c.errorContainer, c.onError, c.error);
      case AppTone.info:
        return ToneColors(t.onInfoContainer, t.infoContainer, t.onInfo, t.info);
      case AppTone.emergency:
        return ToneColors(
            t.onEmergencyContainer, t.emergencyContainer, t.onEmergency, t.emergency);
      case AppTone.neutral:
        return ToneColors(c.onSurfaceVariant, c.surfaceContainerHigh, c.surface, c.onSurfaceVariant);
    }
  }
}
