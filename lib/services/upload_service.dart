import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import '../core/api_client.dart';
import '../core/constants.dart';

class UploadService {
  /// يرفع صورة إلى /api/upload ويعيد الرابط الكامل
  static Future<String?> uploadImage({
    required File file,
    required String type, // 'product' | 'ad' | 'profile'
  }) async {
    try {
      if (AppConstants.serverUrl.isEmpty) return null;

      final uri = Uri.parse(AppConstants.full('/api/upload'));
      final req = http.MultipartRequest('POST', uri);

      // ✅ رأس ngrok لتجاوز التحذير
      req.headers['ngrok-skip-browser-warning'] = 'true';
      req.headers['Accept'] = 'application/json';
      req.headers.addAll(ApiClient.authHeadersFor(uri.toString()));

      // ✅ الملف
      req.files.add(await http.MultipartFile.fromPath(
        'image',
        file.path,
        filename: file.path.split(Platform.pathSeparator).last,
      ));

      // ✅ النوع
      req.fields['type'] = type;

      final streamed = await req.send().timeout(const Duration(seconds: 30));
      final res = await http.Response.fromStream(streamed);

      if (res.statusCode < 200 || res.statusCode >= 300) return null;

      final data = jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>;
      if (data['success'] != true) return null;

      final files = data['files'] as List?;
      if (files == null || files.isEmpty) return null;

      final first = files.first as Map;
      var path = first['path']?.toString() ?? '';
      if (path.isEmpty) return null;

      // ✅ إن كان الرابط نسبياً، نبنيه
      if (!path.startsWith('http')) {
        if (!path.startsWith('/')) path = '/$path';
        path = '${AppConstants.serverUrl}$path';
      }
      return path;
    } catch (_) {
      return null;
    }
  }
}