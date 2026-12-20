import 'dart:convert';
import 'package:flutter/material.dart';
import '../theme/app_colors.dart';

// ============================================================
// Notification Types — مطابقة للـ Backend
// ============================================================
enum NotificationType {
  reaction,   // ❤️ تفاعل مع منشور
  comment,    // 💬 تعليق جديد
  message,    // 📩 رسالة جديدة
  order,      // 📦 تحديث حالة الطلب
  repair,     // 🔧 تحديث طلب التصليح
  system,     // 🔔 إشعار نظام
}

// ============================================================
// AppNotification — نموذج الإشعار من السيرفر
// ============================================================
class AppNotification {
  final int id;
  final int userId;
  final int? actorId;
  final NotificationType type;
  final String? targetType;
  final int? targetId;
  final String title;
  final String body;
  final Map<String, dynamic>? data;
  final bool isRead;
  final DateTime createdAt;
  final DateTime? readAt;

  // بيانات الممثل (من JOIN في السيرفر)
  final String? actorName;
  final String? actorAvatar;
  final bool actorVerified;

  AppNotification({
    required this.id,
    required this.userId,
    this.actorId,
    required this.type,
    this.targetType,
    this.targetId,
    required this.title,
    required this.body,
    this.data,
    required this.isRead,
    required this.createdAt,
    this.readAt,
    this.actorName,
    this.actorAvatar,
    this.actorVerified = false,
  });

  // ============ From JSON ============
  factory AppNotification.fromJson(Map<String, dynamic> j) {
    return AppNotification(
      id: _parseInt(j['id']) ?? 0,
      userId: _parseInt(j['user_id']) ?? 0,
      actorId: _parseInt(j['actor_id']),
      type: _parseType(j['type']),
      targetType: j['target_type']?.toString(),
      targetId: _parseInt(j['target_id']),
      title: j['title']?.toString() ?? '',
      body: j['body']?.toString() ?? '',
      data: _parseData(j['data']),
      isRead: _parseBool(j['is_read']),
      createdAt: _parseDate(j['created_at']) ?? DateTime.now(),
      readAt: _parseDate(j['read_at']),
      actorName: j['actor_name']?.toString(),
      actorAvatar: j['actor_avatar']?.toString(),
      actorVerified: _parseBool(j['actor_verified']),
    );
  }

  // ============ Copy With ============
  AppNotification copyWith({
    bool? isRead,
    DateTime? readAt,
  }) {
    return AppNotification(
      id: id,
      userId: userId,
      actorId: actorId,
      type: type,
      targetType: targetType,
      targetId: targetId,
      title: title,
      body: body,
      data: data,
      isRead: isRead ?? this.isRead,
      createdAt: createdAt,
      readAt: readAt ?? this.readAt,
      actorName: actorName,
      actorAvatar: actorAvatar,
      actorVerified: actorVerified,
    );
  }

  // ============ Parsing Helpers ============
  static int? _parseInt(dynamic v) {
    if (v == null) return null;
    if (v is int) return v;
    if (v is num) return v.toInt();
    return int.tryParse(v.toString());
  }

  static bool _parseBool(dynamic v) {
    if (v == null) return false;
    if (v is bool) return v;
    if (v is int) return v == 1;
    if (v is num) return v != 0;
    final s = v.toString().toLowerCase();
    return s == 'true' || s == '1';
  }

  static DateTime? _parseDate(dynamic v) {
    if (v == null) return null;
    if (v is DateTime) return v;
    final s = v.toString();
    if (s.isEmpty) return null;
    try {
      return DateTime.parse(s.replaceFirst(' ', 'T'));
    } catch (_) {
      return null;
    }
  }

  static Map<String, dynamic>? _parseData(dynamic v) {
    if (v == null) return null;
    if (v is Map) return Map<String, dynamic>.from(v);
    if (v is String && v.isNotEmpty) {
      try {
        final decoded = jsonDecode(v);
        if (decoded is Map) return Map<String, dynamic>.from(decoded);
      } catch (_) {}
    }
    return null;
  }

  static NotificationType _parseType(dynamic v) {
    final s = (v ?? '').toString().toLowerCase();
    switch (s) {
      case 'reaction':
        return NotificationType.reaction;
      case 'comment':
        return NotificationType.comment;
      case 'message':
        return NotificationType.message;
      case 'order':
        return NotificationType.order;
      case 'repair':
        return NotificationType.repair;
      case 'system':
      default:
        return NotificationType.system;
    }
  }

