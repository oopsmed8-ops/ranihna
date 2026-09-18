import '../core/api_client.dart';
import '../core/constants.dart';
import '../core/session_manager.dart';
import '../models/delivery_model.dart';
import '../models/order_model.dart';

class DeliveryService {
  // ============================================================
  // Validation
  // ============================================================
  static Map<String, dynamic> validate({
    required String fromAddress,
    required String toAddress,
    required String recipientName,
    required String recipientPhone,
  }) {
    if (fromAddress.trim().isEmpty) {
      return {'valid': false, 'message': 'عنوان الاستلام مطلوب'};
    }
    if (fromAddress.trim().length < 5) {
      return {'valid': false, 'message': 'عنوان الاستلام قصير جداً'};
    }
    if (toAddress.trim().isEmpty) {
      return {'valid': false, 'message': 'عنوان التسليم مطلوب'};
    }
    if (toAddress.trim().length < 5) {
      return {'valid': false, 'message': 'عنوان التسليم قصير جداً'};
    }
    if (recipientName.trim().isEmpty) {
      return {'valid': false, 'message': 'اسم المستلم مطلوب'};
    }
    if (recipientName.trim().length < 3) {
      return {'valid': false, 'message': 'اسم المستلم قصير جداً'};
    }

    final cleanPhone = recipientPhone.trim().replaceAll(RegExp(r'[\s-]'), '');
    if (cleanPhone.length != 10) {
      return {'valid': false, 'message': 'رقم المستلم يجب أن يكون 10 أرقام'};
    }
    if (!RegExp(r'^\d+$').hasMatch(cleanPhone)) {
      return {'valid': false, 'message': 'رقم المستلم غير صالح'};
    }

    return {'valid': true};
  }

  // ============================================================
  // Create Delivery Order
  // ============================================================
  static Future<Map<String, dynamic>> createDeliveryOrder({
    required DeliveryType type,
    required PackageSize size,
    required String fromAddress,
    required String toAddress,
    required String recipientName,
    required String recipientPhone,
    String notes = '',
  }) async {
    final u = await SessionManager.getUser();
    if (u == null) {
      return {'success': false, 'message': 'يجب تسجيل الدخول'};
    }

    final check = validate(
      fromAddress: fromAddress,
      toAddress: toAddress,
      recipientName: recipientName,
      recipientPhone: recipientPhone,
    );

    if (check['valid'] != true) {
      return {'success': false, 'message': check['message']};
    }

    final data = DeliveryOrderData(
      type: type,
      size: size,
      fromAddress: fromAddress.trim(),
      toAddress: toAddress.trim(),
      recipientName: recipientName.trim(),
      recipientPhone: recipientPhone.trim(),
      notes: notes.trim(),
    );

    final location = 'من: ${data.fromAddress} → إلى: ${data.toAddress}';

    final res = await ApiClient.post(
      AppConstants.full('/api/order'),
      {
        'user_id': u['id'],
        'user_name': u['name'],
        'items': data.toItemsJson(),
        'total_price': data.totalPrice,
        'location': location,
        'order_type': 'delivery',
      },
    );

    if (res['success'] == true) {
      return {
        'success': true,
        'message': '✅ تم إنشاء طلب التوصيل',
        'order_id': res['order_id'],
        'data': {
          'type': type.label,
          'size': size.label,
          'total': data.totalPrice,
          'from': fromAddress,
          'to': toAddress,
        },
      };
    }

    return {
      'success': false,
      'message': res['message'] ?? 'فشل إنشاء الطلب',
    };
  }

  // ============================================================
  // Fetch My Delivery Orders
  // ============================================================
  static Future<List<OrderModel>> fetchMyDeliveryOrders() async {
    final u = await SessionManager.getUser();
    if (u == null) return [];

    final res = await ApiClient.get(
      AppConstants.full('/api/orders/user/${u['id']}?type=delivery'),
    );

    if (res['success'] != true) return [];

    final list = (res['orders'] as List?) ?? [];
    return list
        .map((e) =>
            OrderModel.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();
  }

  // ============================================================
  // Helpers
  // ============================================================
  static String formatPhone(String phone) {
    final clean = phone.trim().replaceAll(RegExp(r'[\s-]'), '');
    if (clean.length != 10) return phone;
    return '${clean.substring(0, 4)} ${clean.substring(4, 6)} '
        '${clean.substring(6, 8)} ${clean.substring(8, 10)}';
  }
}