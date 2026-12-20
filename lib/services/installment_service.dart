// lib/services/installment_service.dart

import 'dart:convert';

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
      return {
        'valid': false,
        'message': 'الدفعة الأولى يجب أن تكون أقل من السعر',
      };
    }

    return {'valid': true};
  }

  // ============================================================
  // Create Installment Order
  // ============================================================
  /// ✅ v2.1 — يقبل `productId` اختيارياً لربط الطلب بالمنتج الأصلي.
  ///
  /// عندما يُمرَّر `productId`:
  ///   • يُخزَّن في `items[0].id` و `items[0].product_id`
  ///   • يُخزَّن في `details.product_id`
  ///
  /// هذا يسمح لصفحة تفاصيل الطلب بجلب صورة المنتج
  /// والانتقال إلى صفحة تفاصيل المنتج عند النقر.
  static Future<Map<String, dynamic>> createInstallmentOrder({
    required String title,
    required double productPrice,
    required InstallmentPlan plan,
    double downPayment = 0,
    String notes = '',
    int? productId,
  }) async {
    final u = await SessionManager.getUser();
    if (u == null) {
      return {'success': false, 'message': 'يجب تسجيل الدخول'};
    }

    // ─── 1. التحقق ───
    final check = validate(
      productPrice: productPrice,
      plan: plan,
      downPayment: downPayment,
    );

    if (check['valid'] != true) {
      return {'success': false, 'message': check['message']};
    }

    // ─── 2. حساب التفاصيل ───
    final data = InstallmentData.compute(
      productPrice: productPrice,
      plan: plan,
      downPayment: downPayment,
    );

    // ─── 3. بناء items JSON (مع product_id إن وُجد) ───
    final itemsJson = _buildItemsJson(
      productId: productId,
      title: title,
      totalWithInterest: data.totalWithInterest,
      productPrice: data.productPrice,
      downPayment: data.downPayment,
      months: data.plan.months,
      monthlyPayment: data.monthlyPayment,
      interestRate: data.plan.interestRate,
    );

    // ─── 4. بناء details Map (مع product_id إن وُجد) ───
    final detailsMap = <String, dynamic>{
      'product_title': title,
      'product_price': data.productPrice,
      'down_payment': data.downPayment,
      'months': data.plan.months,
      'monthly_payment': data.monthlyPayment,
      'interest_rate': data.plan.interestRate,
      'plan_label': data.plan.labelAr,
    };
    if (productId != null && productId > 0) {
      detailsMap['product_id'] = productId;
    }

    // ─── 5. إرسال الطلب ───
    final res = await ApiClient.post(AppConstants.full('/api/order'), {
      'user_id': u['id'],
      'user_name': u['name'],
      'items': itemsJson,
      'total_price': data.totalWithInterest,
      'location': '',
      'order_type': 'installment',
      'customer_notes': notes,
      'details': detailsMap,
    });

    if (res['success'] == true) {
      return {
        'success': true,
        'message': '✅ تم إرسال طلب التقسيط',
        'order_id': res['order_id'],
        'order_reference': res['order_reference'] ?? res['order_code'],
        'data': {
          'plan': plan.labelAr,
          'months': plan.months,
          'monthly': data.monthlyPayment,
          'total': data.totalWithInterest,
          'down_payment': downPayment,
        },
      };
    }

    return {'success': false, 'message': res['message'] ?? 'فشل إنشاء الطلب'};
  }

  // ============================================================
  // Helpers
  // ============================================================

  /// ✅ v2.1 — بناء items JSON مع دعم product_id
  static String _buildItemsJson({
    int? productId,
    required String title,
    required double totalWithInterest,
    required double productPrice,
    required double downPayment,
    required int months,
    required double monthlyPayment,
    required double interestRate,
  }) {
    final map = <String, dynamic>{
      'name': title,
      'qty': 1,
      'total': totalWithInterest,
      'price': productPrice,
      'product_price': productPrice,
      'down_payment': downPayment,
      'months': months,
      'monthly_payment': monthlyPayment,
      'interest_rate': interestRate,
    };
    if (productId != null && productId > 0) {
      // ✅ id يُمكّن order_details من جلب المنتج
      map['id'] = productId;
      map['product_id'] = productId;
    }
    return jsonEncode([map]);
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
        .map((e) => OrderModel.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();
  }

  // ============================================================
  // Format Helpers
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
