import 'package:material_ui/material_ui.dart';

/// Theme-aware color palette for ServiceFinder (Light & Dark modes).
class AppColors {
  AppColors._();

  /// Updated by [AppState] and [ServiceFinderApp] when [ThemeMode] changes.
  static bool isDark = false;

  // Primary - Vivid Blue
  static Color get primary =>
      isDark ? const Color(0xFF3B82F6) : const Color(0xFF2563EB);
  static const Color primaryDark = Color(0xFF1D4ED8);
  static Color get primaryLight =>
      isDark ? const Color(0xFF1E3A5F) : const Color(0xFFE8F0FE);
  static const Color primarySoft = Color(0xFF3B82F6);

  // Warm Amber / Orange Accent
  static const Color accentAmber = Color(0xFFF59E0B);
  static Color get accentAmberLight =>
      isDark ? const Color(0xFF451A03) : const Color(0xFFFEF3C7);
  static Color get accentAmberText =>
      isDark ? const Color(0xFFFBBF24) : const Color(0xFFB45309);

  // Secondary Blue Accent aliases
  static const Color accentTeal = Color(0xFF3B82F6);
  static Color get accentTealLight =>
      isDark ? const Color(0xFF1E3A5F) : const Color(0xFFE8F0FE);
  static const Color accentTealDark = Color(0xFF1D4ED8);

  // Neutral & Canvas
  static Color get background =>
      isDark ? const Color(0xFF0B1120) : const Color(0xFFF7F9FC);
  static Color get surface =>
      isDark ? const Color(0xFF1E293B) : const Color(0xFFFFFFFF);
  static Color get surfaceSubtle =>
      isDark ? const Color(0xFF334155) : const Color(0xFFF1F5F9);
  static Color get cardBorder =>
      isDark ? const Color(0xFF334155) : const Color(0xFFE8EEF5);

  // Typography
  static Color get textPrimary =>
      isDark ? const Color(0xFFF8FAFC) : const Color(0xFF111827);
  static Color get textSecondary =>
      isDark ? const Color(0xFF94A3B8) : const Color(0xFF6B7280);
  static Color get textMuted =>
      isDark ? const Color(0xFF64748B) : const Color(0xFF9CA3AF);
  static const Color textOnPrimary = Color(0xFFFFFFFF);

  // Status & Utility
  static const Color success = Color(0xFF10B981);
  static Color get successLight =>
      isDark ? const Color(0xFF064E3B) : const Color(0xFFECFDF5);
  static const Color warning = Color(0xFFF59E0B);
  static Color get warningLight =>
      isDark ? const Color(0xFF451A03) : const Color(0xFFFFFBEB);
  static const Color error = Color(0xFFEF4444);
  static Color get errorLight =>
      isDark ? const Color(0xFF450A0A) : const Color(0xFFFEF2F2);
  static const Color starAmber = Color(0xFFF59E0B);

  // Badges
  static Color get badgeBlue =>
      isDark ? const Color(0xFF1E3A5F) : const Color(0xFFE8F0FE);
  static Color get badgeBlueText =>
      isDark ? const Color(0xFF93C5FD) : const Color(0xFF1D4ED8);
}
