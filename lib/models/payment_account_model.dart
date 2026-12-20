class PaymentAccountModel {
  final int id;
  final String type;             // 'baridimob' | 'ccp' | 'binance'
  final String typeLabel;        // '📱 بريدي موب' ...
  final String holderName;       // اسم صاحب الحساب
  final String accountNumber;    // رقم الحساب/العنوان
  final String? qrImageUrl;      // QR اختياري
  final String? notes;
  final bool isActive;
  final int displayOrder;
  final String createdAt;

  PaymentAccountModel({
    required this.id,
    required this.type,
    required this.typeLabel,
    required this.holderName,
    required this.accountNumber,
    this.qrImageUrl,
    this.notes,
    this.isActive = true,
    this.displayOrder = 0,
    this.createdAt = '',
  });

  factory PaymentAccountModel.fromJson(Map<String, dynamic> j) {
    return PaymentAccountModel(
      id: _parseInt(j['id']) ?? 0,
      type: j['type']?.toString() ?? '',
      typeLabel: j['type_label']?.toString() ?? '',
      holderName: j['holder_name']?.toString() ?? '',
      accountNumber: j['account_number']?.toString() ?? '',
      qrImageUrl: _nullIfEmpty(j['qr_image_url']),
      notes: _nullIfEmpty(j['notes']),
      isActive: j['is_active'] == true || j['is_active'] == 1,
      displayOrder: _parseInt(j['display_order']) ?? 0,
      createdAt: j['created_at']?.toString() ?? '',
    );
  }

  // ✅ أيقونة/لون حسب النوع
  String get icon {
    switch (type) {
      case 'baridimob':
        return '📱';
      case 'ccp':
        return '📄';
      case 'binance':
        return '💰';
      default:
        return '💳';
    }
  }

  static int? _parseInt(dynamic v) {
    if (v == null) return null;
    if (v is int) return v;
    if (v is num) return v.toInt();
    return int.tryParse(v.toString());
  }

  static String? _nullIfEmpty(dynamic v) {
    if (v == null) return null;
    final s = v.toString().trim();
    return s.isEmpty ? null : s;
  }
}