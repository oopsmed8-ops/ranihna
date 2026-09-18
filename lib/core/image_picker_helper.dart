import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:image_picker/image_picker.dart';

class ImagePickerHelper {
  // ✅ مخزّن مؤقت للصورة المسترجعة
  static File? _pendingLostFile;

  static File? get pendingLostFile => _pendingLostFile;
  static void clearPendingLostFile() => _pendingLostFile = null;

  // ============================================================
  // Pick Image — جودة منخفضة لتجنب قتل التطبيق
  // ============================================================
  static Future<File?> pickImage({
    ImageSource source = ImageSource.gallery,
    int imageQuality = 40,     // ✅ 40% فقط
    double maxWidth = 600,      // ✅ 600px
    double maxHeight = 600,
  }) async {
    try {
      final picker = ImagePicker();
      final picked = await picker.pickImage(
        source: source,
        imageQuality: imageQuality,
        maxWidth: maxWidth,
        maxHeight: maxHeight,
        preferredCameraDevice: CameraDevice.rear,
      );
      if (picked == null) return null;
      return File(picked.path);
    } catch (e) {
      if (kDebugMode) debugPrint('❌ ImagePicker error: $e');
      return null;
    }
  }

  // ============================================================
  // ✅ استرجاع الصورة بعد إعادة تشغيل التطبيق
  // ============================================================
  static Future<File?> retrieveLostImage() async {
    try {
      final picker = ImagePicker();
      final response = await picker.retrieveLostData();

      if (response.isEmpty) return null;

      if (response.file != null) {
        final file = File(response.file!.path);
        _pendingLostFile = file;
        if (kDebugMode) {
          debugPrint('✅ تم استرجاع الصورة: ${file.path}');
        }
        return file;
      }

      if (response.exception != null && kDebugMode) {
        debugPrint('❌ Lost data exception: ${response.exception}');
      }

      return null;
    } catch (e) {
      if (kDebugMode) debugPrint('❌ retrieveLostData error: $e');
      return null;
    }
  }
}