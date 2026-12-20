import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'app_strings.dart';
import 'constants.dart';

class ApiClient {
  static const Duration _timeout = Duration(seconds: 30);
  static const Duration _longTimeout = Duration(seconds: 60);

  // ═══════════════════════════════════════════════════════════════
  // 🔐 Access token (signed by the server at /api/login)
  // ═══════════════════════════════════════════════════════════════
  static const String _kTokenKey = 'auth_access_token';
  static String? _token;

  /// Called (once per burst) when the server rejects our session with 401 on a
  /// protected route. main.dart wires this to "log out and open LoginScreen".
  static Future<void> Function()? onUnauthorized;
  static bool _expiring = false;

  static String? get token => _token;
  static bool get hasToken => _token != null && _token!.isNotEmpty;

  static Future<void> loadToken() async {
    final p = await SharedPreferences.getInstance();
    final t = p.getString(_kTokenKey);
    _token = (t == null || t.isEmpty) ? null : t;
  }

  static Future<void> setToken(String? value) async {
    final p = await SharedPreferences.getInstance();
    if (value == null || value.isEmpty) {
      _token = null;
      await p.remove(_kTokenKey);
    } else {
      _token = value;
      await p.setString(_kTokenKey, value);
    }
  }

  static Future<void> clearToken() => setToken(null);

  /// True only for URLs on OUR server. The token must never be sent to third
  /// parties (e.g. the GitHub raw config URL).
  static bool _isOurServer(String url) {
    final base = AppConstants.serverUrl;
    if (base.isEmpty) return false;
    // مقارنة الأصل (scheme + host + port) وليس startsWith، لأن
    // "https://srv.com.evil.com" يبدأ بـ "https://srv.com" ويسرّب التوكن.
    final b = Uri.tryParse(base);
    final u = Uri.tryParse(url);
    if (b == null || u == null || !b.hasAuthority || !u.hasAuthority) {
      return false;
    }
    if (u.userInfo.isNotEmpty) return false;
    if (u.scheme.toLowerCase() != b.scheme.toLowerCase()) return false;
    if (u.host.toLowerCase() != b.host.toLowerCase()) return false;
    if (u.port != b.port) return false;
    final bp = b.path.endsWith('/') ? b.path : '${b.path}/';
    final up = u.path.endsWith('/') ? u.path : '${u.path}/';
    return b.path.isEmpty || b.path == '/' || up.startsWith(bp);
  }

  /// Authorization header for [url] (empty map when not applicable).
  static Map<String, String> authHeadersFor(String url) {
    if (!hasToken || !_isOurServer(url)) return const {};
    return {'Authorization': 'Bearer $_token'};
  }

  static Map<String, String> _buildHeaders(
    String url,
    Map<String, String>? extra,
  ) {
    final h = <String, String>{..._headers};
    extra?.forEach((k, v) {
      // The shared admin secret was removed from the server. Ignore any
      // leftover usage: the real signed token is sent instead.
      if (k.toLowerCase() == 'authorization' &&
          v.contains('admin_secret_token')) {
        return;
      }
      h[k] = v;
    });
    final hasAuth = h.keys.any((k) => k.toLowerCase() == 'authorization');
    if (!hasAuth) h.addAll(authHeadersFor(url));
    return h;
  }

  static void _maybeExpireSession(int status, String url) {
    if (status != 401 || !_isOurServer(url)) return;
    if (url.contains(AppConstants.epLogin) ||
        url.contains(AppConstants.epRegister)) {
      return;
    }
    final cb = onUnauthorized;
    if (cb == null || _expiring) return;
    _expiring = true;
    Future(() async {
      try {
        await cb();
      } finally {
        Future.delayed(const Duration(seconds: 3), () => _expiring = false);
      }
    });
  }

  // ═══════════════════════════════════════════════════════════════
  // GET
  // ═══════════════════════════════════════════════════════════════
  static Future<Map<String, dynamic>> get(
    String url, {
    Map<String, String>? extraHeaders,
  }) async {
    try {
      final res = await http
          .get(Uri.parse(url), headers: _buildHeaders(url, extraHeaders))
          .timeout(_timeout);
      return _handle(res, url);
    } on SocketException {
      return _err(
        AppStrings.t(
          'لا يوجد اتصال بالإنترنت',
          'No internet connection',
          'Pas de connexion Internet',
        ),
      );
    } on HttpException {
      return _err(
        AppStrings.t(
          'تعذّر الاتصال بالخادم',
          'Could not reach the server',
          'Impossible de joindre le serveur',
        ),
      );
    } catch (e) {
      return _err(
        AppStrings.t(
          'تعذّر الاتصال: $e',
          'Connection failed: $e',
          'Échec de connexion : $e',
        ),
      );
    }
  }

