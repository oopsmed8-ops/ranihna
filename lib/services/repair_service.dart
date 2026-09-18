import '../core/api_client.dart';
import '../core/constants.dart';
import '../core/session_manager.dart';
import '../models/repair_service_model.dart';
import '../models/repair_request_model.dart';

class RepairService {
  // ============================================================
  // Services (خدمات التصليح)
  // ============================================================
  static Future<List<RepairServiceModel>> fetchServices() async {
    final res = await ApiClient.get(
      AppConstants.full('/api/repair/services?active=true'),
    );
    if (res['success'] != true) return [];
    final list = (res['services'] as List?) ?? [];
    return list
        .map((e) => RepairServiceModel.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  // ============================================================
  // Submit Request (إنشاء طلب تصليح)
  // ============================================================
  static Future<Map<String, dynamic>> submitRequest({
    required int userId,
    required String userName,
    required String userPhone,
    required String deviceType,
    required String deviceModel,
    required String issueDescription,
  }) {
    return ApiClient.post(
      AppConstants.full('/api/repair/request'),
      {
        'user_id': userId,
        'user_name': userName,
        'user_phone': userPhone,
        'device_type': deviceType,
        'device_model': deviceModel,
        'issue_description': issueDescription,
      },
    );
  }

  // ============================================================
  // ✅ Fetch My Repair Requests (للمستخدم الحالي)
  // ============================================================
  static Future<List<RepairRequestModel>> fetchMyRequests() async {
    final u = await SessionManager.getUser();
    if (u == null) return [];

    final res = await ApiClient.get(
      AppConstants.full('/api/repair/requests/${u['id']}'),
    );

    if (res['success'] != true) return [];

    final list = (res['requests'] as List?) ?? [];
    return list
        .map((e) =>
            RepairRequestModel.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();
  }

  // ============================================================
  // ✅ Fetch All Repair Requests (للأدمن)
  // ============================================================
  static Future<List<RepairRequestModel>> fetchAllRequests() async {
    final res = await ApiClient.get(
      AppConstants.full('/api/repair/all'),
      extraHeaders: {
        'Authorization': 'Bearer admin_secret_token',
      },
    );

    if (res['success'] != true) return [];

    final list = (res['requests'] as List?) ?? [];
    return list
        .map((e) =>
            RepairRequestModel.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();
  }

  // ============================================================
  // ✅ Cancel My Repair Request
  // ============================================================
  static Future<Map<String, dynamic>> cancelRequest(int requestId) async {
    final u = await SessionManager.getUser();
    if (u == null) {
      return {'success': false, 'message': 'يجب تسجيل الدخول'};
    }

    // ملاحظة: إذا لم يكن هناك endpoint للإلغاء من المستخدم،
    // يمكن استخدام endpoint الأدمن مع تمرير الحالة
    return ApiClient.post(
      AppConstants.full('/api/repair/update/$requestId'),
      {
        'status': 'cancelled',
        'user_id': u['id'],
      },
      extraHeaders: {
        'Authorization': 'Bearer admin_secret_token',
      },
    );
  }

  // ============================================================
  // ✅ Delete My Repair Request
  // ============================================================
  static Future<Map<String, dynamic>> deleteRequest(int requestId) async {
    return ApiClient.post(
      AppConstants.full('/api/repair/delete/$requestId'),
      {},
      extraHeaders: {
        'Authorization': 'Bearer admin_secret_token',
      },
    );
  }
}