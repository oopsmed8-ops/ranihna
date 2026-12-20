import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

import '../core/api_client.dart';
import '../core/app_navigator.dart';
import '../core/constants.dart';
import '../core/session_manager.dart';
import '../models/notification_model.dart';
import 'notification_service.dart';
import 'settings_service.dart';

/// Local notification coordinator.
///
/// Responsibilities:
/// 1) request notification permission;
/// 2) mirror the admin reminder interval from the server;
/// 3) schedule a rolling window of reminders that survives app termination;
/// 4) when the app reconnects/opens, detect newly-created server notifications
///    and show a concise system notification; while foreground, use a light
///    30-second refresh so admin replies can arrive without push infrastructure.
class NotificationCenterService {
  NotificationCenterService._();
  static final NotificationCenterService instance = NotificationCenterService._();

  static const int _reminderBaseId = 740000;
  static const int _reminderSlots = 64;
  static const String _channelId = 'rani_hna_notifications';
  static const String _channelName = 'Rani Hna';

  final FlutterLocalNotificationsPlugin _plugin = FlutterLocalNotificationsPlugin();
  bool _initialized = false;
  Timer? _resumeDebounce;
  Timer? _foregroundTimer;
  bool _foregroundSyncRunning = false;

  Future<void> initialize() async {
    if (_initialized) return;

    tz.initializeTimeZones();
    try {
      final info = await FlutterTimezone.getLocalTimezone();
      final name = info.identifier;
      tz.setLocalLocation(tz.getLocation(name));
    } catch (_) {
      // tz.local is still usable as a safe fallback.
    }

    const android = AndroidInitializationSettings('@mipmap/ic_launcher');
    const ios = DarwinInitializationSettings();
    const settings = InitializationSettings(android: android, iOS: ios);

    await _plugin.initialize(
      settings,
      onDidReceiveNotificationResponse: _onNotificationTap,
    );

    final androidImpl = _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    await androidImpl?.requestNotificationsPermission();
    await _plugin
        .resolvePlatformSpecificImplementation<
            IOSFlutterLocalNotificationsPlugin>()
        ?.requestPermissions(alert: true, badge: true, sound: true);

    _initialized = true;
    _startForegroundSync();
  }

  void _onNotificationTap(NotificationResponse response) {
    final navigator = raniNavigatorKey.currentState;
    if (navigator == null) return;
    navigator.pushNamed('/notifications');
  }

  void _startForegroundSync() {
    _foregroundTimer?.cancel();
    // Lightweight foreground refresh: it gives admin replies a near-real-time
    // notification while the app is open, without running a permanent socket.
    _foregroundTimer = Timer.periodic(const Duration(seconds: 30), (_) {
      if (_foregroundSyncRunning) return;
      _foregroundSyncRunning = true;
      checkForNewServerNotifications(force: true).whenComplete(() {
        _foregroundSyncRunning = false;
      });
    });
  }

  Future<void> syncFromServer() async {
    if (!_initialized) await initialize();
    if (!await SessionManager.isLoggedIn()) {
      await cancelReminders();
      return;
    }

    final enabled = await SettingsService.notificationsEnabled();
    if (!enabled) {
      await cancelReminders();
      return;
    }

    final res = await ApiClient.get(
      AppConstants.full('/api/settings/notification-config'),
    );
    if (res['success'] != true) return;

    final enabledByAdmin = _bool(res['reminder_enabled'], true);
    final hours = _clampHours(res['reminder_interval_hours']);
    if (!enabledByAdmin || hours <= 0) {
      await cancelReminders();
      return;
    }

    await _scheduleReminderWindow(hours);
  }

