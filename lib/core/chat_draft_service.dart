// lib/core/chat_draft_service.dart

import 'package:shared_preferences/shared_preferences.dart';

class ChatDraftService {
  static String _key(int convId) => 'chat_draft_$convId';

  static Future<String?> getDraft(int conversationId) async {
    try {
      final p = await SharedPreferences.getInstance();
      return p.getString(_key(conversationId));
    } catch (_) {
      return null;
    }
  }

  static Future<void> saveDraft(int conversationId, String text) async {
    try {
      final p = await SharedPreferences.getInstance();
      if (text.trim().isEmpty) {
        await p.remove(_key(conversationId));
      } else {
        await p.setString(_key(conversationId), text);
      }
    } catch (_) {}
  }

  static Future<void> clearDraft(int conversationId) async {
    try {
      final p = await SharedPreferences.getInstance();
      await p.remove(_key(conversationId));
    } catch (_) {}
  }

  static Future<Map<int, String>> getAllDrafts() async {
    try {
      final p = await SharedPreferences.getInstance();
      final keys = p.getKeys().where((k) => k.startsWith('chat_draft_'));
      final map = <int, String>{};
      for (final k in keys) {
        final id = int.tryParse(k.replaceFirst('chat_draft_', ''));
        if (id != null) {
          final v = p.getString(k);
          if (v != null && v.isNotEmpty) map[id] = v;
        }
      }
      return map;
    } catch (_) {
      return {};
    }
  }
}