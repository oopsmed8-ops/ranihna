import 'dart:async';
import 'package:flutter/foundation.dart';
import 'api_client.dart';
import 'constants.dart';
import 'session_manager.dart';

class TrackingManager {
  // ============================================================
  // Session State
  // ============================================================
  static int? _sessionId;
  static DateTime? _sessionStart;
  static int _screenCount = 0;
  static String? _currentScreen;
  static DateTime? _screenEntryTime;
  static bool _enabled = true;

  // ============================================================
  // Lifecycle
  // ============================================================

  /// تفعيل/تعطيل التتبع
  static void setEnabled(bool value) {
    _enabled = value;
  }

  static bool get isEnabled => _enabled;

  /// بدء جلسة جديدة
  static Future<void> startSession() async {
    if (!_enabled) return;

    final u = await SessionManager.getUser();
    if (u == null) return;

    _sessionStart = DateTime.now();
    _screenCount = 0;

    final res = await _post(
      AppConstants.epTrackSession,
      {
        'user_id': u['id'],
        'user_phone': u['phone'],
        'action': 'start',
      },
    );

    if (res != null && res['success'] == true) {
      final sid = res['session_id'];
      _sessionId = (sid is int) ? sid : int.tryParse(sid?.toString() ?? '');
    }
  }

  /// إنهاء الجلسة الحالية
  static Future<void> endSession({int? durationMs}) async {
    if (!_enabled || _sessionId == null) return;

    final u = await SessionManager.getUser();
    if (u == null) return;

    final duration = durationMs ??
        (_sessionStart != null
            ? DateTime.now().difference(_sessionStart!).inMilliseconds
            : 0);

    await _post(
      AppConstants.epTrackSession,
      {
        'user_id': u['id'],
        'user_phone': u['phone'],
        'action': 'end',
        'session_id': _sessionId,
        'duration': duration,
        'screen_count': _screenCount,
      },
    );

    _sessionId = null;
    _sessionStart = null;
    _screenCount = 0;
  }

  // ============================================================
  // Screen Tracking
  // ============================================================

  /// تسجيل فتح شاشة + إنهاء الشاشة السابقة
  static Future<void> trackScreen(String screenName, {int? duration}) async {
    if (!_enabled) return;

    // إغلاق الشاشة السابقة تلقائياً
    if (_currentScreen != null && _screenEntryTime != null) {
      final autoDuration = duration ??
          DateTime.now().difference(_screenEntryTime!).inMilliseconds;
      await _post(
        AppConstants.epTrackScreen,
        {
          'screen_name': _currentScreen,
          'duration': autoDuration,
        },
      );
    }

    _currentScreen = screenName;
    _screenEntryTime = DateTime.now();
    _screenCount++;

    await _post(
      AppConstants.epTrackScreen,
      {
        'screen_name': screenName,
        if (duration != null) 'duration': duration,
      },
    );
  }

  // ============================================================
  // Click Tracking
  // ============================================================

  static Future<void> trackClick(
    String buttonId,
    String buttonText,
    String screen, {
    double? x,
    double? y,
    int? duration,
  }) async {
    if (!_enabled) return;

    await _post(
      AppConstants.epTrackClick,
      {
        'button_id': buttonId,
        'button_text': buttonText,
        'screen_name': screen,
        if (x != null) 'x': x,
        if (y != null) 'y': y,
        if (duration != null) 'duration': duration,
      },
    );
  }

  // ============================================================
  // Interaction Tracking (متقدم - heatmap)
  // ============================================================

  static Future<void> trackInteraction({
    required String type,
    required String screen,
    String? elementId,
    String? elementType,
    double? x,
    double? y,
    int? duration,
    double? pressure,
    Map<String, dynamic>? metadata,
  }) async {
    if (!_enabled) return;

    final u = await SessionManager.getUser();
    if (u == null) return;

    await _post(
      '/api/track/interaction',
      {
        'user_id': u['id'],
        'user_phone': u['phone'],
        'type': type,
        'screen': screen,
        if (elementId != null) 'element_id': elementId,
        if (elementType != null) 'element_type': elementType,
        if (x != null) 'x': x,
        if (y != null) 'y': y,
        if (duration != null) 'duration': duration,
        if (pressure != null) 'pressure': pressure,
        if (metadata != null) 'metadata': metadata,
      },
    );
  }

  // ============================================================
  // Scroll Tracking
  // ============================================================

