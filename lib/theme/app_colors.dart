import 'package:flutter/material.dart';

class AppColors {
  AppColors._();

  // ═══════════════════════════════════════════════════════════════
  // Brand
  // ═══════════════════════════════════════════════════════════════
  static const Color primary = Color(0xFF1E88E5);
  static const Color primaryDark = Color(0xFF0D47A1);
  static const Color primaryLight = Color(0xFF64B5F6);
  static const Color accent = Color(0xFF00ACC1);

  // ═══════════════════════════════════════════════════════════════
  // Semantic
  // ═══════════════════════════════════════════════════════════════
  static const Color success = Color(0xFF43A047);
  static const Color warning = Color(0xFFF57C00);
  static const Color error = Color(0xFFE53935);
  static const Color info = Color(0xFF039BE5);

  // ═══════════════════════════════════════════════════════════════
  // Neutrals (Light mode only)
  // ═══════════════════════════════════════════════════════════════
  static const Color bg = Color(0xFFF4F6FA);
  static const Color surface = Colors.white;
  static const Color surfaceAlt = Color(0xFFFAFBFC);
  static const Color divider = Color(0xFFE5E9F0);
  static const Color border = Color(0xFFDCE2EC);

  // ═══════════════════════════════════════════════════════════════
  // Text
  // ═══════════════════════════════════════════════════════════════
  static const Color textPrimary = Color(0xFF1A1F36);
  static const Color textSecondary = Color(0xFF6B7280);
  static const Color textHint = Color(0xFF9CA3AF);
  static const Color textOnPrimary = Colors.white;

  // ═══════════════════════════════════════════════════════════════
  // Service colors
  // ═══════════════════════════════════════════════════════════════
  static const Color store = Color(0xFFFF6B6B);
  static const Color repair = Color(0xFF4ECDC4);
  static const Color flexy = Color(0xFF45B7D1);
  static const Color orders = Color(0xFF96CEB4);
  static const Color dashboard = Color(0xFFFFB74D);
  static const Color settings = Color(0xFF90A4AE);

  // ═══════════════════════════════════════════════════════════════
  // Status badges
  // ═══════════════════════════════════════════════════════════════
  static const Color pending = Color(0xFFFF9800);
  static const Color confirmed = Color(0xFF2196F3);
  static const Color processing = Color(0xFF9C27B0);
  static const Color delivered = Color(0xFF43A047);
  static const Color cancelled = Color(0xFFE53935);
}

// ═══════════════════════════════════════════════════════════════
// ✅ AppPalette — وصول ديناميكي للـ colors حسب الوضع
// ═══════════════════════════════════════════════════════════════
extension AppPalette on BuildContext {
  ColorScheme get cs => Theme.of(this).colorScheme;
  bool get isDark => Theme.of(this).brightness == Brightness.dark;

  // الألوان الدلالية (semantic) — تتكيف مع الوضع
  Color get successColor =>
      isDark ? const Color(0xFF81C784) : AppColors.success;
  Color get warningColor =>
      isDark ? const Color(0xFFFFB74D) : AppColors.warning;
  Color get errorColor => isDark ? const Color(0xFFEF9A9A) : AppColors.error;
  Color get infoColor => isDark ? const Color(0xFF64B5F6) : AppColors.info;

  // Service colors
  Color get storeColor => isDark ? const Color(0xFFFF8A8A) : AppColors.store;
  Color get repairColor => isDark ? const Color(0xFF72DED4) : AppColors.repair;
  Color get flexyColor => isDark ? const Color(0xFF6CD3EC) : AppColors.flexy;
  Color get ordersColor => isDark ? const Color(0xFFB5DFC3) : AppColors.orders;
  Color get dashboardColor =>
      isDark ? const Color(0xFFFFCC80) : AppColors.dashboard;

  // Status badges
  Color get pendingColor =>
      isDark ? const Color(0xFFFFB74D) : AppColors.pending;
  Color get confirmedColor =>
      isDark ? const Color(0xFF64B5F6) : AppColors.confirmed;
  Color get processingColor =>
      isDark ? const Color(0xFFBA68C8) : AppColors.processing;
  Color get deliveredColor =>
      isDark ? const Color(0xFF81C784) : AppColors.delivered;
  Color get cancelledColor =>
      isDark ? const Color(0xFFEF9A9A) : AppColors.cancelled;

  // Border color يتكيف مع الوضع
  Color get borderColor =>
      cs.outlineVariant.withValues(alpha: isDark ? .35 : .55);

  Color get dividerColor =>
      cs.outlineVariant.withValues(alpha: isDark ? .30 : .60);
}
