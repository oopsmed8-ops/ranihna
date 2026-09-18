import 'dart:convert';
import '../core/api_client.dart';
import '../core/constants.dart';
import '../core/session_manager.dart';
import '../models/cart_item_model.dart';
import '../models/order_model.dart';

class OrderService {
  // ============================================================
  // Create Order
  // ============================================================
  static Future<Map<String, dynamic>> createOrder({
    required List<CartItemModel> items,
    required double totalPrice,
    required String location,
    String orderType = 'product',
  }) async {
    final u = await SessionManager.getUser();
    if (u == null) {
      return {'success': false, 'message': 'يجب تسجيل الدخول'};
    }

    final itemsJson = jsonEncode(
      items.map((e) => e.toOrderItem()).toList(),
    );

    return ApiClient.post(
      AppConstants.full('/api/order'),
      {
        'user_id': u['id'],
        'user_name': u['name'],
        'items': itemsJson,
        'total_price': totalPrice,
        'location': location,
        'order_type': orderType,
      },
    );
  }

  // ============================================================
  // Fetch My Orders (مع فلترة اختيارية حسب النوع)
  // ============================================================
  /// [type] = null أو 'all' → جميع الطلبات
  /// [type] = 'product' | 'flexy' | 'delivery' | 'installment' | 'repair'
  static Future<List<OrderModel>> fetchMyOrders({String? type}) async {
    final u = await SessionManager.getUser();
    if (u == null) return [];

    // ✅ إضافة فلتر النوع
    final typeQuery = (type != null && type != 'all') ? '?type=$type' : '';

    final res = await ApiClient.get(
      AppConstants.full('/api/orders/user/${u['id']}$typeQuery'),
    );

    if (res['success'] != true) {
      // fallback (لا يستخدم الفلترة من السيرفر)
      return _fetchMyOrdersLegacy(u['id'] as int, type: type);
    }

    final list = (res['orders'] as List?) ?? [];
    return list
        .map((e) => OrderModel.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();
  }

  static Future<List<OrderModel>> _fetchMyOrdersLegacy(
    int userId, {
    String? type,
  }) async {
    final res = await ApiClient.get(
      AppConstants.full('/api/orders?user_id=$userId'),
    );
    if (res['success'] != true) return [];

    final list = (res['orders'] as List?) ?? [];
    return list
        .map((e) => OrderModel.fromJson(Map<String, dynamic>.from(e as Map)))
        .where((o) => o.userId == userId)
        .where((o) =>
            type == null || type == 'all' || o.orderType == type)
        .toList();
  }

  // ============================================================
  // Count Orders By Type (للعدّادات في التبويبات)
  // ============================================================
  /// يعيد Map مثل:
  /// {
  ///   'all': 3,
  ///   'product': 1,
  ///   'flexy': 1,
  ///   'delivery': 1,
  ///   'installment': 0,
  ///   'repair': 0,
  /// }
  static Future<Map<String, int>> fetchOrdersCount() async {
    final u = await SessionManager.getUser();
    if (u == null) return {};

    final res = await ApiClient.get(
      AppConstants.full('/api/orders/count-by-type/${u['id']}'),
    );

    if (res['success'] != true) return {};

    final counts = res['counts'];
    if (counts is! Map) return {};

    // ✅ تحويل آمن
    final result = <String, int>{};
    counts.forEach((key, value) {
      if (value is int) {
        result[key.toString()] = value;
      } else if (value is num) {
        result[key.toString()] = value.toInt();
      }
    });

    return result;
  }

  // ============================================================
  // Delete Order (حذف نهائي)
  // ============================================================
  static Future<Map<String, dynamic>> deleteOrder(int orderId) async {
    final u = await SessionManager.getUser();
    if (u == null) {
      return {'success': false, 'message': 'يجب تسجيل الدخول'};
    }

    return ApiClient.post(
      AppConstants.full('/api/order/delete/$orderId'),
      {'user_id': u['id']},
    );
  }

  // ============================================================
  // Cancel Order (إلغاء)
  // ============================================================
  static Future<Map<String, dynamic>> cancelOrder(int orderId) async {
    final u = await SessionManager.getUser();
    if (u == null) {
      return {'success': false, 'message': 'يجب تسجيل الدخول'};
    }

    return ApiClient.post(
      AppConstants.full('/api/order/cancel/$orderId'),
      {'user_id': u['id']},
    );
  }

  // ============================================================
  // Bulk Delete Orders (حذف جماعي)
  // ============================================================
  static Future<Map<String, dynamic>> bulkDeleteOrders(
      List<int> orderIds) async {
    final u = await SessionManager.getUser();
    if (u == null) {
      return {'success': false, 'message': 'يجب تسجيل الدخول'};
    }

    if (orderIds.isEmpty) {
      return {'success': false, 'message': 'لا توجد طلبات محددة'};
    }

    return ApiClient.post(
      AppConstants.full('/api/orders/bulk-delete'),
      {
        'user_id': u['id'],
        'order_ids': orderIds,
      },
    );
  }
}