  // ============ timeAgo ============
  String get timeAgo {
    final diff = DateTime.now().difference(createdAt);
    if (diff.inSeconds < 60) return 'الآن';
    if (diff.inMinutes < 60) return '${diff.inMinutes} دقيقة';
    if (diff.inHours < 24) return '${diff.inHours} ساعة';
    if (diff.inDays < 7) return '${diff.inDays} يوم';
    if (diff.inDays < 30) return '${(diff.inDays / 7).floor()} أسبوع';
    if (diff.inDays < 365) return '${(diff.inDays / 30).floor()} شهر';
    return '${(diff.inDays / 365).floor()} سنة';
  }

  // ============ Icon ============
  IconData get icon {
    switch (type) {
      case NotificationType.reaction:
        return Icons.favorite_rounded;
      case NotificationType.comment:
        return Icons.chat_bubble_rounded;
      case NotificationType.message:
        return Icons.email_rounded;
      case NotificationType.order:
        return Icons.receipt_long_rounded;
      case NotificationType.repair:
        return Icons.build_circle_rounded;
      case NotificationType.system:
        return Icons.notifications_rounded;
    }
  }

  // ============ Color ============
  Color get color {
    switch (type) {
      case NotificationType.reaction:
        return AppColors.error;
      case NotificationType.comment:
        return AppColors.info;
      case NotificationType.message:
        return const Color(0xFF00897B);
      case NotificationType.order:
        return AppColors.orders;
      case NotificationType.repair:
        return AppColors.repair;
      case NotificationType.system:
        return AppColors.settings;
    }
  }

  // ============ Label (Arabic) ============
  String get typeLabel {
    switch (type) {
      case NotificationType.reaction:
        return 'تفاعل';
      case NotificationType.comment:
        return 'تعليق';
      case NotificationType.message:
        return 'رسالة';
      case NotificationType.order:
        return 'طلب';
      case NotificationType.repair:
        return 'تصليح';
      case NotificationType.system:
        return 'نظام';
    }
  }

  // ============ Deep Link Route ============
  NotificationRoute get deepLink {
    switch (type) {
      case NotificationType.reaction:
      case NotificationType.comment:
        if (targetType == 'post' && targetId != null) {
          return NotificationRoute.post(targetId!);
        }
        return const NotificationRoute.none();

      case NotificationType.message:
        final convId = data?['conversation_id'] ?? targetId;
        if (convId != null) {
          final id = _parseInt(convId);
          if (id != null) return NotificationRoute.chat(id);
        }
        return const NotificationRoute.conversations();

      case NotificationType.order:
        if (targetId != null) return NotificationRoute.order(targetId!);
        return const NotificationRoute.orders();

      case NotificationType.repair:
        return const NotificationRoute.orders();

      case NotificationType.system:
        return const NotificationRoute.none();
    }
  }

  // ============ Factory (Local) ============
  factory AppNotification.local({
    required NotificationType type,
    required String title,
    required String body,
    Map<String, dynamic>? data,
  }) {
    return AppNotification(
      id: DateTime.now().microsecondsSinceEpoch,
      userId: 0,
      type: type,
      title: title,
      body: body,
      data: data,
      isRead: false,
      createdAt: DateTime.now(),
    );
  }

  // ============ Equality ============
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is AppNotification &&
          runtimeType == other.runtimeType &&
          id == other.id;

  @override
  int get hashCode => id.hashCode;

  @override
  String toString() =>
      'AppNotification(id: $id, type: ${type.name}, title: $title, isRead: $isRead)';
}

// ============================================================
// Notification Route — لتوجيه المستخدم
// ============================================================
class NotificationRoute {
  final NotificationRouteType type;
  final int? id;

  const NotificationRoute._(this.type, [this.id]);

  const NotificationRoute.none() : this._(NotificationRouteType.none);
  const NotificationRoute.post(int postId)
      : this._(NotificationRouteType.post, postId);
  const NotificationRoute.chat(int convId)
      : this._(NotificationRouteType.chat, convId);
  const NotificationRoute.conversations()
      : this._(NotificationRouteType.conversations);
  const NotificationRoute.orders() : this._(NotificationRouteType.orders);
  const NotificationRoute.order(int orderId) : this._(NotificationRouteType.order, orderId);

  bool get hasTarget => type != NotificationRouteType.none;
}

enum NotificationRouteType {
  none,
  post,
  chat,
  conversations,
  orders,
  order,
}