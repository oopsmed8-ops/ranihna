// lib/core/attachment_downloader.dart

import 'dart:io';

import 'package:dio/dio.dart';
import 'api_client.dart';
import 'package:flutter/foundation.dart';
import 'package:gal/gal.dart';
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';

/// ============================================================
/// AttachmentDownloader — تنزيل المرفقات وحفظها
/// ============================================================
///
/// ✅ v1.0 — يدعم:
///   • الصور → الحفظ في معرض الصور (Gallery)
///   • الفيديو → الحفظ في معرض الصور (Gallery)
///   • PDF والمستندات → الحفظ في مجلد التنزيلات (Downloads)
///   • فتح الملف بعد التنزيل (اختياري)
///
/// ملاحظة: يستخدم `gal` لحفظ الصور/الفيديو في المعرض،
/// و `path_provider` + `permission_handler` للمستندات.
class AttachmentDownloader {
  AttachmentDownloader._();

  static final Dio _dio = Dio(
    BaseOptions(
      connectTimeout: const Duration(seconds: 30),
      receiveTimeout: const Duration(seconds: 60),
    ),
  )..interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) {
          options.headers
              .addAll(ApiClient.authHeadersFor(options.uri.toString()));
          handler.next(options);
        },
      ),
    );

  /// تنزيل مرفق وحفظه حسب نوعه.
  ///
  /// يُعيد:
  ///   {
  ///     'success': bool,
  ///     'message': str,
  ///     'path': str?,  // مسار الملف المحفوظ (للمستندات فقط)
  ///   }
  static Future<Map<String, dynamic>> save({
    required String url,
    required String type, // 'image' | 'video' | 'file'
    String? filename,
  }) async {
    if (url.isEmpty) {
      return {'success': false, 'message': '❌ الملف غير متوفر'};
    }

    try {
      // ─── 1. تنزيل الملف في temp ───
      final tmpDir = await getTemporaryDirectory();
      final safeName = _buildFilename(url: url, filename: filename, type: type);
      final tmpPath = '${tmpDir.path}/$safeName';

      final res = await _dio.download(url, tmpPath);

      if (res.statusCode != 200) {
        return {
          'success': false,
          'message': '❌ فشل التنزيل (${res.statusCode})',
        };
      }

      final file = File(tmpPath);
      if (!await file.exists()) {
        return {'success': false, 'message': '❌ الملف لم يُحفظ'};
      }

      // ─── 2. الحفظ حسب النوع ───
      if (type == 'image' || type == 'video') {
        return await _saveToGallery(file, isVideo: type == 'video');
      }

      // ملف / PDF
      return await _saveToDownloads(file, safeName);
    } catch (e) {
      debugPrint('❌ AttachmentDownloader error: $e');
      return {'success': false, 'message': '❌ خطأ: ${e.toString()}'};
    }
  }

  // ============================================================
  // حفظ الصور/الفيديو في المعرض
  // ============================================================
  static Future<Map<String, dynamic>> _saveToGallery(
    File file, {
    required bool isVideo,
  }) async {
    try {
      // فحص/طلب الإذن
      final allowed = await _ensureGalleryPermission();
      if (!allowed) {
        return {'success': false, 'message': '❌ يلزم منح إذن المعرض للحفظ'};
      }

      // حفظ في المعرض عبر gal
      await Gal.putImage(file.path, album: 'Rani Hna');

      return {
        'success': true,
        'message': isVideo
            ? '✅ تم حفظ الفيديو في معرض الصور'
            : '✅ تم حفظ الصورة في معرض الصور',
      };
    } catch (e) {
      debugPrint('❌ Gallery save error: $e');
      return {'success': false, 'message': '❌ فشل الحفظ في المعرض'};
    }
  }

  // ============================================================
  // حفظ المستندات في مجلد التنزيلات
  // ============================================================
  static Future<Map<String, dynamic>> _saveToDownloads(
    File file,
    String filename,
  ) async {
    try {
      String targetPath;

      if (Platform.isAndroid) {
        // على Android: استخدم مجلد التنزيلات العام
        // نجرّب المسار المعتاد أولاً
        final downloadsDir = Directory('/storage/emulated/0/Download');
        if (await downloadsDir.exists()) {
          targetPath = '${downloadsDir.path}/$filename';
        } else {
          // fallback إلى مجلد التطبيق الخارجي
          final ext = await getExternalStorageDirectory();
          if (ext != null) {
            final folder = Directory('${ext.path}/downloads');
            if (!await folder.exists()) {
              await folder.create(recursive: true);
            }
            targetPath = '${folder.path}/$filename';
          } else {
            final docs = await getApplicationDocumentsDirectory();
            targetPath = '${docs.path}/$filename';
          }
        }
      } else {
        // iOS/Desktop: مجلد المستندات
        final docs = await getApplicationDocumentsDirectory();
        targetPath = '${docs.path}/$filename';
      }

      final targetFile = File(targetPath);
      await file.copy(targetFile.path);

      return {
        'success': true,
        'message': '✅ تم حفظ الملف في: $targetPath',
        'path': targetPath,
      };
    } catch (e) {
      debugPrint('❌ Downloads save error: $e');
      return {'success': false, 'message': '❌ فشل حفظ الملف'};
    }
  }

  // ============================================================
  // Permissions
  // ============================================================
  static Future<bool> _ensureGalleryPermission() async {
    if (!Platform.isAndroid && !Platform.isIOS) return true;

    try {
      // على Android 13+ لا حاجة لإذن صريح مع gal
      final status = await Permission.photos.status;
      if (status.isGranted) return true;

      final result = await Permission.photos.request();
      return result.isGranted || result.isLimited;
    } catch (_) {
      // gal يتولى الإذن تلقائياً في بعض الحالات
      return true;
    }
  }

  // ============================================================
  // Helpers
  // ============================================================
  static String _buildFilename({
    required String url,
    String? filename,
    required String type,
  }) {
    // إذا مُرِّر اسم، نظّفه
    if (filename != null && filename.trim().isNotEmpty) {
      return _sanitize(filename);
    }

    // وإلا، استخرجه من URL
    try {
      final uri = Uri.parse(url);
      final last = uri.pathSegments.isNotEmpty ? uri.pathSegments.last : '';
      if (last.isNotEmpty) {
        return _sanitize(last);
      }
    } catch (_) {}

    // fallback
    final timestamp = DateTime.now().millisecondsSinceEpoch;
    final ext = _defaultExtFor(type);
    return 'attachment_$timestamp$ext';
  }

  static String _sanitize(String name) {
    return name.replaceAll(RegExp(r'[^\w\-\.]'), '_');
  }

  static String _defaultExtFor(String type) {
    switch (type) {
      case 'image':
        return '.jpg';
      case 'video':
        return '.mp4';
      case 'file':
      default:
        return '.pdf';
    }
  }
}
