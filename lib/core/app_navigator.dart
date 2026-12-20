import 'package:flutter/material.dart';

/// Global navigator key shared by the app and the global navigation shell.
/// Kept in its own file to avoid a main.dart <-> shell import cycle.
final GlobalKey<NavigatorState> raniNavigatorKey = GlobalKey<NavigatorState>();

// ═══════════════════════════════════════════════════════════════
// ✅ AppNavigator — helpers للتنقل من أي مكان
// ═══════════════════════════════════════════════════════════════
class AppNavigator {
  AppNavigator._();

  static NavigatorState? get _nav => raniNavigatorKey.currentState;

  /// الانتقال لصفحة
  static Future<T?> push<T>(Widget page) {
    return _nav?.push<T>(MaterialPageRoute(builder: (_) => page)) ??
        Future.value(null);
  }

  /// استبدال الصفحة الحالية
  static Future<T?> pushReplacement<T>(Widget page) {
    return _nav?.pushReplacement<T, dynamic>(
          MaterialPageRoute(builder: (_) => page),
        ) ??
        Future.value(null);
  }

  /// مسح كل الصفحات والانتقال
  static Future<T?> pushAndRemoveAll<T>(Widget page) {
    return _nav?.pushAndRemoveUntil<T>(
          MaterialPageRoute(builder: (_) => page),
          (_) => false,
        ) ??
        Future.value(null);
  }

  /// رجوع
  static void pop<T>([T? result]) {
    if (_nav?.canPop() == true) {
      _nav?.pop<T>(result);
    }
  }

  /// الانتقال لصفحة عبر route name
  static Future<T?> pushNamed<T>(String routeName, {Object? arguments}) {
    return _nav?.pushNamed<T>(routeName, arguments: arguments) ??
        Future.value(null);
  }

  /// هل يمكن الرجوع؟
  static bool canPop() => _nav?.canPop() ?? false;

  /// فتح صفحة الإشعارات (route موجود في main.dart)
  static Future<void> openNotifications() async {
    await pushNamed('/notifications');
  }
}
