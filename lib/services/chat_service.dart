import '../core/api_client.dart';
import '../core/constants.dart';
import '../core/session_manager.dart';
import '../models/conversation_model.dart';
import '../models/message_model.dart';

class ChatService {
  // ============================================================
  // Conversations
  // ============================================================
  static Future<List<ConversationModel>> fetchConversations() async {
    final u = await SessionManager.getUser();
    if (u == null) return [];

    final res = await ApiClient.get(
      AppConstants.full(
          '${AppConstants.epChatConversations}?user_id=${u['id']}'),
    );

    if (res['success'] != true) return [];

    final list = (res['conversations'] as List?) ?? [];
    return list
        .map((e) =>
            ConversationModel.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();
  }

  static Future<int?> startConversation(int otherUserId) async {
    final u = await SessionManager.getUser();
    if (u == null) return null;

    final res = await ApiClient.post(
      AppConstants.full(AppConstants.epChatConversationsStart),
      {
        'user1_id': u['id'],
        'user2_id': otherUserId,
      },
    );

    if (res['success'] != true) return null;

    final id = res['conversation_id'];
    if (id is int) return id;
    if (id is num) return id.toInt();
    return int.tryParse(id?.toString() ?? '');
  }

  static Future<bool> deleteConversation(int conversationId) async {
    final u = await SessionManager.getUser();
    if (u == null) return false;

    final res = await ApiClient.post(
      AppConstants.full(
          '${AppConstants.epChatConversations}/$conversationId/delete'),
      {'user_id': u['id']},
    );

    return res['success'] == true;
  }

  // ============================================================
  // Messages
  // ============================================================
  static Future<List<MessageModel>> fetchMessages(int conversationId) async {
    final u = await SessionManager.getUser();
    if (u == null) return [];

    final res = await ApiClient.get(
      AppConstants.full(
          '${AppConstants.epChatConversations}/$conversationId/messages?user_id=${u['id']}'),
    );

    if (res['success'] != true) return [];

    final list = (res['messages'] as List?) ?? [];
    return list
        .map((e) =>
            MessageModel.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();
  }

  static Future<Map<String, dynamic>> sendMessage({
    required int conversationId,
    required String content,
    String messageType = 'text',
    String? mediaUrl,
  }) async {
    final u = await SessionManager.getUser();
    if (u == null) {
      return {'success': false, 'message': 'يجب تسجيل الدخول'};
    }

    return ApiClient.post(
      AppConstants.full(AppConstants.epChatMessagesSend),
      {
        'conversation_id': conversationId,
        'sender_id': u['id'],
        'content': content,
        'message_type': messageType,
        if (mediaUrl != null) 'media_url': mediaUrl,
      },
    );
  }

  // ✅ جديد: حذف رسالة واحدة
  static Future<bool> deleteMessage(int messageId) async {
    final u = await SessionManager.getUser();
    if (u == null) return false;

    final res = await ApiClient.post(
      AppConstants.full('/api/chat/messages/$messageId/delete'),
      {'user_id': u['id']},
    );

    return res['success'] == true;
  }

  // ============================================================
  // Read Status
  // ============================================================
  static Future<bool> markAsRead(int conversationId) async {
    final u = await SessionManager.getUser();
    if (u == null) return false;

    final res = await ApiClient.post(
      AppConstants.full(AppConstants.epChatMessagesRead),
      {
        'conversation_id': conversationId,
        'user_id': u['id'],
      },
    );

    return res['success'] == true;
  }

  // ============================================================
  // Unread Count
  // ============================================================
  static Future<int> fetchUnreadCount() async {
    final u = await SessionManager.getUser();
    if (u == null) return 0;

    final res = await ApiClient.get(
      AppConstants.full('${AppConstants.epChatUnread}?user_id=${u['id']}'),
    );

    if (res['success'] != true) return 0;

    final c = res['count'];
    if (c is int) return c;
    if (c is num) return c.toInt();
    return int.tryParse(c?.toString() ?? '0') ?? 0;
  }

  // ============================================================
  // Search
  // ============================================================
  static Future<List<ConversationModel>> search(String query) async {
    final u = await SessionManager.getUser();
    if (u == null) return [];

    final encoded = Uri.encodeComponent(query);
    final res = await ApiClient.get(
      AppConstants.full(
          '${AppConstants.epChatSearch}?user_id=${u['id']}&q=$encoded'),
    );

    if (res['success'] != true) return [];

    final list = (res['conversations'] as List?) ?? [];
    return list
        .map((e) =>
            ConversationModel.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();
  }
}