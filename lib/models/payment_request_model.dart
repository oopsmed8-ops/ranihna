// lib/models/payment_request_model.dart

import 'dart:convert';

/// ============================================================
/// PaymentRequestModel — نموذج طلب دفع إلكتروني
/// ============================================================
///
/// ✅ v2.0 — order_code + دعم Dark Mode عبر statusLabel/key + إصلاحات
class PaymentRequestModel {
  final int id;
  final String orderCode;
  final int userId;
  final String userName;
  final String userPhone;
  final String? userAvatar;
  final bool userVerified;

  final String purpose;
  final String purposeLabel;
  final Map<String, dynamic> reference;
  final double amount;
  final int? paymentAccountId;
  final String paymentAccountHolder;
  final String paymentAccountNumber;
  final String paymentMethod;
  final String paymentMethodLabel;
  final String? receiptUrl;
  final String? receiptType;
  final String? notes;
  final String? adminNotes;

  final String status;
  final String createdAt;
  final String? updatedAt;

  PaymentRequestModel({
    required this.id,
    this.orderCode = '',
    required this.userId,
    required this.userName,
    required this.userPhone,
    this.userAvatar,
    this.userVerified = false,
    required this.purpose,
    required this.purposeLabel,
    required this.reference,
    required this.amount,
    this.paymentAccountId,
    required this.paymentAccountHolder,
    required this.paymentAccountNumber,
    required this.paymentMethod,
    required this.paymentMethodLabel,
    this.receiptUrl,
    this.receiptType,
    this.notes,
    this.adminNotes,
    required this.status,
    required this.createdAt,
    this.updatedAt,
  });

