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
  });

  factory AppLimits.fromJson(Map<String, dynamic> j) {
    final limits = (j['limits'] as Map?)?.cast<String, dynamic>() ?? {};
    return AppLimits(
      videoMb: limits['video_mb'] ?? 50,
      imageMb: limits['image_mb'] ?? 10,
      audioMb: limits['audio_mb'] ?? 20,
      fileMb: limits['file_mb'] ?? 100,
      videoUploadAllowed: j['video_upload_allowed'] == true,
      cameraVideoAllowed: j['camera_video_allowed'] == true,
      videoThumbnailSeconds: j['video_thumbnail_seconds'] ?? 1,
      postsPerPage: j['posts_per_page'] ?? 10,
      postMaxChars: j['post_max_chars'] ?? 5000,
      postMaxMedia: j['post_max_media'] ?? 10,
      maintenance: j['maintenance'] == true,
      registrationAllowed: j['registration_allowed'] == true,
      minPasswordLength: j['min_password_length'] ?? 6,
    );
  }

  int get videoMaxBytes => videoMb * 1024 * 1024;
  int get imageMaxBytes => imageMb * 1024 * 1024;
  int get audioMaxBytes => audioMb * 1024 * 1024;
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

  // ============ Admin: Update ============
  static Future<Map<String, dynamic>> updateSetting({
    required String key,
    required String value,
    required int userId,
  }) {
    return ApiClient.post(
      AppConstants.full('/api/settings/update'),
      {'key': key, 'value': value, 'user_id': userId},
      extraHeaders: {'Authorization': 'Bearer admin_secret_token'},
    );
  }

  static Future<Map<String, dynamic>> updateBulk({
    required Map<String, dynamic> settings,
    required int userId,
  }) {
    return ApiClient.post(
      AppConstants.full('/api/settings/update-bulk'),
      {'settings': settings, 'user_id': userId},
      extraHeaders: {'Authorization': 'Bearer admin_secret_token'},
    );
  }

  static Future<Map<String, dynamic>> fetchAllSettings() {
    return ApiClient.get(
      AppConstants.full('/api/settings/all'),
      extraHeaders: {'Authorization': 'Bearer admin_secret_token'},
    );
  }

  static Future<Map<String, dynamic>> resetAll({required int userId}) {
    return ApiClient.post(
      AppConstants.full('/api/settings/reset'),
      {'user_id': userId},
      extraHeaders: {'Authorization': 'Bearer admin_secret_token'},
    );
  }
}