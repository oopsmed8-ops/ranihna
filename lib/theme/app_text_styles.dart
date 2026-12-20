import 'package:flutter/material.dart';

class AppTextStyles {
  AppTextStyles._();

  // ═══════════════════════════════════════════════════════════════
  // Headings — الألوان ترث من Theme (تتكيف مع Dark Mode تلقائياً)
  // ═══════════════════════════════════════════════════════════════
  static const TextStyle h1 = TextStyle(
    fontSize: 28,
    fontWeight: FontWeight.w800,
    height: 1.3,
  );
  static const TextStyle h2 = TextStyle(
    fontSize: 22,
    fontWeight: FontWeight.w700,
    height: 1.3,
  );
  static const TextStyle h3 = TextStyle(
    fontSize: 18,
    fontWeight: FontWeight.w700,
    height: 1.35,
  );

  // ═══════════════════════════════════════════════════════════════
  // Body
  // ═══════════════════════════════════════════════════════════════
  static const TextStyle title = TextStyle(
    fontSize: 16,
    fontWeight: FontWeight.w600,
  );
  static const TextStyle body = TextStyle(
    fontSize: 14,
    fontWeight: FontWeight.w400,
    height: 1.6,
  );
  static const TextStyle bodyMuted = TextStyle(
    fontSize: 14,
    fontWeight: FontWeight.w400,
    height: 1.6,
  );
  static const TextStyle caption = TextStyle(
    fontSize: 12,
    fontWeight: FontWeight.w400,
  );
  static const TextStyle button = TextStyle(
    fontSize: 15,
    fontWeight: FontWeight.w700,
    letterSpacing: 0.3,
  );

  // ═══════════════════════════════════════════════════════════════
  // Price — يفتح اللون حسب الوضع
  // ═══════════════════════════════════════════════════════════════
  static TextStyle priceFor(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return TextStyle(
      fontSize: 15,
      fontWeight: FontWeight.w800,
      color: isDark ? const Color(0xFF81C784) : const Color(0xFF43A047),
    );
  }

  @Deprecated('Use priceFor(context) for dark mode support')
  static const TextStyle price = TextStyle(
    fontSize: 15,
    fontWeight: FontWeight.w800,
    color: Color(0xFF43A047),
  );
}
