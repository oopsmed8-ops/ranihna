import '../core/api_client.dart';
import '../core/constants.dart';
import '../core/session_manager.dart';
import '../models/network_model.dart';
import '../models/order_model.dart';

class FlexyService {
  // ============================================================
  // Validation
  // ============================================================

  /// ✅ التحقق من رقم الهاتف الجزائري
  /// الصيغ المقبولة:
  /// - 05XXXXXXXX (Djezzy)
  /// - 06XXXXXXXX (Mobilis)
  /// - 07XXXXXXXX (Ooredoo)
  /// - 02XXXXXXXX (ثابت)
  static Map<String, dynamic> validatePhone(String phone) {
    final clean = phone.trim().replaceAll(RegExp(r'[\s-]'), '');

    if (clean.isEmpty) {
      return {'valid': false, 'message': 'الرجاء إدخال رقم الهاتف'};
    }

    if (!RegExp(r'^\d+$').hasMatch(clean)) {
      return {'valid': false, 'message': 'الرقم يجب أن يحتوي على أرقام فقط'};
    }

    if (clean.length != 10) {
      return {
        'valid': false,
        'message': 'الرقم يجب أن يكون 10 أرقام (${clean.length}/10)'
      };
    }

    final prefix = clean.substring(0, 2);
    final validPrefixes = ['05', '06', '07', '02'];

    if (!validPrefixes.contains(prefix)) {
      return {
        'valid': false,
        'message': 'الرقم يجب أن يبدأ بـ 05 / 06 / 07 / 02'
      };
    }

    return {'valid': true, 'phone': clean};
  }

  /// ✅ التحقق من المبلغ
  static Map<String, dynamic> validateAmount(int amount) {
    if (amount < kFlexyMinAmount) {
      return {
        'valid': false,
        'message': 'الحد الأدنى $kFlexyMinAmount DA'
      };
    }

    if (amount > kFlexyMaxAmount) {
      return {
        'valid': false,
        'message': 'الحد الأقصى $kFlexyMaxAmount DA'
      };
    }

    return {'valid': true, 'amount': amount};
  }

  // ============================================================
  // Commission Calculator
  // ============================================================
  static Map<String, int> calculateCommission(int amount) {
    final commission = (amount * kFlexyCommissionRate).round();
    return {
      'amount': amount,
      'commission': commission,
      'total': amount + commission,
    };
  }

  // ============================================================
  // Create Flexy Order
  // ============================================================
  /// إنشاء طلب فليكسي
  ///
  /// [network] — الشبكة (djezzy, mobilis, ooredoo)
  /// [operationType] — نوع العملية (recharge, bill)
  /// [phone] — رقم الهاتف
  /// [amount] — المبلغ
  /// [isOtherNumber] — هل الرقم لمستخدم آخر؟
  static Future<Map<String, dynamic>> createFlexyOrder({
    required NetworkType network,
    required FlexyOperationType operationType,
    required String phone,
    required int amount,
    bool isOtherNumber = false,
  }) async {
    final u = await SessionManager.getUser();
    if (u == null) {
      return {'success': false, 'message': 'يجب تسجيل الدخول'};
    }

    // ✅ 1. التحقق من الرقم
    final phoneCheck = validatePhone(phone);
    if (phoneCheck['valid'] != true) {
      return {'success': false, 'message': phoneCheck['message']};
    }
    final cleanPhone = phoneCheck['phone'] as String;

    // ✅ 2. التحقق من المبلغ
    final amountCheck = validateAmount(amount);
    if (amountCheck['valid'] != true) {
      return {'success': false, 'message': amountCheck['message']};
    }

    // ✅ 3. حساب العمولة
    final calc = calculateCommission(amount);
    final total = calc['total']!;

    // ✅ 4. إنشاء بيانات الطلب
    final networkInfo =
        kNetworks.firstWhere((n) => n.type == network);

    final orderData = FlexyOrderData.compute(
      network: network,
      operationType: operationType,
      phone: cleanPhone,
      amount: amount,
      isOtherNumber: isOtherNumber,
    );

    // ✅ 5. إنشاء items JSON
    final itemsJson = orderData.toItemsJson();

    // ✅ 6. الموقع (يُعرض للمستخدم كمرجع)
    final location =
        isOtherNumber ? 'رقم آخر: $cleanPhone' : 'رقمك: $cleanPhone';

    // ✅ 7. استدعاء السيرفر
    final res = await ApiClient.post(
      AppConstants.full('/api/order'),
      {
        'user_id': u['id'],
        'user_name': u['name'],
        'items': itemsJson,
        'total_price': total,
        'location': location,
        'order_type': 'flexy',
      },
    );

    // ✅ 8. معالجة النتيجة
    if (res['success'] == true) {
      return {
        'success': true,
        'message':
            '✅ تم إرسال طلب ${operationType.label} لـ ${networkInfo.nameAr}',
        'order_id': res['order_id'],
        'data': {
          'network': networkInfo.name,
          'operation': operationType.label,
          'phone': cleanPhone,
          'amount': amount,
          'commission': calc['commission'],
          'total': total,
        },
      };
    }

    return {
      'success': false,
      'message': res['message'] ?? 'فشل إنشاء الطلب',
    };
  }

  // ============================================================
  // Fetch My Flexy Orders
  // ============================================================
  static Future<List<OrderModel>> fetchMyFlexyOrders() async {
    final u = await SessionManager.getUser();
    if (u == null) return [];

    final res = await ApiClient.get(
      AppConstants.full('/api/orders/user/${u['id']}?type=flexy'),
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

  /// تنسيق الرقم للعرض: 0556 12 34 56
  static String formatPhone(String phone) {
    final clean = phone.trim().replaceAll(RegExp(r'[\s-]'), '');
    if (clean.length != 10) return phone;
    return '${clean.substring(0, 4)} ${clean.substring(4, 6)} '
        '${clean.substring(6, 8)} ${clean.substring(8, 10)}';
  }

  /// تنسيق المبلغ مع فاصلة الآلاف
  static String formatAmount(int amount) {
    final s = amount.toString();
    final buffer = StringBuffer();
    for (int i = 0; i < s.length; i++) {
      if (i > 0 && (s.length - i) % 3 == 0) buffer.write(',');
      buffer.write(s[i]);
    }
    return buffer.toString();
  }

  /// التحقق من إمكانية إتمام الطلب
  static Map<String, dynamic> canSubmit({
    required NetworkType? network,
    required String phone,
    required int? amount,
  }) {
    if (network == null) {
      return {'can': false, 'reason': 'اختر الشبكة'};
    }

    final phoneCheck = validatePhone(phone);
    if (phoneCheck['valid'] != true) {
      return {'can': false, 'reason': phoneCheck['message']};
    }

    if (amount == null || amount <= 0) {
      return {'can': false, 'reason': 'اختر المبلغ'};
    }

    final amountCheck = validateAmount(amount);
    if (amountCheck['valid'] != true) {
      return {'can': false, 'reason': amountCheck['message']};
    }

    return {'can': true};
  }
}