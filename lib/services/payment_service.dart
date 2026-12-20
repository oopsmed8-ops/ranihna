// lib/services/payment_service.dart

import 'dart:convert';
import '../core/api_client.dart';
import '../core/constants.dart';
import '../core/session_manager.dart';
import '../models/payment_account_model.dart';
import '../models/payment_request_model.dart';

class PaymentService {
  // ============================================================
  // Helpers
  // ============================================================
  static Map<String, String> get _adminHeaders => <String, String>{};

  static String buildUrl(String url) {
    if (url.isEmpty) return '';
    if (url.startsWith('http://') || url.startsWith('https://')) return url;
    if (AppConstants.serverUrl.isEmpty) return url;
    final clean = url.startsWith('/') ? url : '/$url';
    return '${AppConstants.serverUrl}$clean';
  }

  // ============================================================
  // الحدود + Labels (public)
  // ============================================================
  static Future<Map<String, dynamic>> fetchLimits() async {
    final res = await ApiClient.get(AppConstants.full('/api/payment/limits'));
    if (res['success'] != true) {
      return {
        'min_amount': 100,
        'max_amount': 100000,
        'require_receipt': true,
        'max_receipt_bytes': 10 * 1024 * 1024,
        'allowed_receipt_types': ['image', 'pdf'],
        'rate_limit_minutes': 5,
      };
    }
    return {
      'limits': res['limits'] ?? {},
      'purpose_labels': res['purpose_labels'] ?? {},
      'account_type_labels': res['account_type_labels'] ?? {},
    };
  }

  // ============================================================
  // حسابات الاستقبال — Read (public)
  // ============================================================
  static Future<List<PaymentAccountModel>> fetchActiveAccounts() async {
    final res = await ApiClient.get(AppConstants.full('/api/payment/accounts'));
    if (res['success'] != true) return [];
    final list = (res['accounts'] as List?) ?? [];
    return list.map((e) {
      final m = Map<String, dynamic>.from(e as Map);
      if (m['qr_image_url'] != null) {
        m['qr_image_url'] = buildUrl(m['qr_image_url'].toString());
      }
      return PaymentAccountModel.fromJson(m);
    }).toList();
  }

  // ============================================================
  // حسابات الاستقبال — Read (admin)
  // ============================================================
  static Future<List<PaymentAccountModel>> fetchAllAccounts() async {
    final res = await ApiClient.get(
      AppConstants.full('/api/payment/accounts/all'),
      extraHeaders: _adminHeaders,
    );
    if (res['success'] != true) return [];
    final list = (res['accounts'] as List?) ?? [];
    return list.map((e) {
      final m = Map<String, dynamic>.from(e as Map);
      if (m['qr_image_url'] != null) {
        m['qr_image_url'] = buildUrl(m['qr_image_url'].toString());
      }
      return PaymentAccountModel.fromJson(m);
    }).toList();
  }

  // ============================================================
  // حسابات الاستقبال — Write (admin)
  // ============================================================
  static Future<Map<String, dynamic>> addAccount({
    required String type,
    required String holderName,
    required String accountNumber,
    String? qrImageUrl,
    String? notes,
    int displayOrder = 0,
  }) {
    return ApiClient.post(AppConstants.full('/api/payment/accounts/add'), {
      'type': type,
      'holder_name': holderName,
      'account_number': accountNumber,
      if (qrImageUrl != null) 'qr_image_url': qrImageUrl,
      if (notes != null) 'notes': notes,
      'display_order': displayOrder,
    }, extraHeaders: _adminHeaders);
  }

  static Future<Map<String, dynamic>> updateAccount({
    required int id,
    String? type,
    String? holderName,
    String? accountNumber,
    String? qrImageUrl,
    String? notes,
    bool? isActive,
    int? displayOrder,
  }) {
    return ApiClient.post(
      AppConstants.full('/api/payment/accounts/update/$id'),
      {
        if (type != null) 'type': type,
        if (holderName != null) 'holder_name': holderName,
        if (accountNumber != null) 'account_number': accountNumber,
        if (qrImageUrl != null) 'qr_image_url': qrImageUrl,
        if (notes != null) 'notes': notes,
        if (isActive != null) 'is_active': isActive ? 1 : 0,
        if (displayOrder != null) 'display_order': displayOrder,
      },
      extraHeaders: _adminHeaders,
    );
  }

  static Future<Map<String, dynamic>> deleteAccount(int id) {
    return ApiClient.post(
      AppConstants.full('/api/payment/accounts/delete/$id'),
      {},
      extraHeaders: _adminHeaders,
    );
  }

  static Future<Map<String, dynamic>> reorderAccounts(List<int> ids) {
    return ApiClient.post(
      AppConstants.full('/api/payment/accounts/reorder'),
      {'account_ids': ids},
      extraHeaders: _adminHeaders,
    );
  }

  // ============================================================
  // طلبات الدفع — Submit (user)
  // ============================================================
  static Future<Map<String, dynamic>> submitRequest({
    required String purpose,
    required double amount,
    required int paymentAccountId,
    required String paymentMethod,
    Map<String, dynamic>? reference,
    String? receiptUrl,
    String? receiptType,
    String? notes,
  }) async {
    final u = await SessionManager.getUser();
    if (u == null) {
      return {'success': false, 'message': 'يجب تسجيل الدخول'};
    }

    return ApiClient.post(AppConstants.full('/api/payment/submit'), {
      'user_id': u['id'],
      'user_name': u['name'],
      'purpose': purpose,
      'amount': amount,
      'payment_account_id': paymentAccountId,
      'payment_method': paymentMethod,
      if (reference != null) 'reference_data': reference,
      if (receiptUrl != null) 'receipt_url': receiptUrl,
      if (receiptType != null) 'receipt_type': receiptType,
      if (notes != null) 'notes': notes,
    });
  }