  // ============================================================
  // copyWith
  // ============================================================
  PaymentRequestModel copyWith({
    int? id,
    String? orderCode,
    int? userId,
    String? userName,
    String? userPhone,
    String? userAvatar,
    bool? userVerified,
    String? purpose,
    String? purposeLabel,
    Map<String, dynamic>? reference,
    double? amount,
    int? paymentAccountId,
    String? paymentAccountHolder,
    String? paymentAccountNumber,
    String? paymentMethod,
    String? paymentMethodLabel,
    String? receiptUrl,
    String? receiptType,
    String? notes,
    String? adminNotes,
    String? status,
    String? createdAt,
    String? updatedAt,
  }) {
    return PaymentRequestModel(
      id: id ?? this.id,
      orderCode: orderCode ?? this.orderCode,
      userId: userId ?? this.userId,
      userName: userName ?? this.userName,
      userPhone: userPhone ?? this.userPhone,
      userAvatar: userAvatar ?? this.userAvatar,
      userVerified: userVerified ?? this.userVerified,
      purpose: purpose ?? this.purpose,
      purposeLabel: purposeLabel ?? this.purposeLabel,
      reference: reference ?? this.reference,
      amount: amount ?? this.amount,
      paymentAccountId: paymentAccountId ?? this.paymentAccountId,
      paymentAccountHolder: paymentAccountHolder ?? this.paymentAccountHolder,
      paymentAccountNumber: paymentAccountNumber ?? this.paymentAccountNumber,
      paymentMethod: paymentMethod ?? this.paymentMethod,
      paymentMethodLabel: paymentMethodLabel ?? this.paymentMethodLabel,
      receiptUrl: receiptUrl ?? this.receiptUrl,
      receiptType: receiptType ?? this.receiptType,
      notes: notes ?? this.notes,
      adminNotes: adminNotes ?? this.adminNotes,
      status: status ?? this.status,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  // ============================================================
  // From JSON — يدعم عدة تنسيقات
  // ============================================================
  factory PaymentRequestModel.fromJson(Map<String, dynamic> j) {
    // ✅ v2.0 — استخراج payload من items (JSON string)
    Map<String, dynamic> payload = {};
    try {
      final raw = j['items']?.toString() ?? '';
      if (raw.isNotEmpty) {
        final decoded = jsonDecode(raw);
        if (decoded is List && decoded.isNotEmpty) {
          payload = Map<String, dynamic>.from(decoded.first as Map);
        }
      }
    } catch (_) {}

    // ✅ v2.0 — reference قد يكون Map مباشر أو JSON string
    Map<String, dynamic> reference = {};
    final refRaw = payload['reference'];
    if (refRaw is Map) {
      reference = Map<String, dynamic>.from(refRaw);
    } else if (refRaw is String && refRaw.isNotEmpty) {
      try {
        final decoded = jsonDecode(refRaw);
        if (decoded is Map) {
          reference = Map<String, dynamic>.from(decoded);
        }
      } catch (_) {}
    }

    return PaymentRequestModel(
      id: _parseInt(j['id']) ?? 0,
      orderCode: _readOrderCode(j),
      userId: _parseInt(j['user_id']) ?? 0,
      userName: j['user_name']?.toString() ?? '',
      userPhone: j['user_phone']?.toString() ?? '',
      userAvatar: _nullIfEmpty(j['user_avatar']),
      userVerified: j['user_verified'] == true || j['user_verified'] == 1,
      purpose: payload['purpose']?.toString() ?? 'other',
      purposeLabel: payload['purpose_label']?.toString() ?? '',
      reference: reference,
      amount: _parseDouble(payload['amount'] ?? j['total_price']),
      paymentAccountId: _parseInt(payload['payment_account_id']),
      paymentAccountHolder: payload['payment_account_holder']?.toString() ?? '',
      paymentAccountNumber: payload['payment_account_number']?.toString() ?? '',
      paymentMethod: payload['payment_method']?.toString() ?? '',
      paymentMethodLabel: payload['payment_method_label']?.toString() ?? '',
      receiptUrl: _nullIfEmpty(payload['receipt_url']),
      receiptType: _nullIfEmpty(payload['receipt_type']),
      notes: _nullIfEmpty(payload['notes']),
      adminNotes: _nullIfEmpty(payload['admin_notes']),
      status: j['status']?.toString() ?? 'pending',
      createdAt: j['created_at']?.toString() ?? '',
      updatedAt: _nullIfEmpty(j['updated_at']),
    );
  }

  // ============================================================
  // Helpers — status
  // ============================================================
  bool get isPending => status == 'pending';
  bool get isConfirmed => status == 'confirmed';
  bool get isFailed => status == 'failed';
  bool get isCancelled => status == 'cancelled';

  bool get hasReceipt => receiptUrl != null && receiptUrl!.isNotEmpty;
  bool get isReceiptImage => receiptType == 'image';
  bool get isReceiptPdf => receiptType == 'pdf';

  /// ✅ v2.0 — مفتاح الحالة (للاستخدام مع الترجمة في UI)
  ///
  /// استخدم هذا المفتاح مع `AppStrings.t` أو مع دالة الترجمة:
  ///   `statusKey` → 'pending' | 'confirmed' | 'failed' | 'cancelled'
  String get statusKey => status;

  /// ✅ v2.0 — التسمية العربية (fallback)
  /// ⚠️ للاستخدام مع الترجمة الديناميكية، استخدم `statusKey` بدلاً من هذا.
  String get statusLabel {
    switch (status) {
      case 'pending':
        return '⏳ قيد المراجعة';
      case 'confirmed':
        return '✅ مؤكد';
      case 'failed':
        return '❌ فشل';
      case 'cancelled':
        return '🚫 ملغى';
      default:
        return status;
    }
  }

  /// ✅ v2.0 — تسمية نظيفة بدون إيموجي (للاستخدام مع أيقونة Material)
  String get statusLabelClean {
    switch (status) {
      case 'pending':
        return 'قيد المراجعة';
      case 'confirmed':
        return 'مؤكد';
      case 'failed':
        return 'فشل';
      case 'cancelled':
        return 'ملغى';
      default:
        return status;
    }
  }

  // ============================================================
  // Helpers — time
  // ============================================================
  String get timeAgo {
    if (createdAt.isEmpty) return '';
    try {
      final dt = DateTime.parse(createdAt.replaceFirst(' ', 'T'));
      final diff = DateTime.now().difference(dt);

      if (diff.isNegative || diff.inSeconds < 60) return 'الآن';
      if (diff.inMinutes < 60) {
        final m = diff.inMinutes;
        if (m == 1) return 'منذ دقيقة';
        if (m == 2) return 'منذ دقيقتين';
        return 'منذ $m دقيقة';
      }
      if (diff.inHours < 24) {
        final h = diff.inHours;
        if (h == 1) return 'منذ ساعة';
        if (h == 2) return 'منذ ساعتين';
        return 'منذ $h ساعة';
      }
      if (diff.inDays < 7) {
        final d = diff.inDays;
        if (d == 1) return 'منذ يوم';
        if (d == 2) return 'منذ يومين';
        return 'منذ $d يوم';
      }
      if (diff.inDays < 30) {
        final w = (diff.inDays / 7).floor();
        if (w == 1) return 'منذ أسبوع';
        if (w == 2) return 'منذ أسبوعين';
        return 'منذ $w أسابيع';
      }
      if (diff.inDays < 365) {
        final mo = (diff.inDays / 30).floor();
        if (mo == 1) return 'منذ شهر';
        if (mo == 2) return 'منذ شهرين';
        return 'منذ $mo أشهر';
      }
      final y = (diff.inDays / 365).floor();
      if (y == 1) return 'منذ سنة';
      if (y == 2) return 'منذ سنتين';
      return 'منذ $y سنوات';
    } catch (_) {
      return createdAt;
    }
  }

  // ============================================================
  // Helpers — parsing
  // ============================================================

  /// ✅ v2.0 — قراءة order_code من عدة مفاتيح محتملة
  static String _readOrderCode(Map<String, dynamic> j) {
    final value =
        j['order_code'] ??
        j['order_reference'] ??
        j['order_ref'] ??
        j['reference'] ??
        j['order_number'];
    if (value == null) return '';
    return value.toString().trim();
  }

  static int? _parseInt(dynamic v) {
    if (v == null) return null;
    if (v is int) return v;
    if (v is num) return v.toInt();
    return int.tryParse(v.toString());
  }

  static double _parseDouble(dynamic v) {
    if (v == null) return 0;
    if (v is num) return v.toDouble();
    return double.tryParse(v.toString()) ?? 0;
  }

  static String? _nullIfEmpty(dynamic v) {
    if (v == null) return null;
    final s = v.toString().trim();
    return s.isEmpty ? null : s;
  }

  // ============================================================
  // toString — للتشخيص
  // ============================================================
  @override
  String toString() =>
      'PaymentRequestModel(id: $id, code: $orderCode, '
      'amount: $amount, status: $status)';
}
