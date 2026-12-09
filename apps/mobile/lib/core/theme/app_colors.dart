import 'package:flutter/material.dart';

class AppColors {
  // Brand & Emergency
  // Emergency Crimson Red. #DC2626 (not #E53E3E) so white text on it meets
  // WCAG AA 4.5:1 (4.83:1 vs 4.13:1).
  static const Color primary = Color(0xFFDC2626);
  static const Color primaryDark = Color(0xFFC53030);
  static const Color primaryLight = Color(0xFFFFF5F5);

  // Secondary & Accents
  static const Color secondary = Color(0xFFDD6B20);    // Alert Amber / Orange
  static const Color secondaryLight = Color(0xFFFEEBC8);

  // Semantic
  static const Color success = Color(0xFF38A169);
  static const Color successLight = Color(0xFFF0FFF4);
  static const Color error = Color(0xFFE53E3E);
  static const Color errorLight = Color(0xFFFFF5F5);
  static const Color warning = Color(0xFFD69E2E);
  static const Color warningLight = Color(0xFFFEFCBF);
  static const Color info = Color(0xFF3182CE);
  static const Color infoLight = Color(0xFFEBF8FF);

  // Neutral Colors (Light Theme)
  static const Color background = Color(0xFFF7FAFC);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color textPrimary = Color(0xFF0F172A);
  static const Color textSecondary = Color(0xFF475569); // WCAG AA 4.8:1+
  static const Color textMuted = Color(0xFF64748B);     // WCAG AA 4.6:1+
  static const Color border = Color(0xFFE2E8F0);
  static const Color divider = Color(0xFFEDF2F7);

  // Dark Theme Colors
  static const Color backgroundDark = Color(0xFF0F172A);
  static const Color surfaceDark = Color(0xFF1E293B);
  static const Color textPrimaryDark = Color(0xFFF8FAFC);
  static const Color textSecondaryDark = Color(0xFF94A3B8);
  static const Color borderDark = Color(0xFF334155);
}
