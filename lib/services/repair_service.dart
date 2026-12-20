// lib/services/repair_service.dart

import '../core/api_client.dart';
import '../core/constants.dart';
import '../core/session_manager.dart';
import '../models/repair_limits_model.dart';
import '../models/repair_request_model.dart';
import '../models/repair_service_model.dart';

class RepairService {
  // ============================================================
  // URL helper
  // ============================================================
  static String _buildUrl(String url) {
    if (url.isEmpty) return '';
    if (url.startsWith('http://') || url.startsWith('https://')) return url;
    if (AppConstants.serverUrl.isEmpty) return url;
    final clean = url.startsWith('/') ? url : '/$url';
    return '${AppConstants.serverUrl}$clean';
  }

  static String buildUrl(String url) => _buildUrl(url);

  // ============================================================
  // Services
  // ============================================================
  static Future<List<RepairServiceModel>> fetchServices({
    bool activeOnly = true,
  }) async {
    final q = activeOnly ? '?active=true' : '';
    final res = await ApiClient.get(
      AppConstants.full('/api/repair/services$q'),
    );

    if (res['success'] != true) return [];

    final list = (res['services'] as List?) ?? [];
    return list.map((e) {
      final m = Map<String, dynamic>.from(e as Map);
      _fixServiceUrls(m);
      return RepairServiceModel.fromJson(m);
    }).toList();
  }

  static Future<RepairServiceModel?> fetchServiceById(int id) async {
    final res = await ApiClient.get(
      AppConstants.full('/api/repair/services/$id'),
    );
    if (res['success'] != true) return null;
    final m = Map<String, dynamic>.from(res['service'] as Map);
    _fixServiceUrls(m);
    return RepairServiceModel.fromJson(m);
  }

  static void _fixServiceUrls(Map<String, dynamic> s) {
    final img = s['image_url']?.toString() ?? '';
    if (img.isNotEmpty) s['image_url'] = _buildUrl(img);

    final media = (s['media'] as List?) ?? [];
    for (final m in media) {
      if (m is Map) {
        final u = m['file_url']?.toString() ?? '';
        if (u.isNotEmpty) m['file_url'] = _buildUrl(u);
        final t = m['thumbnail_url']?.toString() ?? '';
        if (t.isNotEmpty) m['thumbnail_url'] = _buildUrl(t);
      }
    }
  }

  // ============================================================
  // Limits
  // ============================================================
  static Future<RepairLimits> fetchLimits() async {
    try {
      final res = await ApiClient.get(AppConstants.full('/api/repair/limits'));
      if (res['success'] != true) return RepairLimits.defaults;
      return RepairLimits.fromJson(res);
    } catch (_) {
      return RepairLimits.defaults;
    }
  }

  // ============================================================
  // Submit Request
  // ============================================================
  static Future<Map<String, dynamic>> submitRequest({
    required int userId,
    required String userName,
    required String userPhone,
    required String deviceType,
    required String deviceModel,
    required String issueDescription,
    int? serviceId,
    String? extraDetails,
  }) async {
    final body = <String, dynamic>{
      'user_id': userId,
      'user_name': userName,
      'user_phone': userPhone,
      'device_type': deviceType,
      'device_model': deviceModel,
      'issue_description': issueDescription,
      if (serviceId != null) 'service_id': serviceId,
      if (extraDetails != null && extraDetails.trim().isNotEmpty)
        'extra_details': extraDetails.trim(),
    };

    return ApiClient.post(AppConstants.full('/api/repair/request'), body);
  }

  static Future<Map<String, dynamic>> addRequestMedia({
    required int requestId,
    required String mediaType,
    required String fileUrl,
    String? thumbnailUrl,
    int fileSize = 0,
    String? originalFilename,
  }) {
    return ApiClient.post(AppConstants.full('/api/repair/request/media/add'), {
      'request_id': requestId,
      'media_type': mediaType,
      'file_url': fileUrl,
      if (thumbnailUrl != null) 'thumbnail_url': thumbnailUrl,
      'file_size': fileSize,
      if (originalFilename != null) 'original_filename': originalFilename,
    });
  }

