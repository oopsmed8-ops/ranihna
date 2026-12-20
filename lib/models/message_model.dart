// lib/models/message_model.dart

class MessageModel {
  final int id;
  final int conversationId;
  final int senderId;
  final String senderName;
  final String senderAvatar;
  final String content;
  final String? caption;              // ✅ جديد
  final String messageType;
  final String? mediaUrl;
  final int? replyToId;
  final bool isRead;
  final String createdAt;

  // ✅ جديد
  final String? editedAt;
  final String status;                // sending/sent/delivered/read/failed
  final String? localId;
  final bool isDeleted;
  final String? deletedAt;

  final Map<String, int> reactions;
  final String? myReaction;
  final ReplyTo? replyTo;

  MessageModel({
    required this.id,
    required this.conversationId,
    required this.senderId,
    required this.senderName,
    required this.senderAvatar,
    required this.content,
    this.caption,
    required this.messageType,
    this.mediaUrl,
    this.replyToId,
    required this.isRead,
    required this.createdAt,
    this.editedAt,
    this.status = 'sent',
    this.localId,
    this.isDeleted = false,
    this.deletedAt,
    this.reactions = const {},
    this.myReaction,
    this.replyTo,
  });

  factory MessageModel.fromJson(Map<String, dynamic> j) {
    final rawReactions = j['reactions'];
    Map<String, int> reactions = {};
    if (rawReactions is Map) {
      reactions = rawReactions.map(
        (k, v) => MapEntry(
          k.toString(),
          v is num ? v.toInt() : int.tryParse(v.toString()) ?? 0,
        ),
      );
    }

    return MessageModel(
      id: _toInt(j['id']),
      conversationId: _toInt(j['conversation_id']),
      senderId: _toInt(j['sender_id']),
      senderName: j['sender_name']?.toString() ?? '',
      senderAvatar: j['sender_avatar']?.toString() ?? '',
      content: j['content']?.toString() ?? '',
      caption: j['caption']?.toString(),
      messageType: j['message_type']?.toString() ?? 'text',
      mediaUrl: j['media_url']?.toString(),
      replyToId: _toIntOrNull(j['reply_to_id']),
      isRead: _toBool(j['is_read']),
      createdAt: j['created_at']?.toString() ?? '',
      editedAt: j['edited_at']?.toString(),
      status: j['status']?.toString() ?? 'sent',
      localId: j['local_id']?.toString(),
      isDeleted: _toBool(j['is_deleted']),
      deletedAt: j['deleted_at']?.toString(),
      reactions: reactions,
      myReaction: j['my_reaction']?.toString(),
      replyTo: j['reply_to'] is Map
          ? ReplyTo.fromJson(Map<String, dynamic>.from(j['reply_to'] as Map))
          : null,
    );
  }

  MessageModel copyWith({
    int? id,
    String? content,
    String? caption,
    bool? isRead,
    String? editedAt,
    String? status,
    bool? isDeleted,
    Map<String, int>? reactions,
    String? myReaction,
    bool clearMyReaction = false,
  }) =>
      MessageModel(
        id: id ?? this.id,
        conversationId: conversationId,
        senderId: senderId,
        senderName: senderName,
        senderAvatar: senderAvatar,
        content: content ?? this.content,
        caption: caption ?? this.caption,
        messageType: messageType,
        mediaUrl: mediaUrl,
        replyToId: replyToId,
        isRead: isRead ?? this.isRead,
        createdAt: createdAt,
        editedAt: editedAt ?? this.editedAt,
        status: status ?? this.status,
        localId: localId,
        isDeleted: isDeleted ?? this.isDeleted,
        deletedAt: deletedAt,
        reactions: reactions ?? this.reactions,
        myReaction:
            clearMyReaction ? null : (myReaction ?? this.myReaction),
        replyTo: replyTo,
      );

  // ─── Helpers ───
  bool get isImage => messageType == 'image';
  bool get isVideo => messageType == 'video';
  bool get isAudio => messageType == 'audio';
  bool get isFile => messageType == 'file';
  bool get isText => messageType == 'text';
  bool get isEdited => editedAt != null && editedAt!.isNotEmpty;
  bool get hasReactions => reactions.isNotEmpty;
  bool get hasReply => replyTo != null;
  bool get hasCaption => caption != null && caption!.isNotEmpty;
  bool get isPending => status == 'sending';
  bool get isFailed => status == 'failed';

  int get totalReactions =>
      reactions.values.fold(0, (sum, count) => sum + count);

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

  static int _toInt(dynamic v) {
    if (v is int) return v;
    if (v is num) return v.toInt();
    return int.tryParse(v?.toString() ?? '') ?? 0;
  }

  static int? _toIntOrNull(dynamic v) {
    if (v == null) return null;
    if (v is int) return v;
    if (v is num) return v.toInt();
    return int.tryParse(v.toString());
  }

  static bool _toBool(dynamic v) {
    if (v is bool) return v;
    if (v is int) return v == 1;
    if (v is num) return v != 0;
    final s = v?.toString().toLowerCase() ?? '';
    return s == 'true' || s == '1';
  }
}

class ReplyTo {
  final int id;
  final String? content;
  final String? caption;
  final String messageType;
  final int senderId;
  final String senderName;

  ReplyTo({
    required this.id,
    this.content,
    this.caption,
    this.messageType = 'text',
    required this.senderId,
    required this.senderName,
  });

  factory ReplyTo.fromJson(Map<String, dynamic> j) => ReplyTo(
        id: MessageModel._toInt(j['id']),
        content: j['content']?.toString(),
        caption: j['caption']?.toString(),
        messageType: j['message_type']?.toString() ?? 'text',
        senderId: MessageModel._toInt(j['sender_id']),
        senderName: j['sender_name']?.toString() ?? '',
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