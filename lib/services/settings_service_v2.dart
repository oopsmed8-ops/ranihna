// lib/services/settings_service_v2.dart

import '../core/api_client.dart';
import '../core/constants.dart';

class AppLimits {
  final int videoMb;
  final int imageMb;
  final int audioMb;
  final int fileMb;
  final bool videoUploadAllowed;
  final bool cameraVideoAllowed;
  final int videoThumbnailSeconds;
  final int postsPerPage;
  final int postMaxChars;
  final int postMaxMedia;
  final bool maintenance;
  final bool registrationAllowed;
  final int minPasswordLength;

  // ✅ جديد — حدود صور المنتجات
  final int productMaxSecondaryImages;

  AppLimits({
    required this.videoMb,
    required this.imageMb,
    required this.audioMb,
    required this.fileMb,
    required this.videoUploadAllowed,
    required this.cameraVideoAllowed,
    required this.videoThumbnailSeconds,
    required this.postsPerPage,
    required this.postMaxChars,
    required this.postMaxMedia,
    required this.maintenance,
    required this.registrationAllowed,
    required this.minPasswordLength,
    this.productMaxSecondaryImages = 10,
  });

  factory AppLimits.fromJson(Map<String, dynamic> j) {
    final limits = (j['limits'] as Map?)?.cast<String, dynamic>() ?? {};

    // ✅ نتحقق من عدة مواقع محتملة للحقل
    final rawSecondary = j['product_max_secondary_images'] ??
        limits['product_max_secondary_images'];

    return AppLimits(
      videoMb: _toInt(limits['video_mb'], 50),
      imageMb: _toInt(limits['image_mb'], 10),
      audioMb: _toInt(limits['audio_mb'], 20),
      fileMb: _toInt(limits['file_mb'], 100),
      videoUploadAllowed: j['video_upload_allowed'] == true,
      cameraVideoAllowed: j['camera_video_allowed'] == true,
      videoThumbnailSeconds: _toInt(j['video_thumbnail_seconds'], 1),
      postsPerPage: _toInt(j['posts_per_page'], 10),
      postMaxChars: _toInt(j['post_max_chars'], 5000),
      postMaxMedia: _toInt(j['post_max_media'], 10),
      maintenance: j['maintenance'] == true,
      registrationAllowed: j['registration_allowed'] == true,
      minPasswordLength: _toInt(j['min_password_length'], 6),
      productMaxSecondaryImages: _toInt(rawSecondary, 10),
    );
  }

  int get videoMaxBytes => videoMb * 1024 * 1024;
  int get imageMaxBytes => imageMb * 1024 * 1024;
  int get audioMaxBytes => audioMb * 1024 * 1024;

  static int _toInt(dynamic v, int fallback) {
    if (v == null) return fallback;
    if (v is int) return v;
    if (v is num) return v.toInt();
    return int.tryParse(v.toString()) ?? fallback;
  }
}

class SettingsServiceV2 {
  static AppLimits? _cache;

  static Future<AppLimits?> fetchLimits({bool refresh = false}) async {
    if (!refresh && _cache != null) return _cache;

    final res = await ApiClient.get(
      AppConstants.full('/api/settings/limits'),
    );

    if (res['success'] != true) return _cache;

    _cache = AppLimits.fromJson(res);
    return _cache;
  }

  static void clearCache() => _cache = null;

  // ✅ للوصول السريع لعدد الصور الثانوية
  static Future<int> fetchMaxSecondaryImages() async {
    final limits = await fetchLimits();
    return limits?.productMaxSecondaryImages ?? 10;
  }

  // ============ Admin: Update ============
  static Future<Map<String, dynamic>> updateSetting({
    required String key,
    required String value,
    required int userId,
  }) {
    return ApiClient.post(
      AppConstants.full('/api/settings/update'),
      {'key': key, 'value': value, 'user_id': userId},
    );
  }

  static Future<Map<String, dynamic>> updateBulk({
    required Map<String, dynamic> settings,
    required int userId,
  }) {
    return ApiClient.post(
      AppConstants.full('/api/settings/update-bulk'),
      {'settings': settings, 'user_id': userId},
    );
  }

  static Future<Map<String, dynamic>> fetchAllSettings() {
    return ApiClient.get(
      AppConstants.full('/api/settings/all'),
    );
  }

  static Future<Map<String, dynamic>> resetAll({required int userId}) {
    return ApiClient.post(
      AppConstants.full('/api/settings/reset'),
      {'user_id': userId},
    );
  }
}