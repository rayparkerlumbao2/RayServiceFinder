import 'package:flutter/material.dart';

/// Minimalist, modern color palette for ServiceFinder.
class AppColors {
  AppColors._();

  // Primary - Deep Slate / Ink
  static const Color primary = Color(0xFF0F172A);
  static const Color primaryDark = Color(0xFF020617);
  static const Color primaryLight = Color(0xFF334155);

  // Subtle Accent
  static const Color accentTeal = Color(0xFF0D9488);
  static const Color accentTealLight = Color(0xFFF0FDFA);
  static const Color accentTealDark = Color(0xFF0F766E);

  // Neutral & Canvas
  static const Color background = Color(0xFFFAFAFA);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color surfaceSubtle = Color(0xFFF4F4F5);
  static const Color cardBorder = Color(0xFFE4E4E7);

  // Typography
  static const Color textPrimary = Color(0xFF18181B);
  static const Color textSecondary = Color(0xFF71717A);
  static const Color textMuted = Color(0xFFA1A1AA);
  static const Color textOnPrimary = Color(0xFFFFFFFF);

  // Status & Utility
  static const Color success = Color(0xFF10B981);
  static const Color successLight = Color(0xFFECFDF5);
  static const Color warning = Color(0xFFF59E0B);
  static const Color warningLight = Color(0xFFFFFBEB);
  static const Color error = Color(0xFFEF4444);
  static const Color errorLight = Color(0xFFFEF2F2);
  static const Color starAmber = Color(0xFFF59E0B);

  // Badges
  static const Color badgeBlue = Color(0xFFEEF2FF);
  static const Color badgeBlueText = Color(0xFF4338CA);
}