  // ============================================================
  // طلبات الدفع — Read (user)
  // ============================================================
  static Future<List<PaymentRequestModel>> fetchMyRequests() async {
    final u = await SessionManager.getUser();
    if (u == null) return [];

    final res = await ApiClient.get(
      AppConstants.full('/api/payment/orders/${u['id']}'),
    );
    if (res['success'] != true) return [];

    final list = (res['orders'] as List?) ?? [];
    return list.map((e) {
      final m = Map<String, dynamic>.from(e as Map);
      _fixReceiptUrl(m);
      return PaymentRequestModel.fromJson(m);
    }).toList();
  }

  // ============================================================
  // طلبات الدفع — Read (admin)
  // ============================================================
  static Future<Map<String, dynamic>> fetchAllRequests({
    String? status,
    int limit = 50,
    int offset = 0,
  }) async {
    final params = <String>[];
    if (status != null && status.isNotEmpty) params.add('status=$status');
    params.add('limit=$limit');
    params.add('offset=$offset');
    final query = params.join('&');

    final res = await ApiClient.get(
      AppConstants.full('/api/payment/all?$query'),
      extraHeaders: _adminHeaders,
    );

    if (res['success'] != true) {
      return {'items': [], 'total': 0, 'has_more': false};
    }

    final rawItems = (res['items'] ?? res['orders']) as List?;
    final items = (rawItems ?? []).map((e) {
      final m = Map<String, dynamic>.from(e as Map);
      _fixReceiptUrl(m);
      _fixUserAvatar(m);
      return PaymentRequestModel.fromJson(m);
    }).toList();

    return {
      'items': items,
      'total': res['total'] ?? items.length,
      'has_more': res['has_more'] == true,
    };
  }

  static Future<PaymentRequestModel?> fetchRequestById(int orderId) async {
    final res = await ApiClient.get(
      AppConstants.full('/api/payment/order/$orderId'),
      extraHeaders: _adminHeaders,
    );
    if (res['success'] != true) return null;
    final m = Map<String, dynamic>.from(res['order'] as Map);
    _fixReceiptUrl(m);
    _fixUserAvatar(m);
    return PaymentRequestModel.fromJson(m);
  }

  // ============================================================
  // طلبات الدفع — Update (admin)
  // ============================================================
  static Future<Map<String, dynamic>> updateStatus({
    required int orderId,
    required String status,
    String? adminNotes,
  }) {
    return ApiClient.post(
      AppConstants.full('/api/payment/update/$orderId'),
      {'status': status, if (adminNotes != null) 'admin_notes': adminNotes},
      extraHeaders: _adminHeaders,
    );
  }

  // ============================================================
  // ✅ v1.2 — User Actions (Soft Delete + Cancel)
  // ============================================================

  /// إلغاء طلب دفع (من المستخدم) — الحالة تصبح 'cancelled'
  ///
  /// يسمح فقط إذا كان الطلب `pending` (الباكند يتحقق أيضاً).
  static Future<Map<String, dynamic>> userCancelRequest(int orderId) async {
    final u = await SessionManager.getUser();
    if (u == null) {
      return {'success': false, 'message': 'يجب تسجيل الدخول'};
    }

    return ApiClient.post(AppConstants.full('/api/order/cancel/$orderId'), {
      'user_id': u['id'],
    });
  }

  /// حذف ناعم من جهة المستخدم:
  ///   - يختفي الطلب من قائمة المستخدم فوراً
  ///   - يظهر للأدمن مع شارة "حُذف بواسطة المستخدم"
  ///   - يُحذف نهائياً بعد 24 ساعة عبر cron job
  static Future<Map<String, dynamic>> userDeleteRequest(int orderId) async {
    final u = await SessionManager.getUser();
    if (u == null) {
      return {'success': false, 'message': 'يجب تسجيل الدخول'};
    }

    return ApiClient.post(
      AppConstants.full('/api/order/user-delete/$orderId'),
      {'user_id': u['id']},
    );
  }

  // ============================================================
  // إحصائيات (admin)
  // ============================================================
  static Future<Map<String, dynamic>> fetchStats() async {
    final res = await ApiClient.get(
      AppConstants.full('/api/payment/stats'),
      extraHeaders: _adminHeaders,
    );
    if (res['success'] != true) return {};
    return (res['stats'] as Map?)?.cast<String, dynamic>() ?? {};
  }

  // ============================================================
  // Helpers (private)
  // ============================================================
  static void _fixReceiptUrl(Map<String, dynamic> item) {
    try {
      final raw = item['items']?.toString() ?? '';
      if (raw.isEmpty) return;
      final decoded = jsonDecode(raw);
      if (decoded is! List || decoded.isEmpty) return;

      final payload = decoded.first;
      if (payload is Map) {
        final receipt = payload['receipt_url']?.toString() ?? '';
        if (receipt.isNotEmpty && !receipt.startsWith('http')) {
          payload['receipt_url'] = buildUrl(receipt);
        }
      }
      item['items'] = jsonEncode(decoded);
    } catch (_) {}
  }

  static void _fixUserAvatar(Map<String, dynamic> item) {
    final av = item['user_avatar']?.toString() ?? '';
    if (av.isNotEmpty && !av.startsWith('http')) {
      item['user_avatar'] = buildUrl(av);
    }
  }
}
