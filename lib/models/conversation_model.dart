// lib/models/conversation_model.dart

class ConversationModel {
  final int id;
  final int user1Id;
  final int user2Id;
  final String? lastMessageAt;
  final String createdAt;
  final ConversationUser? otherUser;
  final LastMessage? lastMessage;
  final int unreadCount;

  // إعدادات المستخدم
  final bool isPinned;
  final bool isMuted;
  final bool isArchived;
  final String? mutedUntil;         // ✅ جديد — ISO datetime

  // ✅ جديد — حالة الحظر
  final bool isBlocked;
  final bool iBlockedUser;
  final bool userBlockedMe;

  // ✅ جديد — الرسالة المثبّتة
  final PinnedMessage? pinnedMessage;

  ConversationModel({
    required this.id,
    required this.user1Id,
    required this.user2Id,
    this.lastMessageAt,
    required this.createdAt,
    this.otherUser,
    this.lastMessage,
    required this.unreadCount,
    this.isPinned = false,
    this.isMuted = false,
    this.isArchived = false,
    this.mutedUntil,
    this.isBlocked = false,
    this.iBlockedUser = false,
    this.userBlockedMe = false,
    this.pinnedMessage,
  });

  factory ConversationModel.fromJson(Map<String, dynamic> j) =>
      ConversationModel(
        id: _toInt(j['id']),
        user1Id: _toInt(j['user1_id']),
        user2Id: _toInt(j['user2_id']),
        lastMessageAt: j['last_message_at']?.toString(),
        createdAt: j['created_at']?.toString() ?? '',
        otherUser: j['other_user'] is Map
            ? ConversationUser.fromJson(
                Map<String, dynamic>.from(j['other_user'] as Map))
            : null,
        lastMessage: j['last_message'] is Map
            ? LastMessage.fromJson(
                Map<String, dynamic>.from(j['last_message'] as Map))
            : null,
        unreadCount: _toInt(j['unread_count']),
        isPinned: _toBool(j['is_pinned']),
        isMuted: _toBool(j['is_muted']),
        isArchived: _toBool(j['is_archived']),
        mutedUntil: j['muted_until']?.toString(),
        isBlocked: _toBool(j['is_blocked']),
        iBlockedUser: _toBool(j['i_blocked_user']),
        userBlockedMe: _toBool(j['user_blocked_me']),
        pinnedMessage: j['pinned_message'] is Map
            ? PinnedMessage.fromJson(
                Map<String, dynamic>.from(j['pinned_message'] as Map))
            : null,
      );

  ConversationModel copyWith({
    bool? isPinned,
    bool? isMuted,
    bool? isArchived,
    String? mutedUntil,
    bool clearMutedUntil = false,
    bool? isBlocked,
    bool? iBlockedUser,
    bool? userBlockedMe,
    int? unreadCount,
    LastMessage? lastMessage,
    PinnedMessage? pinnedMessage,
    bool clearPinnedMessage = false,
  }) =>
      ConversationModel(
        id: id,
        user1Id: user1Id,
        user2Id: user2Id,
        lastMessageAt: lastMessageAt,
        createdAt: createdAt,
        otherUser: otherUser,
        lastMessage: lastMessage ?? this.lastMessage,
        unreadCount: unreadCount ?? this.unreadCount,
        isPinned: isPinned ?? this.isPinned,
        isMuted: isMuted ?? this.isMuted,
        isArchived: isArchived ?? this.isArchived,
        mutedUntil:
            clearMutedUntil ? null : (mutedUntil ?? this.mutedUntil),
        isBlocked: isBlocked ?? this.isBlocked,
        iBlockedUser: iBlockedUser ?? this.iBlockedUser,
        userBlockedMe: userBlockedMe ?? this.userBlockedMe,
        pinnedMessage: clearPinnedMessage
            ? null
            : (pinnedMessage ?? this.pinnedMessage),
      );

  // ─── Helpers ───
  bool get hasUnread => unreadCount > 0;

  /// هل الكتم فعّال الآن؟ (دائم أو مؤقت لم ينته)
  bool get isMuteActive {
    if (isMuted) return true;
    if (mutedUntil == null || mutedUntil!.isEmpty) return false;
    try {
      final dt = DateTime.parse(mutedUntil!.replaceFirst(' ', 'T'));
      return dt.isAfter(DateTime.now());
    } catch (_) {
      return false;
    }
  }

