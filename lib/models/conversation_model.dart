class ConversationModel {
  final int id;
  final int user1Id;
  final int user2Id;
  final String? lastMessageAt;
  final String createdAt;
  final ConversationUser? otherUser;
  final LastMessage? lastMessage;
  final int unreadCount;

  ConversationModel({
    required this.id,
    required this.user1Id,
    required this.user2Id,
    this.lastMessageAt,
    required this.createdAt,
    this.otherUser,
    this.lastMessage,
    required this.unreadCount,
  });

  factory ConversationModel.fromJson(Map<String, dynamic> j) =>
      ConversationModel(
        id: j['id'] ?? 0,
        user1Id: j['user1_id'] ?? 0,
        user2Id: j['user2_id'] ?? 0,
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
        unreadCount: j['unread_count'] ?? 0,
      );
}

class ConversationUser {
  final int id;
  final String name;
  final String avatarUrl;
  final bool isVerified;

  ConversationUser({
    required this.id,
    required this.name,
    required this.avatarUrl,
    required this.isVerified,
  });

  factory ConversationUser.fromJson(Map<String, dynamic> j) =>
      ConversationUser(
        id: j['id'] ?? 0,
        name: j['name'] ?? '',
        avatarUrl: j['avatar_url'] ?? '',
        isVerified: j['is_verified'] == 1 || j['is_verified'] == true,
      );
}

class LastMessage {
  final int id;
  final String content;
  final String messageType;
  final String? mediaUrl;
  final int senderId;
  final String createdAt;
  final bool isRead;

  LastMessage({
    required this.id,
    required this.content,
    required this.messageType,
    this.mediaUrl,
    required this.senderId,
    required this.createdAt,
    required this.isRead,
  });

  factory LastMessage.fromJson(Map<String, dynamic> j) => LastMessage(
        id: j['id'] ?? 0,
        content: j['content'] ?? '',
        messageType: j['message_type'] ?? 'text',
        mediaUrl: j['media_url'],
        senderId: j['sender_id'] ?? 0,
        createdAt: j['created_at']?.toString() ?? '',
        isRead: j['is_read'] == 1 || j['is_read'] == true,
      );

  String get preview {
    if (messageType == 'image') return '📷 صورة';
    if (messageType == 'video') return '🎥 فيديو';
    if (messageType == 'audio') return '🎤 صوت';
    return content;
  }
}