  // ═══════════════════════════════════════════════════════════════
  // POST
  // ═══════════════════════════════════════════════════════════════
  static Future<Map<String, dynamic>> post(
    String url,
    Map<String, dynamic> body, {
    Map<String, String>? extraHeaders,
  }) async {
    try {
      final res = await http
          .post(
            Uri.parse(url),
            headers: _buildHeaders(url, extraHeaders),
            body: jsonEncode(body),
          )
          .timeout(_timeout);
      return _handle(res, url);
    } on SocketException {
      return _err(
        AppStrings.t(
          'لا يوجد اتصال بالإنترنت',
          'No internet connection',
          'Pas de connexion Internet',
        ),
      );
    } on HttpException {
      return _err(
        AppStrings.t(
          'تعذّر الاتصال بالخادم',
          'Could not reach the server',
          'Impossible de joindre le serveur',
        ),
      );
    } catch (e) {
      return _err(
        AppStrings.t(
          'تعذّر الاتصال: $e',
          'Connection failed: $e',
          'Échec de connexion : $e',
        ),
      );
    }
  }

  // ═══════════════════════════════════════════════════════════════
  // PUT (جديد)
  // ═══════════════════════════════════════════════════════════════
  static Future<Map<String, dynamic>> put(
    String url,
    Map<String, dynamic> body, {
    Map<String, String>? extraHeaders,
  }) async {
    try {
      final res = await http
          .put(
            Uri.parse(url),
            headers: _buildHeaders(url, extraHeaders),
            body: jsonEncode(body),
          )
          .timeout(_timeout);
      return _handle(res, url);
    } on SocketException {
      return _err(
        AppStrings.t(
          'لا يوجد اتصال بالإنترنت',
          'No internet connection',
          'Pas de connexion Internet',
        ),
      );
    } catch (e) {
      return _err('${e.toString()}');
    }
  }

  // ═══════════════════════════════════════════════════════════════
  // DELETE (جديد)
  // ═══════════════════════════════════════════════════════════════
  static Future<Map<String, dynamic>> delete(
    String url, {
    Map<String, String>? extraHeaders,
  }) async {
    try {
      final res = await http
          .delete(Uri.parse(url), headers: _buildHeaders(url, extraHeaders))
          .timeout(_timeout);
      return _handle(res, url);
    } on SocketException {
      return _err(
        AppStrings.t(
          'لا يوجد اتصال بالإنترنت',
          'No internet connection',
          'Pas de connexion Internet',
        ),
      );
    } catch (e) {
      return _err('${e.toString()}');
    }
  }

  // ═══════════════════════════════════════════════════════════════
  // Headers
  // ═══════════════════════════════════════════════════════════════
  static Map<String, String> get _headers => {
    'Content-Type': 'application/json; charset=utf-8',
    'Accept': 'application/json',
    'ngrok-skip-browser-warning': 'true',
  };

  // ═══════════════════════════════════════════════════════════════
  // Handle Response
  // ═══════════════════════════════════════════════════════════════
  static Map<String, dynamic> _handle(http.Response res, String url) {
    // ✅ log فقط في debug mode
    if (kDebugMode) {
      final short = url.length > 80 ? '${url.substring(0, 80)}...' : url;
      debugPrint('📡 [${res.statusCode}] $short');
    }

    // ✅ فحص الحالة HTTP
    _maybeExpireSession(res.statusCode, url);
    if (res.statusCode < 200 || res.statusCode >= 300) {
      // محاولة قراءة الرسالة من response
      try {
        final decoded = jsonDecode(utf8.decode(res.bodyBytes));
        if (decoded is Map<String, dynamic>) {
          decoded['success'] = false;
          decoded['status_code'] = res.statusCode;
          return decoded;
        }
      } catch (_) {}

      return {
        'success': false,
        'message': _statusMessage(res.statusCode),
        'status_code': res.statusCode,
      };
    }

    // ✅ فك JSON
    try {
      final decoded = jsonDecode(utf8.decode(res.bodyBytes));
      if (decoded is Map<String, dynamic>) return decoded;
      if (decoded is List) {
        return {'success': true, 'data': decoded};
      }
      return _err(
        AppStrings.t(
          'استجابة غير صالحة',
          'Invalid response',
          'Réponse invalide',
        ),
      );
    } catch (_) {
      return _err(
        AppStrings.t(
          'خطأ في قراءة البيانات (${res.statusCode})',
          'Failed to parse data (${res.statusCode})',
          'Échec de lecture (${res.statusCode})',
        ),
      );
    }
  }

  // ═══════════════════════════════════════════════════════════════
  // Status Message Helper
  // ═══════════════════════════════════════════════════════════════
  static String _statusMessage(int code) {
    switch (code) {
      case 400:
        return AppStrings.t('طلب غير صالح', 'Bad request', 'Requête invalide');
      case 401:
        return AppStrings.t(
          'يجب تسجيل الدخول',
          'Authentication required',
          'Authentification requise',
        );
      case 403:
        return AppStrings.t('لا تملك صلاحية', 'Access denied', 'Accès refusé');
      case 404:
        return AppStrings.t('العنصر غير موجود', 'Not found', 'Introuvable');
      case 429:
        return AppStrings.t(
          'محاولات كثيرة، حاول لاحقاً',
          'Too many requests, try later',
          'Trop de requêtes',
        );
      case 500:
      case 502:
      case 503:
        return AppStrings.t('خطأ في الخادم', 'Server error', 'Erreur serveur');
      default:
        return AppStrings.t('خطأ ($code)', 'Error ($code)', 'Erreur ($code)');
    }
  }

  // ═══════════════════════════════════════════════════════════════
  static Map<String, dynamic> _err(String msg) => {
    'success': false,
    'message': msg,
  };
}