  static int _toInt(dynamic v) {
    if (v is int) return v;
    if (v is num) return v.toInt();
    return int.tryParse(v?.toString() ?? '') ?? 0;
  }

  static bool _toBool(dynamic v) {
    if (v is bool) return v;
    if (v is int) return v == 1;
    if (v is num) return v != 0;
    final s = v?.toString().toLowerCase() ?? '';
    return s == 'true' || s == '1';
  }
}

class ConversationUser {
  final int id;
  final String name;
  final String avatarUrl;
  final bool isVerified;

  final bool isOnline;
  final String? lastSeen;

  ConversationUser({
    required this.id,
    required this.name,
    required this.avatarUrl,
    required this.isVerified,
    this.isOnline = false,
    this.lastSeen,
  });

  factory ConversationUser.fromJson(Map<String, dynamic> j) =>
      ConversationUser(
        id: ConversationModel._toInt(j['id']),
        name: j['name']?.toString() ?? '',
        avatarUrl: j['avatar_url']?.toString() ?? '',
        isVerified: ConversationModel._toBool(j['is_verified']),
        isOnline: ConversationModel._toBool(j['is_online']),
        lastSeen: j['last_seen']?.toString(),
      );
}

class LastMessage {
  final int id;
  final String content;
  final String? caption;             // ✅ جديد
  final String messageType;
  final String? mediaUrl;
  final int senderId;
  final String createdAt;
  final bool isRead;

  LastMessage({
    required this.id,
    required this.content,
    this.caption,
    required this.messageType,
    this.mediaUrl,
    required this.senderId,
    required this.createdAt,
    required this.isRead,
  });

  factory LastMessage.fromJson(Map<String, dynamic> j) => LastMessage(
        id: ConversationModel._toInt(j['id']),
        content: j['content']?.toString() ?? '',
        caption: j['caption']?.toString(),
        messageType: j['message_type']?.toString() ?? 'text',
        mediaUrl: j['media_url']?.toString(),
        senderId: ConversationModel._toInt(j['sender_id']),
        createdAt: j['created_at']?.toString() ?? '',
        isRead: ConversationModel._toBool(j['is_read']),
      );

  String get preview {
    switch (messageType) {
      case 'image':
        return (caption?.isNotEmpty == true) ? '📷 $caption' : '📷 صورة';
      case 'video':
        return (caption?.isNotEmpty == true) ? '🎥 $caption' : '🎥 فيديو';
      case 'audio':
        return '🎤 صوت';
      case 'file':
        return (caption?.isNotEmpty == true) ? '📄 $caption' : '📄 ملف';
      default:
        return content;
    }
  }

  String get time {
    if (createdAt.isEmpty) return '';
    try {
      final dt = DateTime.parse(createdAt.replaceFirst(' ', 'T'));
      return '${dt.hour.toString().padLeft(2, '0')}:'
          '${dt.minute.toString().padLeft(2, '0')}';
    } catch (_) {
      return '';
    }
  }
}

/// ✅ جديد — الرسالة المثبّتة في المحادثة
class PinnedMessage {
  final int id;
  final String? content;
  final String? caption;
  final String messageType;
  final String? mediaUrl;
  final int senderId;
  final String senderName;
  final String createdAt;

  PinnedMessage({
    required this.id,
    this.content,
    this.caption,
    required this.messageType,
    this.mediaUrl,
    required this.senderId,
    required this.senderName,
    required this.createdAt,
  });

  factory PinnedMessage.fromJson(Map<String, dynamic> j) => PinnedMessage(
        id: ConversationModel._toInt(j['id']),
        content: j['content']?.toString(),
        caption: j['caption']?.toString(),
        messageType: j['message_type']?.toString() ?? 'text',
        mediaUrl: j['media_url']?.toString(),
        senderId: ConversationModel._toInt(j['sender_id']),
        senderName: j['sender_name']?.toString() ?? '',
        createdAt: j['created_at']?.toString() ?? '',
      );

  String get preview {
    if (content?.isNotEmpty == true) return content!;
    if (caption?.isNotEmpty == true) return caption!;
    switch (messageType) {
      case 'image':
        return '📷 صورة';
      case 'video':
        return '🎥 فيديو';
      case 'audio':
        return '🎤 صوت';
      case 'file':
        return '📄 ملف';
      default:
        return '';
    }
  }
}