  Future<void> _scheduleReminderWindow(int hours) async {
    for (var i = 0; i < _reminderSlots; i++) {
      await _plugin.cancel(_reminderBaseId + i);
    }

    final now = tz.TZDateTime.now(tz.local);
    final language = await SettingsService.getLanguage();
    final title = language == 'en' ? 'Rani Hna' : language == 'fr' ? 'Rani Hna' : 'Rani Hna';
    final body = language == 'en'
        ? 'You have a reminder from Rani Hna — open the app to see what is new.'
        : language == 'fr'
            ? 'Vous avez un rappel de Rani Hna — ouvrez l’application pour voir les nouveautés.'
            : 'لديك تذكير من Rani Hna — افتح التطبيق للاطلاع على الجديد.';
    for (var i = 1; i <= _reminderSlots; i++) {
      final when = now.add(Duration(hours: hours * i));
      await _plugin.zonedSchedule(
        _reminderBaseId + i - 1,
        title,
        body,
        when,
        const NotificationDetails(
          android: AndroidNotificationDetails(
            _channelId,
            _channelName,
            channelDescription: 'إشعارات وتذكيرات Rani Hna',
            importance: Importance.high,
            priority: Priority.high,
            category: AndroidNotificationCategory.reminder,
            visibility: NotificationVisibility.public,
          ),
          iOS: DarwinNotificationDetails(
            presentAlert: true,
            presentBadge: true,
            presentSound: true,
          ),
        ),
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        payload: 'reminder',
      );
    }
  }

  Future<void> dispose() async {
    _foregroundTimer?.cancel();
    _foregroundTimer = null;
    _resumeDebounce?.cancel();
    _resumeDebounce = null;
  }

  Future<void> cancelReminders() async {
    if (!_initialized) return;
    for (var i = 0; i < _reminderSlots; i++) {
      await _plugin.cancel(_reminderBaseId + i);
    }
  }

  /// Call this on app resume/launch. It performs one bounded request only.
  Future<void> checkForNewServerNotifications({bool force = false}) async {
    if (!_initialized) await initialize();
    if (!await SessionManager.isLoggedIn()) return;
    if (!await SettingsService.notificationsEnabled()) return;

    _resumeDebounce?.cancel();
    if (!force) {
      _resumeDebounce = Timer(const Duration(seconds: 2), () {
        unawaited(_checkNow());
      });
      return;
    }
    await _checkNow();
  }

  Future<void> _checkNow() async {
    try {
      final list = await NotificationService.fetchNotifications(
        limit: 8,
        offset: 0,
        forceRefresh: true,
      );
      if (list.isEmpty) return;

      final prefs = await SharedPreferences.getInstance();
      final lastId = prefs.getInt('notification_last_seen_server_id');
      final newest = list.first.id;

      // First synchronization establishes a baseline and never spams the user.
      if (lastId == null) {
        await prefs.setInt('notification_last_seen_server_id', newest);
        return;
      }

      final fresh = list
          .where((n) => n.id > lastId && !n.isRead)
          .toList(growable: false);
      if (fresh.isNotEmpty) {
        final n = fresh.first;
        await showServerNotification(n);
      }

      if (newest > lastId) {
        await prefs.setInt('notification_last_seen_server_id', newest);
      }
    } catch (e) {
      debugPrint('Notification sync skipped: $e');
    }
  }

  Future<void> showServerNotification(AppNotification n) async {
    if (!_initialized) return;
    await _plugin.show(
      850000 + (n.id % 100000),
      n.title,
      n.body,
      const NotificationDetails(
        android: AndroidNotificationDetails(
          _channelId,
          _channelName,
          channelDescription: 'إشعارات وتحديثات Rani Hna',
          importance: Importance.high,
          priority: Priority.high,
          category: AndroidNotificationCategory.status,
          visibility: NotificationVisibility.public,
        ),
        iOS: DarwinNotificationDetails(
          presentAlert: true,
          presentBadge: true,
          presentSound: true,
        ),
      ),
      payload: 'notification:${n.id}',
    );
  }

  Future<void> testNotification() async {
    if (!_initialized) await initialize();
    await _plugin.show(
      899999,
      'Rani Hna',
      'هذا إشعار تجريبي — الإشعارات تعمل على الجهاز.',
      const NotificationDetails(
        android: AndroidNotificationDetails(
          _channelId,
          _channelName,
          channelDescription: 'إشعارات وتحديثات Rani Hna',
          importance: Importance.high,
          priority: Priority.high,
          visibility: NotificationVisibility.public,
        ),
        iOS: DarwinNotificationDetails(
          presentAlert: true,
          presentBadge: true,
          presentSound: true,
        ),
      ),
    );
  }

  static bool _bool(dynamic value, bool fallback) {
    if (value == null) return fallback;
    if (value is bool) return value;
    if (value is num) return value != 0;
    return value.toString() == '1' || value.toString().toLowerCase() == 'true';
  }

  static int _clampHours(dynamic value) {
    final n = value is num ? value.toInt() : int.tryParse('$value') ?? 48;
    return n.clamp(1, 168);
  }
}
