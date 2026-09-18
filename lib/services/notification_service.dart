import '../core/api_client.dart';
import '../core/constants.dart';
import '../core/session_manager.dart';
import '../models/notification_model.dart';

class NotificationService {
  // ============================================================
  // Cache (5 دقائق)
  // ============================================================
  static List<AppNotification>? _cache;
  static DateTime? _cacheTime;
  static int? _cacheUserId;
  static const Duration _cacheTtl = Duration(minutes: 5);

  // ============================================================
  // Helpers
  // ============================================================
  static bool _isCacheValid(int userId) {
    if (_cache == null || _cacheTime == null || _cacheUserId != userId) {
      return false;
    }
    return DateTime.now().difference(_cacheTime!) < _cacheTtl;
  }

  static void _clearCache() {
    _cache = null;
    _cacheTime = null;
    _cacheUserId = null;
  }

  static void clearCache() => _clearCache();

  // ============================================================
  // Fetch Notifications
  // ============================================================
  /// جلب الإشعارات من السيرفر
  ///
  /// - [limit] عدد الإشعارات (افتراضي 30)
  /// - [offset] نقطة البدء (لـ Pagination)
  /// - [unreadOnly] جلب غير المقروءة فقط
  /// - [forceRefresh] تجاهل الـ cache
  static Future<List<AppNotification>> fetchNotifications({
    int limit = 30,
    int offset = 0,
    bool unreadOnly = false,
    bool forceRefresh = false,
  }) async {
    final u = await SessionManager.getUser();
    if (u == null) return [];

    final userId = u['id'] as int;

    // استخدام الـ cache فقط لـ offset=0 وبدون فلتر
    if (!forceRefresh &&
        offset == 0 &&
        !unreadOnly &&
        _isCacheValid(userId)) {
      return _cache!;
    }

    final endpoint =
        '${AppConstants.epNotifications}?user_id=$userId&limit=$limit&offset=$offset&unread_only=$unreadOnly';

    final res = await ApiClient.get(AppConstants.full(endpoint));

    if (res['success'] != true) return [];

    final raw = (res['notifications'] as List?) ?? [];
    final list = raw
        .map((e) {
          try {
            return AppNotification.fromJson(
                Map<String, dynamic>.from(e as Map));
          } catch (_) {
            return null;
          }
        })
        .whereType<AppNotification>()
        .toList();

    // تحديث الـ cache فقط عند أول صفحة
    if (offset == 0 && !unreadOnly) {
      _cache = list;
      _cacheTime = DateTime.now();
      _cacheUserId = userId;
    }

    return list;
  }

  // ============================================================
  // Unread Count
  // ============================================================
  static Future<int> fetchUnreadCount() async {
    final u = await SessionManager.getUser();
    if (u == null) return 0;

    final endpoint =
        '${AppConstants.epNotificationsUnread}?user_id=${u['id']}';

    final res = await ApiClient.get(AppConstants.full(endpoint));

    if (res['success'] != true) return 0;

    final c = res['count'];
    if (c is int) return c;
    if (c is num) return c.toInt();
    return int.tryParse(c?.toString() ?? '0') ?? 0;
  }

  // ============================================================
  // Mark as Read
  // ============================================================
  static Future<bool> markAsRead(int notificationId) async {
    final u = await SessionManager.getUser();
    if (u == null) return false;

    final res = await ApiClient.post(
      AppConstants.full(AppConstants.epNotificationsRead),
      {
        'user_id': u['id'],
        'notification_id': notificationId,
      },
    );

    if (res['success'] == true) {
      // تحديث الـ cache محلياً
      if (_cache != null) {
        final idx = _cache!.indexWhere((n) => n.id == notificationId);
        if (idx != -1) {
          _cache![idx] = _cache![idx].copyWith(
            isRead: true,
            readAt: DateTime.now(),
          );
        }
      }
    }

    return res['success'] == true;
  }

  // ============================================================
  // Mark All as Read
  // ============================================================
  static Future<bool> markAllAsRead() async {
    final u = await SessionManager.getUser();
    if (u == null) return false;

    final res = await ApiClient.post(
      AppConstants.full(AppConstants.epNotificationsReadAll),
      {'user_id': u['id']},
    );

    if (res['success'] == true) {
      // تحديث الـ cache
      if (_cache != null) {
        _cache = _cache!
            .map((n) => n.copyWith(isRead: true, readAt: DateTime.now()))
            .toList();
      }
    }

    return res['success'] == true;
  }

  // ============================================================
  // Delete One
  // ============================================================
  static Future<bool> delete(int notificationId) async {
    final u = await SessionManager.getUser();
    if (u == null) return false;

    final res = await ApiClient.post(
      AppConstants.full(AppConstants.epNotificationsDelete),
      {
        'user_id': u['id'],
        'notification_id': notificationId,
      },
    );

    if (res['success'] == true) {
      // إزالة من الـ cache
      _cache?.removeWhere((n) => n.id == notificationId);
    }

    return res['success'] == true;
  }

  // ============================================================
  // Clear All
  // ============================================================
  static Future<bool> clearAll() async {
    final u = await SessionManager.getUser();
    if (u == null) return false;

    final res = await ApiClient.post(
      AppConstants.full(AppConstants.epNotificationsClear),
      {'user_id': u['id']},
    );

    if (res['success'] == true) {
      _cache = [];
      _cacheTime = DateTime.now();
      _cacheUserId = u['id'] as int;
    }

    return res['success'] == true;
  }

  // ============================================================
  // Reset (عند تسجيل الخروج)
  // ============================================================
  static void reset() => _clearCache();
}