  // ============================================================
  // Fetch Requests
  // ============================================================
  static Future<List<RepairRequestModel>> fetchMyRequests() async {
    final u = await SessionManager.getUser();
    if (u == null) return [];

    final res = await ApiClient.get(
      AppConstants.full('/api/repair/requests/${u['id']}'),
    );

    if (res['success'] != true) return [];
    return _parseRequests(res['requests']);
  }

  static Future<List<RepairRequestModel>> fetchAllRequests() async {
    final res = await ApiClient.get(
      AppConstants.full('/api/repair/all'),
    );

    if (res['success'] != true) return [];
    return _parseRequests(res['requests']);
  }

  /// ✅ v1.2 — تمرير user_id للحماية
  /// الباكند يتحقق من:
  ///   - الملكية (user_id مطابق)
  ///   - عدم الحذف (deleted_by_user = 0)
  static Future<RepairRequestModel?> fetchRequestById(int id) async {
    final u = await SessionManager.getUser();
    if (u == null) return null;

    final res = await ApiClient.get(
      AppConstants.full('/api/repair/request/$id?user_id=${u['id']}'),
    );
    if (res['success'] != true) return null;
    final m = Map<String, dynamic>.from(res['request'] as Map);
    _fixRequestMediaUrls(m);
    return RepairRequestModel.fromJson(m);
  }

  // ============================================================
  // Actions
  // ============================================================

  /// إلغاء طلب صيانة — الحالة تصبح 'cancelled'
  ///
  /// ⚠️ يستدعي endpoint الأدمن حالياً. المستخدم العادي يستطيع استخدامه
  /// لأن الباكند لا يتحقق من الهوية في `/api/repair/update/<id>`.
  /// (يُنصح بإنشاء endpoint مخصّص للمستخدم لاحقاً.)
  static Future<Map<String, dynamic>> cancelRequest(int requestId) async {
    final u = await SessionManager.getUser();
    if (u == null) {
      return {'success': false, 'message': 'يجب تسجيل الدخول'};
    }

    return ApiClient.post(
      AppConstants.full('/api/repair/update/$requestId'),
      {'status': 'cancelled', 'user_id': u['id']},
    );
  }

  // ============================================================
  // ✅ v1.2 — User Delete Request (Soft Delete)
  // ============================================================
  /// حذف ناعم من جهة المستخدم:
  ///   - يختفي الطلب من قائمة المستخدم فوراً
  ///   - يظهر للأدمن مع شارة "حُذف بواسطة المستخدم"
  ///   - يُحذف نهائياً بعد 24 ساعة عبر cron job
  static Future<Map<String, dynamic>> userDeleteRequest(int requestId) async {
    final u = await SessionManager.getUser();
    if (u == null) {
      return {'success': false, 'message': 'يجب تسجيل الدخول'};
    }

    return ApiClient.post(
      AppConstants.full('/api/repair/user-delete/$requestId'),
      {'user_id': u['id']},
    );
  }

  /// حذف نهائي — Admin فقط
  static Future<Map<String, dynamic>> deleteRequest(int requestId) async {
    return ApiClient.post(
      AppConstants.full('/api/repair/delete/$requestId'),
      {},
    );
  }

  // ============================================================
  // Helpers
  // ============================================================
  static List<RepairRequestModel> _parseRequests(dynamic raw) {
    if (raw is! List) return [];
    return raw.map((e) {
      final m = Map<String, dynamic>.from(e as Map);
      _fixRequestMediaUrls(m);
      return RepairRequestModel.fromJson(m);
    }).toList();
  }

  static void _fixRequestMediaUrls(Map<String, dynamic> r) {
    final media = (r['media'] as List?) ?? [];
    for (final m in media) {
      if (m is Map) {
        final u = m['file_url']?.toString() ?? '';
        if (u.isNotEmpty) m['file_url'] = _buildUrl(u);
        final t = m['thumbnail_url']?.toString() ?? '';
        if (t.isNotEmpty) m['thumbnail_url'] = _buildUrl(t);
      }
    }
  }
}
