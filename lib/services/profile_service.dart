import 'dart:io';
import '../core/api_client.dart';
import '../core/constants.dart';
import '../core/image_picker_helper.dart';
import '../core/session_manager.dart';
import '../models/user_media_model.dart';
import 'upload_service.dart';
import 'package:image_picker/image_picker.dart';

class ProfileService {
  // ============================================================
  // Image URL Builder
  // ============================================================
  static String buildImageUrl(String url) {
    if (url.isEmpty) return '';
    if (url.startsWith('http://') || url.startsWith('https://')) return url;
    if (AppConstants.serverUrl.isEmpty) return url;
    final clean = url.startsWith('/') ? url : '/$url';
    return '${AppConstants.serverUrl}$clean';
  }

  // ============================================================
  // Fetch Profile
  // ============================================================
  static Future<Map<String, dynamic>?> fetchProfile() async {
    final u = await SessionManager.getUser();
    if (u == null) return null;

    final res = await ApiClient.get(
      AppConstants.full('/api/profile/${u['id']}'),
    );

    if (res['success'] != true) return null;

    final profile = Map<String, dynamic>.from(res['profile'] as Map);
    profile['avatar_url'] =
        buildImageUrl(profile['avatar_url']?.toString() ?? '');
    return profile;
  }

  // ============================================================
  // Update Profile
  // ============================================================
  static Future<Map<String, dynamic>> updateProfile({
    required int id,
    String? name,
    String? phone,
    String? password,
    String? companyCode,
    String? email,
    String? address,
    String? bio,
    String? profession,
    String? workplace,
    String? avatarUrl,
  }) async {
    final u = await SessionManager.getUser();
    final currentUserId = u?['id'];

    return ApiClient.post(
      AppConstants.full('/api/users/update/$id'),
      {
        'user_id': currentUserId,
        if (name != null && name.isNotEmpty) 'name': name,
        if (phone != null && phone.isNotEmpty) 'phone': phone,
        if (password != null && password.isNotEmpty) 'password': password,
        if (companyCode != null && companyCode.isNotEmpty)
          'company_code': companyCode,
        if (email != null) 'email': email,
        if (address != null) 'address': address,
        if (bio != null) 'bio': bio,
        if (profession != null) 'profession': profession,
        if (workplace != null) 'workplace': workplace,
        if (avatarUrl != null) 'avatar_url': avatarUrl,
      },
    );
  }

  // ============================================================
  // Refresh Local Session
  // ============================================================
  static Future<void> refreshSession() async {
    final u = await SessionManager.getUser();
    if (u == null) return;

    final profile = await fetchProfile();
    if (profile == null) return;

    await SessionManager.saveUser(
      id: profile['id'] ?? u['id'],
      name: profile['name'] ?? u['name'],
      phone: profile['phone'] ?? u['phone'],
      company: profile['company_name'] ?? u['company'],
      companyCode: profile['company_code'] ?? u['company_code'],
      role: profile['role'] ?? u['role'],
      deviceId: u['device_id'] ?? '',
      isVerified:
          profile['is_verified'] == true || profile['is_verified'] == 1,
    );
  }

  // ============================================================
  // Fetch User Media (Gallery)
  // ============================================================
  static Future<List<UserMediaModel>> fetchMyMedia({
    String? mediaType,
  }) async {
    final u = await SessionManager.getUser();
    if (u == null) return [];

    final typeQuery =
        (mediaType != null && mediaType.isNotEmpty) ? '?type=$mediaType' : '';

    final res = await ApiClient.get(
      AppConstants.full('/api/profile/${u['id']}/media$typeQuery'),
    );

    if (res['success'] != true) return [];

    final list = (res['media'] as List?) ?? [];
    return list.map((e) {
      final m = Map<String, dynamic>.from(e as Map);
      final model = UserMediaModel.fromJson(m);
      return model.copyWith(
        fileUrl: buildImageUrl(model.fileUrl),
        thumbnailUrl: model.thumbnailUrl != null
            ? buildImageUrl(model.thumbnailUrl!)
            : null,
      );
    }).toList();
  }

  // ============================================================
  // Upload Media
  // ============================================================
  static Future<Map<String, dynamic>> uploadMedia({
    required File file,
    required String mediaType,
    void Function(int sent, int total)? onProgress,
  }) async {
    final u = await SessionManager.getUser();
    if (u == null) {
      return {'success': false, 'message': 'يجب تسجيل الدخول'};
    }

    // ✅ 1. رفع الملف إلى السيرفر
    final fileUrl = await UploadService.uploadImage(
      file: file,
      type: 'profile',
    );

    if (fileUrl == null || fileUrl.isEmpty) {
      return {'success': false, 'message': 'فشل رفع الملف'};
    }

    // ✅ 2. تسجيل في قاعدة البيانات
    final res = await ApiClient.post(
      AppConstants.full('/api/profile/${u['id']}/media'),
      {
        'user_id': u['id'],
        'media_type': mediaType,
        'file_url': fileUrl,
        'thumbnail_url': null,
        'file_size': file.lengthSync(),
        'duration_seconds': 0,
        'is_avatar': false,
      },
    );

    if (res['success'] == true) {
      return {
        'success': true,
        'message': '✅ تم رفع الوسيط',
        'media_id': res['media_id'],
      };
    }

    return {
      'success': false,
      'message': res['message'] ?? 'فشل حفظ الوسيط',
    };
  }

  // ============================================================
  // Delete Media
  // ============================================================
  static Future<Map<String, dynamic>> deleteMedia(int mediaId) async {
    final u = await SessionManager.getUser();
    if (u == null) {
      return {'success': false, 'message': 'يجب تسجيل الدخول'};
    }

    return ApiClient.post(
      AppConstants.full('/api/profile/media/$mediaId/delete'),
      {'user_id': u['id']},
    );
  }

  // ============================================================
  // Set as Avatar
  // ============================================================
  static Future<Map<String, dynamic>> setAsAvatar(int mediaId) async {
    final u = await SessionManager.getUser();
    if (u == null) {
      return {'success': false, 'message': 'يجب تسجيل الدخول'};
    }

    return ApiClient.post(
      AppConstants.full('/api/profile/media/$mediaId/set-avatar'),
      {'user_id': u['id']},
    );
  }

  // ============================================================
  // Pick Image (using ImagePickerHelper)
  // ============================================================
  static Future<File?> pickImage({
    ImageSource source = ImageSource.gallery,
    int imageQuality = 40,
    double maxWidth = 600,
  }) async {
    return ImagePickerHelper.pickImage(
      source: source,
      imageQuality: imageQuality,
      maxWidth: maxWidth,
    );
  }
}