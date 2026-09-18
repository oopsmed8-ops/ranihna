import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;

class ApiClient {
  static const Duration _timeout = Duration(seconds: 30);

  static Future<Map<String, dynamic>> get(
    String url, {
    Map<String, String>? extraHeaders,
  }) async {
    try {
      final res = await http
          .get(
            Uri.parse(url),
            headers: {..._headers, ...?extraHeaders},
          )
          .timeout(_timeout);
      return _handle(res);
    } on SocketException {
      return _err('لا يوجد اتصال بالإنترنت');
    } catch (e) {
      return _err('تعذّر الاتصال: $e');
    }
  }

  static Future<Map<String, dynamic>> post(
    String url,
    Map<String, dynamic> body, {
    Map<String, String>? extraHeaders,
  }) async {
    try {
      final res = await http
          .post(
            Uri.parse(url),
            headers: {..._headers, ...?extraHeaders},
            body: jsonEncode(body),
          )
          .timeout(_timeout);
      return _handle(res);
    } on SocketException {
      return _err('لا يوجد اتصال بالإنترنت');
    } catch (e) {
      return _err('تعذّر الاتصال: $e');
    }
  }

  static Map<String, String> get _headers => {
        'Content-Type': 'application/json; charset=utf-8',
        'Accept': 'application/json',
        'ngrok-skip-browser-warning': 'true',
      };

  static Map<String, dynamic> _handle(http.Response res) {
    try {
      final decoded = jsonDecode(utf8.decode(res.bodyBytes));
      if (decoded is Map<String, dynamic>) return decoded;
      return _err('استجابة غير صالحة');
    } catch (_) {
      return _err('خطأ في قراءة البيانات (${res.statusCode})');
    }
  }

  static Map<String, dynamic> _err(String msg) =>
      {'success': false, 'message': msg};
}