class MessageModel {
  final int id;
  final int conversationId;
  final int senderId;
  final String senderName;
  final String senderAvatar;
  final String content;
  final String messageType;
  final String? mediaUrl;
  final int? replyToId;
  final bool isRead;
  final String createdAt;

  MessageModel({
    required this.id,
    required this.conversationId,
    required this.senderId,
    required this.senderName,
    required this.senderAvatar,
    required this.content,
    required this.messageType,
    this.mediaUrl,
    this.replyToId,
    required this.isRead,
    required this.createdAt,
  });

  factory MessageModel.fromJson(Map<String, dynamic> j) => MessageModel(
        id: j['id'] ?? 0,
        conversationId: j['conversation_id'] ?? 0,
        senderId: j['sender_id'] ?? 0,
        senderName: j['sender_name'] ?? '',
        senderAvatar: j['sender_avatar'] ?? '',
        content: j['content'] ?? '',
        messageType: j['message_type'] ?? 'text',
        mediaUrl: j['media_url'],
        replyToId: j['reply_to_id'],
        isRead: j['is_read'] == 1 || j['is_read'] == true,
        createdAt: j['created_at']?.toString() ?? '',
      );

  bool get isImage => messageType == 'image';
  bool get isVideo => messageType == 'video';
  bool get isAudio => messageType == 'audio';

  String get time {
    if (createdAt.isEmpty) return '';
    try {
      final dt = DateTime.parse(createdAt.replaceFirst(' ', 'T'));
      return '${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
    } catch (_) {
      return '';
    }
  }
}