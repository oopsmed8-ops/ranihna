import 'package:shared_preferences/shared_preferences.dart';
import 'api_client.dart';
import 'constants.dart';

class ServerConfig {
  /// يجلب الـ URL من GitHub ويحفظه
  static Future<String?> fetchFromGithub() async {
    try {
      final res = await ApiClient.get(AppConstants.githubConfigUrl);
      final url = res['server_url'] as String?;
      if (url == null || url.isEmpty) return null;

      final clean = url.endsWith('/') ? url.substring(0, url.length - 1) : url;
      AppConstants.serverUrl = clean;

      final p = await SharedPreferences.getInstance();
      await p.setString(AppConstants.kServerUrl, clean);

      return clean;
    } catch (_) {
      return null;
    }
  }

  /// يقرأ الـ URL من التخزين المحلي
  static Future<String?> loadCached() async {
    final p = await SharedPreferences.getInstance();
    final url = p.getString(AppConstants.kServerUrl);
    if (url != null && url.isNotEmpty) {
      AppConstants.serverUrl = url;
    }
    return url;
  }

  /// يختبر الاتصال بالسيرفر
  static Future<bool> testConnection() async {
    if (AppConstants.serverUrl.isEmpty) return false;
    final res = await ApiClient.get(AppConstants.full(AppConstants.epTest));
    return res['success'] == true;
  }

  /// يجلب ويتحقق معاً
  static Future<bool> init() async {
    await loadCached();

    if (AppConstants.serverUrl.isNotEmpty) {
      if (await testConnection()) return true;
    }

    final url = await fetchFromGithub();
    if (url == null) return false;

    return await testConnection();
  }
}