  static Future<void> trackScroll({
    required String screen,
    required double positionY,
    double? velocity,
    String? direction,
    int? duration,
  }) async {
    if (!_enabled) return;

    await _post(
      '/api/track/scroll',
      {
        'screen': screen,
        'position_y': positionY,
        if (velocity != null) 'velocity': velocity,
        if (direction != null) 'direction': direction,
        if (duration != null) 'duration': duration,
      },
    );
  }

  // ============================================================
  // Refresh Tracking
  // ============================================================

  static Future<void> trackRefresh({
    required String screen,
    required int durationMs,
    bool success = true,
    int? itemsLoaded,
  }) async {
    if (!_enabled) return;

    await _post(
      '/api/track/refresh',
      {
        'screen': screen,
        'duration': durationMs,
        'success': success,
        if (itemsLoaded != null) 'items_loaded': itemsLoaded,
      },
    );
  }

  // ============================================================
  // Event Tracking
  // ============================================================

  static Future<void> trackEvent(
    String eventType, {
    String? category,
    String? action,
    String? label,
    String? value,
    String? screen,
  }) async {
    if (!_enabled) return;

    await _post(
      AppConstants.epTrackEvent,
      {
        'event_type': eventType,
        if (category != null) 'category': category,
        if (action != null) 'action': action,
        if (label != null) 'label': label,
        if (value != null) 'value': value,
        if (screen != null) 'screen': screen,
      },
    );
  }

  // ============================================================
  // Convenience Helpers
  // ============================================================

  /// تتبع رفع صورة
  static Future<void> trackUpload(String type, {bool success = true}) {
    return trackEvent(
      'upload',
      category: 'file',
      action: success ? 'success' : 'fail',
      label: type,
    );
  }

  /// تتبع خطأ
  static Future<void> trackError(String errorType, String message,
      {String? screen}) {
    return trackEvent(
      'error',
      category: 'exception',
      action: errorType,
      label: message,
      screen: screen,
    );
  }

  /// تتبع تسجيل دخول
  static Future<void> trackLogin({required bool success}) {
    return trackEvent(
      'login',
      category: 'auth',
      action: success ? 'success' : 'fail',
      screen: 'LoginScreen',
    );
  }

  /// تتبع تسجيل خروج
  static Future<void> trackLogout() {
    return trackEvent(
      'logout',
      category: 'auth',
      action: 'manual',
    );
  }

  /// تتبع تسجيل جديد
  static Future<void> trackRegister({required bool success}) {
    return trackEvent(
      'register',
      category: 'auth',
      action: success ? 'success' : 'fail',
      screen: 'SignupScreen',
    );
  }

  /// تتبع تنقل
  static Future<void> trackNavigation(String from, String to) {
    return trackEvent(
      'navigation',
      category: 'route',
      action: '$from → $to',
      screen: from,
    );
  }

  // ============================================================
  // Session Getters
  // ============================================================

  static int? get sessionId => _sessionId;
  static int get screenCount => _screenCount;
  static String? get currentScreen => _currentScreen;

  static int get sessionDurationMs =>
      _sessionStart == null
          ? 0
          : DateTime.now().difference(_sessionStart!).inMilliseconds;

  // ============================================================
  // Internal Helpers
  // ============================================================

  /// يرسل طلب POST مع إضافة user_id و user_phone تلقائياً
  static Future<Map<String, dynamic>?> _post(
    String endpoint,
    Map<String, dynamic> body,
  ) async {
    if (AppConstants.serverUrl.isEmpty) return null;
    if (!_enabled) return null;

    final u = await SessionManager.getUser();
    if (u == null) return null;

    // إضافة بيانات المستخدم إن لم تكن موجودة
    body.putIfAbsent('user_id', () => u['id']);
    body.putIfAbsent('user_phone', () => u['phone']);

    try {
      final res = await ApiClient.post(
        AppConstants.full(endpoint),
        body,
      );
      if (kDebugMode) {
        // debugPrint('📡 Track [$endpoint] → ${res['success']}');
      }
      return res;
    } catch (e) {
      if (kDebugMode) debugPrint('❌ Track error: $e');
      return null;
    }
  }

  /// إعادة تعيين كل شيء (عند تسجيل الخروج)
  static void reset() {
    _sessionId = null;
    _sessionStart = null;
    _screenCount = 0;
    _currentScreen = null;
    _screenEntryTime = null;
  }
}