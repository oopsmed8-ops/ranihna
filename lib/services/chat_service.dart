// lib/services/chat_service.dart

import '../core/api_client.dart';
import '../core/constants.dart';
import '../core/session_manager.dart';
import '../models/conversation_model.dart';
import '../models/message_model.dart';

class ChatService {
  // ═══════════════════════════════════════════════════════════════
  // Conversations
  // ═══════════════════════════════════════════════════════════════

  /// جلب قائمة المحادثات (يستثني المؤرشفة افتراضياً)
  static Future<List<ConversationModel>> fetchConversations({
    bool includeArchived = false,
    int limit = 100,
  }) async {
    final u = await SessionManager.getUser();
    if (u == null) return [];

    final q = includeArchived ? '&include_archived=true' : '';
    final res = await ApiClient.get(
      AppConstants.full(
          '${AppConstants.epChatConversations}?user_id=${u['id']}&limit=$limit$q'),
    );

    if (res['success'] != true) return [];

    return ((res['conversations'] as List?) ?? [])
        .map((e) =>
            ConversationModel.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();
  }

  /// ✅ المحادثات المؤرشفة فقط
  static Future<List<ConversationModel>> fetchArchivedConversations({
    int limit = 100,
  }) async {
    final u = await SessionManager.getUser();
    if (u == null) return [];

    final res = await ApiClient.get(
      AppConstants.full(
          '/api/chat/conversations/archived?user_id=${u['id']}&limit=$limit'),
    );

    if (res['success'] != true) return [];

    return ((res['conversations'] as List?) ?? [])
        .map((e) =>
            ConversationModel.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();
  }

  /// ✅ جلب محادثة واحدة (بدون تحميل كل المحادثات)
  static Future<ConversationModel?> fetchConversationById(int convId) async {
    final u = await SessionManager.getUser();
    if (u == null) return null;

    final res = await ApiClient.get(
      AppConstants.full('/api/chat/conversations/$convId?user_id=${u['id']}'),
    );

    if (res['success'] != true) return null;
    if (res['conversation'] is! Map) return null;

    return ConversationModel.fromJson(
      Map<String, dynamic>.from(res['conversation'] as Map),
    );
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

  static Future<Map<String, dynamic>> deleteConversation(
      int conversationId) async {
    final u = await SessionManager.getUser();
    if (u == null) {
      return {'success': false, 'message': 'يجب تسجيل الدخول'};
    }

    return ApiClient.post(
      AppConstants.full(
          '${AppConstants.epChatConversations}/$conversationId/delete'),
      {'user_id': u['id']},
    );
  }

  // ─── إعدادات المحادثة ───

  static Future<Map<String, dynamic>> pinConversation(
      int conversationId) async {
    final u = await SessionManager.getUser();
    if (u == null) return {'success': false, 'message': 'يجب تسجيل الدخول'};

    return ApiClient.post(
      AppConstants.full(
          '${AppConstants.epChatConversations}/$conversationId/pin'),
      {'user_id': u['id']},
    );
  }

  /// كتم مؤقت/دائم/إلغاء
  /// [durationSeconds]:
  ///   - null  → toggle كتم دائم
  ///   - 0     → إلغاء الكتم
  ///   - >0    → كتم مؤقت (28800 = 8 ساعات)
  static Future<Map<String, dynamic>> muteConversation(
    int conversationId, {
    int? durationSeconds,
  }) async {
    final u = await SessionManager.getUser();
    if (u == null) return {'success': false, 'message': 'يجب تسجيل الدخول'};

    return ApiClient.post(
      AppConstants.full(
          '${AppConstants.epChatConversations}/$conversationId/mute'),
      {
        'user_id': u['id'],
        if (durationSeconds != null) 'duration_seconds': durationSeconds,
      },
    );
  }

  static Future<Map<String, dynamic>> archiveConversation(
      int conversationId) async {
    final u = await SessionManager.getUser();
    if (u == null) return {'success': false, 'message': 'يجب تسجيل الدخول'};

    return ApiClient.post(
      AppConstants.full(
          '${AppConstants.epChatConversations}/$conversationId/archive'),
      {'user_id': u['id']},
    );
  }

  // ═══════════════════════════════════════════════════════════════
  // Messages
  // ═══════════════════════════════════════════════════════════════

  /// جلب رسائل مع cursor-based pagination
  /// [beforeId] — لجلب الرسائل الأقدم من هذا الـ id (lazy load)
  static Future<List<MessageModel>> fetchMessages(
    int conversationId, {
    int limit = 50,
    int offset = 0,
    int? beforeId,
  }) async {
    final u = await SessionManager.getUser();
    if (u == null) return [];

    var url =
        '${AppConstants.epChatConversations}/$conversationId/messages?user_id=${u['id']}&limit=$limit&offset=$offset';
    if (beforeId != null) url += '&before_id=$beforeId';

    final res = await ApiClient.get(AppConstants.full(url));

    if (res['success'] != true) return [];

    return ((res['messages'] as List?) ?? [])
        .map((e) => MessageModel.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();
  }

  /// إرسال رسالة — يدعم caption + local_id
  static Future<Map<String, dynamic>> sendMessage({
    required int conversationId,
    required String content,
    String messageType = 'text',
    String? mediaUrl,
    int? replyToId,
    String? caption,
    String? localId,
    Map<String, dynamic>? metadata,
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
        if (replyToId != null) 'reply_to_id': replyToId,
        if (caption != null) 'caption': caption,
        if (localId != null) 'local_id': localId,
        if (metadata != null) 'metadata': metadata,
      },
    );
  }

  /// تعديل رسالة — ذكي (content للنص، caption للوسائط)
  static Future<Map<String, dynamic>> editMessage(
    int messageId,
    String newContent,
  ) async {
    final u = await SessionManager.getUser();
    if (u == null) return {'success': false, 'message': 'يجب تسجيل الدخول'};

    return ApiClient.post(
      AppConstants.full('/api/chat/messages/$messageId/edit'),
      {
        'user_id': u['id'],
        'content': newContent,
      },
    );
  }

  static Future<Map<String, dynamic>> deleteMessage(
    int messageId, {
    bool forEveryone = false,
  }) async {
    final u = await SessionManager.getUser();
    if (u == null) return {'success': false, 'message': 'يجب تسجيل الدخول'};

    return ApiClient.post(
      AppConstants.full('/api/chat/messages/$messageId/delete'),
      {
        'user_id': u['id'],
        'for_everyone': forEveryone,
      },
    );
  }

  static Future<Map<String, dynamic>> forwardMessage(
    int messageId,
    int toConversationId,
  ) async {
    final u = await SessionManager.getUser();
    if (u == null) return {'success': false, 'message': 'يجب تسجيل الدخول'};

    return ApiClient.post(
      AppConstants.full('/api/chat/messages/$messageId/forward'),
      {
        'user_id': u['id'],
        'to_conversation_id': toConversationId,
      },
    );
  }

  // ─── تفاعلات الرسائل ───

  static Future<Map<String, dynamic>> toggleMessageReaction(
    int messageId,
    String reaction,
  ) async {
    final u = await SessionManager.getUser();
    if (u == null) return {'success': false, 'message': 'يجب تسجيل الدخول'};

    return ApiClient.post(
      AppConstants.full('/api/chat/messages/$messageId/react'),
      {
        'user_id': u['id'],
        'reaction': reaction,
      },
    );
  }

  static Future<Map<String, dynamic>> fetchMessageReactions(
    int messageId,
  ) async {
    final res = await ApiClient.get(
      AppConstants.full('/api/chat/messages/$messageId/reactions'),
    );

    if (res['success'] != true) return {'summary': {}, 'total': 0};
    return res;
  }

  // ═══════════════════════════════════════════════════════════════
  // Pin Message داخل المحادثة
  // ═══════════════════════════════════════════════════════════════

  static Future<Map<String, dynamic>?> fetchPinnedMessage(
      int conversationId) async {
    final u = await SessionManager.getUser();
    if (u == null) return null;

    final res = await ApiClient.get(
      AppConstants.full(
          '/api/chat/conversations/$conversationId/pinned-message?user_id=${u['id']}'),
    );

    if (res['success'] != true) return null;
    if (res['pinned_message'] == null) return null;
    return Map<String, dynamic>.from(res['pinned_message'] as Map);
  }

  static Future<Map<String, dynamic>> pinMessage(int messageId) async {
    final u = await SessionManager.getUser();
    if (u == null) return {'success': false, 'message': 'يجب تسجيل الدخول'};

    return ApiClient.post(
      AppConstants.full('/api/chat/messages/$messageId/pin'),
      {'user_id': u['id']},
    );
  }

  static Future<Map<String, dynamic>> unpinMessage(int messageId) async {
    final u = await SessionManager.getUser();
    if (u == null) return {'success': false, 'message': 'يجب تسجيل الدخول'};

    return ApiClient.post(
      AppConstants.full('/api/chat/messages/$messageId/unpin'),
      {'user_id': u['id']},
    );
  }

  // ═══════════════════════════════════════════════════════════════
  // Read / Unread
  // ═══════════════════════════════════════════════════════════════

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

  // ═══════════════════════════════════════════════════════════════
  // Typing & Presence
  // ═══════════════════════════════════════════════════════════════

  static Future<List<int>> getTypingUsers(int conversationId) async {
    final u = await SessionManager.getUser();
    if (u == null) return [];

    try {
      final res = await ApiClient.get(
        AppConstants.full(
            '/api/chat/typing/$conversationId?user_id=${u['id']}'),
      );

      if (res['success'] != true) return [];

      return ((res['typing_users'] as List?) ?? [])
          .map((e) => e is int ? e : int.tryParse(e.toString()) ?? 0)
          .where((e) => e > 0)
          .toList();
    } catch (_) {
      return [];
    }
  }

  static Future<void> setTyping(int conversationId) async {
    final u = await SessionManager.getUser();
    if (u == null) return;

    try {
      await ApiClient.post(
        AppConstants.full('/api/chat/typing'),
        {
          'conversation_id': conversationId,
          'user_id': u['id'],
        },
      );
    } catch (_) {}
  }

  static Future<Map<String, dynamic>?> getPresence(int userId) async {
    try {
      final res = await ApiClient.get(
        AppConstants.full('/api/chat/presence/$userId'),
      );

      if (res['success'] != true) return null;

      return (res['presence'] as Map?)?.cast<String, dynamic>();
    } catch (_) {
      return null;
    }
  }

  static Future<void> setPresence(bool isOnline) async {
    final u = await SessionManager.getUser();
    if (u == null) return;

    try {
      await ApiClient.post(
        AppConstants.full('/api/chat/presence'),
        {
          'user_id': u['id'],
          'is_online': isOnline,
        },
      );
    } catch (_) {}
  }

  // ═══════════════════════════════════════════════════════════════
  // Block
  // ═══════════════════════════════════════════════════════════════

  static Future<Map<String, dynamic>> toggleBlock(int blockedUserId) async {
    final u = await SessionManager.getUser();
    if (u == null) return {'success': false, 'message': 'يجب تسجيل الدخول'};

    return ApiClient.post(
      AppConstants.full('/api/chat/block'),
      {
        'blocker_id': u['id'],
        'blocked_id': blockedUserId,
      },
    );
  }

  static Future<List<Map<String, dynamic>>> fetchBlockedUsers() async {
    final u = await SessionManager.getUser();
    if (u == null) return [];

    final res = await ApiClient.get(
      AppConstants.full('/api/chat/blocked?user_id=${u['id']}'),
    );

    if (res['success'] != true) return [];

    return ((res['blocked'] as List?) ?? [])
        .map((e) => Map<String, dynamic>.from(e as Map))
        .toList();
  }

  // ═══════════════════════════════════════════════════════════════
  // Search
  // ═══════════════════════════════════════════════════════════════

  static Future<List<ConversationModel>> search(String query) async {
    final u = await SessionManager.getUser();
    if (u == null) return [];

    final encoded = Uri.encodeComponent(query);
    final res = await ApiClient.get(
      AppConstants.full(
          '${AppConstants.epChatSearch}?user_id=${u['id']}&q=$encoded'),
    );

    if (res['success'] != true) return [];

    return ((res['conversations'] as List?) ?? [])
        .map((e) =>
            ConversationModel.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();
  }

  static Future<List<MessageModel>> searchInConversation(
    int conversationId,
    String query,
  ) async {
    final u = await SessionManager.getUser();
    if (u == null) return [];

    final encoded = Uri.encodeComponent(query);
    final res = await ApiClient.get(
      AppConstants.full(
          '/api/chat/conversations/$conversationId/search?user_id=${u['id']}&q=$encoded'),
    );

    if (res['success'] != true) return [];

    return ((res['results'] as List?) ?? [])
        .map((e) => MessageModel.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();
  }

  // ═══════════════════════════════════════════════════════════════
  // User Suggestions
  // ═══════════════════════════════════════════════════════════════

  static Future<List<Map<String, dynamic>>> fetchUserSuggestions(
    String query, {
    int limit = 20,
  }) async {
    if (query.trim().length < 2) return [];

    try {
      final res = await ApiClient.get(
        AppConstants.full(
            '/api/users/search?q=${Uri.encodeComponent(query)}&limit=$limit'),
      );

      if (res['success'] != true) return [];

      return ((res['users'] as List?) ?? [])
          .map((e) => Map<String, dynamic>.from(e as Map))
          .toList();
    } catch (_) {
      return [];
    }
  }

  // ═══════════════════════════════════════════════════════════════
  // ✅ v2.1 — خلفية المحادثة المشتركة (يراها الطرفان)
  // ═══════════════════════════════════════════════════════════════

  /// جلب خلفية المحادثة المشتركة
  /// Returns: Map of background_config مباشرة، أو null
  static Future<Map<String, dynamic>?> fetchConversationBackground(
      int conversationId) async {
    final u = await SessionManager.getUser();
    if (u == null) return null;

    final res = await ApiClient.get(
      AppConstants.full(
          '/api/chat/conversations/$conversationId/background?user_id=${u['id']}'),
    );

    if (res['success'] != true) return null;
    if (res['background'] == null) return null;

    final bg = Map<String, dynamic>.from(res['background'] as Map);
    final cfg = bg['background_config'];
    if (cfg is Map) {
      return Map<String, dynamic>.from(cfg);
    }
    return null;
  }

  /// حفظ خلفية المحادثة (يراها الطرفان)
  static Future<Map<String, dynamic>> setConversationBackground(
    int conversationId,
    Map<String, dynamic> config,
  ) async {
    final u = await SessionManager.getUser();
    if (u == null) return {'success': false, 'message': 'يجب تسجيل الدخول'};

    return ApiClient.post(
      AppConstants.full(
          '/api/chat/conversations/$conversationId/background/set'),
      {
        'user_id': u['id'],
        'config': config,
      },
    );
  }

  /// إعادة تعيين خلفية المحادثة (ترجع للافتراضي)
  static Future<Map<String, dynamic>> resetConversationBackground(
      int conversationId) async {
    final u = await SessionManager.getUser();
    if (u == null) return {'success': false, 'message': 'يجب تسجيل الدخول'};

    return ApiClient.post(
      AppConstants.full(
          '/api/chat/conversations/$conversationId/background/reset'),
      {'user_id': u['id']},
    );
  }

  // ═══════════════════════════════════════════════════════════════
  // Chat Preferences (خلفية شخصية — legacy)
  // ═══════════════════════════════════════════════════════════════

  static Future<Map<String, dynamic>?> fetchChatPreference({
    int? conversationId,
  }) async {
    final u = await SessionManager.getUser();
    if (u == null) return null;

    var url = '/api/chat/preferences?user_id=${u['id']}';
    if (conversationId != null) url += '&conversation_id=$conversationId';

    final res = await ApiClient.get(AppConstants.full(url));

    if (res['success'] != true) return null;
    if (res['preference'] == null) return null;
    return Map<String, dynamic>.from(res['preference'] as Map);
  }

  static Future<Map<String, dynamic>> setChatPreference({
    int? conversationId,
    required Map<String, dynamic> config,
  }) async {
    final u = await SessionManager.getUser();
    if (u == null) return {'success': false, 'message': 'يجب تسجيل الدخول'};

    return ApiClient.post(
      AppConstants.full('/api/chat/preferences/set'),
      {
        'user_id': u['id'],
        if (conversationId != null) 'conversation_id': conversationId,
        'config': config,
      },
    );
  }

  static Future<Map<String, dynamic>> resetChatPreference({
    int? conversationId,
  }) async {
    final u = await SessionManager.getUser();
    if (u == null) return {'success': false, 'message': 'يجب تسجيل الدخول'};

    return ApiClient.post(
      AppConstants.full('/api/chat/preferences/reset'),
      {
        'user_id': u['id'],
        if (conversationId != null) 'conversation_id': conversationId,
      },
    );
  }

  // ═══════════════════════════════════════════════════════════════
  // Stats
  // ═══════════════════════════════════════════════════════════════

  static Future<Map<String, dynamic>> fetchStats() async {
    final u = await SessionManager.getUser();
    if (u == null) return {};

    try {
      final res = await ApiClient.get(
        AppConstants.full('/api/chat/stats?user_id=${u['id']}'),
      );

      if (res['success'] != true) return {};

      return (res['stats'] as Map?)?.cast<String, dynamic>() ?? {};
    } catch (_) {
      return {};
    }
  }
}