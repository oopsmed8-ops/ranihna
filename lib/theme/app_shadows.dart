import 'package:flutter/material.dart';

class AppShadows {
  AppShadows._();

  // ============================================================
  // Static Getters (Legacy) — بدون context
  // ترجع light version دائماً (للكود القديم)
  // ============================================================

  static List<BoxShadow> get soft => [
    BoxShadow(
      color: Colors.black.withValues(alpha: 0.04),
      blurRadius: 10,
      offset: const Offset(0, 4),
    ),
  ];

  static List<BoxShadow> get card => [
    BoxShadow(
      color: const Color(0xFF0D47A1).withValues(alpha: 0.06),
      blurRadius: 18,
      offset: const Offset(0, 6),
    ),
  ];

  static List<BoxShadow> get elevated => [
    BoxShadow(
      color: Colors.black.withValues(alpha: 0.10),
      blurRadius: 24,
      offset: const Offset(0, 10),
    ),
  ];

  static List<BoxShadow> colored(Color c) => [
    BoxShadow(
      color: c.withValues(alpha: 0.28),
      blurRadius: 20,
      offset: const Offset(0, 8),
    ),
  ];

  // ============================================================
  // Methods (New) — مع context (تعمل مع dark mode)
  // استخدم هذه الأسماء في الكود الجديد
  // ============================================================

  static List<BoxShadow> softFor(BuildContext context) {
    if (Theme.of(context).brightness == Brightness.dark) return const [];
    return soft;
  }

  static List<BoxShadow> cardFor(BuildContext context) {
    if (Theme.of(context).brightness == Brightness.dark) return const [];
    return card;
  }

  static List<BoxShadow> elevatedFor(BuildContext context) {
    if (Theme.of(context).brightness == Brightness.dark) return const [];
    return elevated;
  }

  static List<BoxShadow> coloredFor(BuildContext context, Color c) {
    if (Theme.of(context).brightness == Brightness.dark) return const [];
    return colored(c);
  }
}
