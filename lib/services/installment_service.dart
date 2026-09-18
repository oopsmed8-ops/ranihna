import '../core/api_client.dart';
import '../core/constants.dart';
import '../core/session_manager.dart';
import '../models/installment_model.dart';
import '../models/order_model.dart';

class InstallmentService {
  // ============================================================
  // Validation
  // ============================================================
  static Map<String, dynamic> validate({
    required double productPrice,
    required InstallmentPlan? plan,
    double downPayment = 0,
  }) {
    if (productPrice <= 0) {
      return {'valid': false, 'message': 'السعر غير صالح'};
    }
    if (productPrice < 500) {
      return {'valid': false, 'message': 'الحد الأدنى 500 DA'};
    }
    if (productPrice > 500000) {
      return {'valid': false, 'message': 'الحد الأقصى 500,000 DA'};
    }
    if (plan == null) {
      return {'valid': false, 'message': 'اختر خطة التقسيط'};
    }
    if (downPayment < 0) {
      return {'valid': false, 'message': 'الدفعة الأولى غير صالحة'};
    }
    if (downPayment >= productPrice) {
      return {'valid': false, 'message': 'الدفعة الأولى يجب أن تكون أقل من السعر'};
    }

    return {'valid': true};
  }

  // ============================================================
  // Create Installment Order
  // ============================================================
  static Future<Map<String, dynamic>> createInstallmentOrder({
    required String title,
    required double productPrice,
    required InstallmentPlan plan,
    double downPayment = 0,
    String notes = '',
  }) async {
    final u = await SessionManager.getUser();
    if (u == null) {
      return {'success': false, 'message': 'يجب تسجيل الدخول'};
    }

    final check = validate(
      productPrice: productPrice,
      plan: plan,
      downPayment: downPayment,
    );

    if (check['valid'] != true) {
      return {'success': false, 'message': check['message']};
    }

    final data = InstallmentData.compute(
      productPrice: productPrice,
      plan: plan,
      downPayment: downPayment,
    );

    final location = notes.isEmpty
        ? 'تقسيط: ${plan.labelAr}'
        : 'تقسيط: ${plan.labelAr} — $notes';

    final res = await ApiClient.post(
      AppConstants.full('/api/order'),
      {
        'user_id': u['id'],
        'user_name': u['name'],
        'items': data.toItemsJson(),
        'total_price': data.totalWithInterest,
        'location': location,
        'order_type': 'installment',
      },
    );

    if (res['success'] == true) {
      return {
        'success': true,
        'message': '✅ تم إرسال طلب التقسيط',
        'order_id': res['order_id'],
        'data': {
          'plan': plan.labelAr,
          'months': plan.months,
          'monthly': data.monthlyPayment,
          'total': data.totalWithInterest,
          'down_payment': downPayment,
        },
      };
    }

    return {
      'success': false,
      'message': res['message'] ?? 'فشل إنشاء الطلب',
    };
  }

  // ============================================================
  // Fetch My Installment Orders
  // ============================================================
  static Future<List<OrderModel>> fetchMyInstallmentOrders() async {
    final u = await SessionManager.getUser();
    if (u == null) return [];

    final res = await ApiClient.get(
      AppConstants.full('/api/orders/user/${u['id']}?type=installment'),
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
  static String formatAmount(double amount) {
    final s = amount.toStringAsFixed(0);
    final buffer = StringBuffer();
    for (int i = 0; i < s.length; i++) {
      if (i > 0 && (s.length - i) % 3 == 0) buffer.write(',');
      buffer.write(s[i]);
    }
    return buffer.toString();
  }
}