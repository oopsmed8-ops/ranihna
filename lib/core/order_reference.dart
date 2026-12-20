// lib/core/order_reference.dart

import 'dart:math';

/// ⚠️ DEPRECATED — v2.0
///
/// Backend now generates `order_code` with format:
///   `YYYYMMDDHHmmss + 4 random chars`
/// Example: `20260214183045A7K9`
///
/// هذا الملف محتفظ به للتوافق الخلفي فقط، في حال استُخدم في أي مكان
/// لم يُحدَّث بعد. لا تستخدمه في كود جديد.
///
/// استخدم بدلاً منه:
///   • `OrderModel.displayReference` — لعرض مرجع الطلب
///   • `RepairRequestModel.displayReference` — لمرجع طلب الصيانة
///   • `PaymentRequestModel.orderCode` — لمرجع طلب الدفع
@Deprecated(
  'Backend now generates order_code — use OrderModel.displayReference',
)
class OrderReference {
  OrderReference._();

  /// الأحرف المسموحة — بدون O/0/I/1 لتجنب الالتباس
  static const _alphabet = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
  static final Random _random = Random.secure();

  /// توليد مرجع محلي فقط عند غياب `order_code` من السيرفر.
  ///
  /// يُستخدم كـ fallback فقط (نادراً).
  /// في الحالة الطبيعية، الباكند يُرجع `order_code` مباشرة،
  /// فلا حاجة لاستخدام هذه الدالة.
  static String generate([DateTime? now]) {
    final dt = now ?? DateTime.now();
    final stamp =
        '${dt.year.toString().padLeft(4, '0')}'
        '${dt.month.toString().padLeft(2, '0')}'
        '${dt.day.toString().padLeft(2, '0')}'
        '${dt.hour.toString().padLeft(2, '0')}'
        '${dt.minute.toString().padLeft(2, '0')}'
        '${dt.second.toString().padLeft(2, '0')}';
    final suffix = List.generate(
      4,
      (_) => _alphabet[_random.nextInt(_alphabet.length)],
    ).join();
    return '$stamp$suffix';
  }

  /// استخراج مرجع من JSON قادم من السيرفر.
  ///
  /// يجرّب عدة مفاتيح محتملة بالترتيب:
  ///   1. `order_code`       — المعيار الجديد (v2.0)
  ///   2. `order_reference`  — اسم بديل
  ///   3. `order_ref`        — اختصار
  ///   4. `reference`        — عام
  ///   5. `order_number`     — قديم
  ///
  /// يُعيد سلسلة فارغة إذا لم يجد أي مفتاح.
  static String fromJson(Map<String, dynamic> json) {
    final existing =
        (json['order_code'] ??
                json['order_reference'] ??
                json['order_ref'] ??
                json['reference'] ??
                json['order_number'])
            ?.toString()
            .trim();
    if (existing != null && existing.isNotEmpty) return existing;
    return '';
  }

  /// هل هذا الملف مهجور؟ — يساعد في الفحوصات الثابتة
  static bool get isDeprecated => true;
}
