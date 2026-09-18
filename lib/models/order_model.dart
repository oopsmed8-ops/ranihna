class OrderModel {
  final int id;
  final int userId;
  final String userName;
  final String items; // JSON string
  final double totalPrice;
  final String location;
  final String status;
  final String orderType;
  final String createdAt;
  final String? updatedAt;

  OrderModel({
    required this.id,
    required this.userId,
    required this.userName,
    required this.items,
    required this.totalPrice,
    required this.location,
    required this.status,
    required this.orderType,
    required this.createdAt,
    this.updatedAt,
  });

  // ============================================================
  // From JSON
  // ============================================================
  factory OrderModel.fromJson(Map<String, dynamic> j) => OrderModel(
        id: j['id'] ?? 0,
        userId: j['user_id'] ?? 0,
        userName: j['user_name'] ?? '',
        items: j['items']?.toString() ?? '',
        totalPrice:
            (j['total_price'] is num) ? (j['total_price'] as num).toDouble() : 0.0,
        location: j['location']?.toString() ?? '',
        status: j['status']?.toString() ?? 'pending',
        orderType: j['order_type']?.toString() ?? 'product',
        createdAt: j['created_at']?.toString() ?? '',
        updatedAt: j['updated_at']?.toString(),
      );

  // ============================================================
  // ✅ CopyWith (جديد)
  // ============================================================
  OrderModel copyWith({
    int? id,
    int? userId,
    String? userName,
    String? items,
    double? totalPrice,
    String? location,
    String? status,
    String? orderType,
    String? createdAt,
    String? updatedAt,
  }) {
    return OrderModel(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      userName: userName ?? this.userName,
      items: items ?? this.items,
      totalPrice: totalPrice ?? this.totalPrice,
      location: location ?? this.location,
      status: status ?? this.status,
      orderType: orderType ?? this.orderType,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  // ============================================================
  // Status Label (بالعربية)
  // ============================================================
  String get statusLabel {
    switch (status) {
      case 'pending':
        return '⏳ قيد الانتظار';
      case 'confirmed':
        return '✅ مؤكد';
      case 'processing':
        return '🔧 قيد المعالجة';
      case 'delivered':
        return '📦 تم التسليم';
      case 'cancelled':
        return '❌ ملغي';
      default:
        return status;
    }
  }

  // ============================================================
  // Helpers (اختيارية — مفيدة)
  // ============================================================
  bool get canCancel => status != 'cancelled' && status != 'delivered';

  bool get isCancelled => status == 'cancelled';
  bool get isDelivered => status == 'delivered';
  bool get isPending => status == 'pending';
  bool get isProcessing => status == 'processing';

  @override
  String toString() =>
      'OrderModel(id: $id, status: $status, total: $totalPrice)';
}