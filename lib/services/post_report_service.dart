import 'package:shared_preferences/shared_preferences.dart';

/// Local report simulation until a real server-side report endpoint exists.
/// It deliberately does not claim that a report reached the backend.
class PostReportService {
  static const _key = 'locally_reported_post_ids_v1';

  static Future<bool> hasReported(int postId) async {
    final prefs = await SharedPreferences.getInstance();
    return (prefs.getStringList(_key) ?? []).contains('$postId');
  }

  static Future<void> report({required int postId, required String reason}) async {
    final prefs = await SharedPreferences.getInstance();
    final ids = prefs.getStringList(_key) ?? <String>[];
    if (!ids.contains('$postId')) {
      ids.add('$postId');
      await prefs.setStringList(_key, ids);
    }
    // The reason is intentionally not sent anywhere because the current
    // backend does not expose a report endpoint in SocialService.
    await prefs.setString('local_report_reason_$postId', reason);
  }
}
