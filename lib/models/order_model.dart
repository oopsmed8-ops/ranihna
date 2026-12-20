import 'dart:convert';

class OrderModel {
  final int id;
  final String orderReference; // ✅ هذا هو order_code
  final int userId;
  final String userName;
  final String items;
  final double totalPrice;
  final String location;
  final String status;
  final String orderType;
  final String createdAt;
  final String? updatedAt;
  final String customerNotes;
  final String adminReply;
  final Map<String, dynamic> details;
  final List<Map<String, dynamic>> attachments;
  final bool isArchived;

  OrderModel({
    required this.id,
    required this.orderReference,
    required this.userId,
    required this.userName,
    required this.items,
    required this.totalPrice,
    required this.location,
    required this.status,
    required this.orderType,
    required this.createdAt,
    this.updatedAt,
    this.customerNotes = '',
    this.adminReply = '',
    this.details = const {},
    this.attachments = const [],
    this.isArchived = false,
  });

  factory OrderModel.fromJson(Map<String, dynamic> j) {
    Map<String, dynamic> details = {};
    List<Map<String, dynamic>> attachments = [];

    final d = j['details'];
    if (d is Map) {
      details = Map<String, dynamic>.from(d);
    } else {
      try {
        final x = jsonDecode(j['details_json']?.toString() ?? '');
        if (x is Map) details = Map<String, dynamic>.from(x);
      } catch (_) {}
    }

    final a = j['attachments'];
    if (a is List) {
      attachments = a
          .whereType<Map>()
          .map((e) => Map<String, dynamic>.from(e))
          .toList();
    } else {
      try {
        final x = jsonDecode(j['attachments_json']?.toString() ?? '');
        if (x is List) {
          attachments = x
              .whereType<Map>()
              .map((e) => Map<String, dynamic>.from(e))
              .toList();
        }
      } catch (_) {}
    }

    var notes = j['customer_notes']?.toString() ?? '';
    var adminReply = j['admin_reply']?.toString() ?? '';
    if (adminReply.isEmpty && details['admin_reply'] != null) {
      adminReply = details['admin_reply'].toString();
    }

    var location = j['location']?.toString() ?? '';
    if (j['order_type'] == 'installment') {
      if (notes.isEmpty &&
          location.startsWith('تقسيط:') &&
          location.contains('—')) {
        notes = location.split('—').skip(1).join('—').trim();
      }
      location = '';
    }

    final rawId = j['id'];
    final parsedId = rawId is int ? rawId : int.tryParse('$rawId') ?? 0;

    // ✅ v2.0 — دعم order_code الجديد + القديم
    final orderCode =
        (j['order_code'] ??
                j['order_reference'] ??
                j['order_ref'] ??
                j['reference'] ??
                '')
            .toString()
            .trim();

    return OrderModel(
      id: parsedId,
      orderReference: orderCode,
      userId: j['user_id'] ?? 0,
      userName: j['user_name']?.toString() ?? '',
      items: j['items']?.toString() ?? '',
      totalPrice: j['total_price'] is num
          ? (j['total_price'] as num).toDouble()
          : double.tryParse('${j['total_price']}') ?? 0,
      location: location,
      status: j['status']?.toString() ?? 'pending',
      orderType: j['order_type']?.toString() ?? 'product',
      createdAt: j['created_at']?.toString() ?? '',
      updatedAt: j['updated_at']?.toString(),
      customerNotes: notes,
      adminReply: adminReply,
      details: details,
      attachments: attachments,
      isArchived: j['is_archived'] == true || j['is_archived'] == 1,
    );
  }

  OrderModel copyWith({
    int? id,
    String? orderReference,
    int? userId,
    String? userName,
    String? items,
    double? totalPrice,
    String? location,
    String? status,
    String? orderType,
    String? createdAt,
    String? updatedAt,
    String? customerNotes,
    String? adminReply,
    Map<String, dynamic>? details,
    List<Map<String, dynamic>>? attachments,
    bool? isArchived,
  }) => OrderModel(
    id: id ?? this.id,
    orderReference: orderReference ?? this.orderReference,
    userId: userId ?? this.userId,
    userName: userName ?? this.userName,
    items: items ?? this.items,
    totalPrice: totalPrice ?? this.totalPrice,
    location: location ?? this.location,
    status: status ?? this.status,
    orderType: orderType ?? this.orderType,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
    customerNotes: customerNotes ?? this.customerNotes,
    adminReply: adminReply ?? this.adminReply,
    details: details ?? this.details,
    attachments: attachments ?? this.attachments,
    isArchived: isArchived ?? this.isArchived,
  );

  // ✅ v2.0 — عرض مرجع الطلب (order_code إن وُجد، وإلا #id)
  String get displayReference =>
      orderReference.isNotEmpty ? orderReference : '#$id';

  // ✅ v2.0 — هل يوجد order_code حقيقي؟
  bool get hasOrderCode => orderReference.isNotEmpty;

  String get statusLabel => status;
  bool get canCancel => status == 'pending';
  bool get canEdit => status == 'pending' && !isArchived;
  bool get isCancelled => status == 'cancelled';
  bool get isDelivered => status == 'delivered';
  bool get isPending => status == 'pending';
  bool get isProcessing => status == 'processing';
}
