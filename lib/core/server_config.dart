import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'api_client.dart';
import 'constants.dart';

class ServerConfig {
  /// يقبل فقط روابط https صالحة (http مسموح في وضع التطوير فقط) وبلا
  /// بيانات اعتماد داخل الرابط. يحمي من ملف إعدادات بعيد معدَّل/مخترَق.
  static String? sanitizeServerUrl(String? raw) {
    if (raw == null) return null;
    var v = raw.trim();
    if (v.isEmpty) return null;
    if (v.endsWith('/')) v = v.substring(0, v.length - 1);
    final u = Uri.tryParse(v);
    if (u == null || !u.hasAuthority || u.host.isEmpty) return null;
    if (u.userInfo.isNotEmpty || u.hasQuery || u.hasFragment) return null;
    final scheme = u.scheme.toLowerCase();
    if (scheme != 'https' && !(kDebugMode && scheme == 'http')) return null;
    return v;
  }

  /// يجلب الـ URL من GitHub ويحفظه
  static Future<String?> fetchFromGithub() async {
    try {
      final res = await ApiClient.get(AppConstants.githubConfigUrl);
      final clean = sanitizeServerUrl(res['server_url']?.toString());
      if (clean == null) return null;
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
    final url = sanitizeServerUrl(p.getString(AppConstants.kServerUrl));
    if (url != null) {
      AppConstants.serverUrl = url;
    }
    return url;
  }

  /// يختبر الاتصال بالسيرفر
  static Future<bool> testConnection() async {
    if (AppConstants.serverUrl.isEmpty) return false;
    final res = await ApiClient.get(AppConstants.full(AppConstants.epTest));
    if (res['status']?.toString() == 'ok' || res['success'] == true) {
      return true;
    }
    // Older server builds have no /healthz: the root route answers instead.
    // (A 404 here still means "the server is reachable but old", not "down".)
    final root = await ApiClient.get(AppConstants.serverUrl);
    return root['success'] == true;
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