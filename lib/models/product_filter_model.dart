class ProductFilterModel {
  final int id;
  final String key;
  final String label;
  final String icon;
  final String sortType;
  final bool isActive;
  final int displayOrder;
  final String createdAt;

  ProductFilterModel({
    required this.id,
    required this.key,
    required this.label,
    required this.icon,
    required this.sortType,
    required this.isActive,
    required this.displayOrder,
    required this.createdAt,
  });

  factory ProductFilterModel.fromJson(Map<String, dynamic> j) {
    return ProductFilterModel(
      id: _parseInt(j['id']) ?? 0,
      key: j['key']?.toString() ?? '',
      label: j['label']?.toString() ?? '',
      icon: j['icon']?.toString() ?? '📦',
      sortType: j['sort_type']?.toString() ?? 'newest',
      isActive: j['is_active'] == 1 || j['is_active'] == true,
      displayOrder: _parseInt(j['display_order']) ?? 0,
      createdAt: j['created_at']?.toString() ?? '',
    );
  }

  ProductFilterModel copyWith({
    int? id,
    String? key,
    String? label,
    String? icon,
    String? sortType,
    bool? isActive,
    int? displayOrder,
    String? createdAt,
  }) {
    return ProductFilterModel(
      id: id ?? this.id,
      key: key ?? this.key,
      label: label ?? this.label,
      icon: icon ?? this.icon,
      sortType: sortType ?? this.sortType,
      isActive: isActive ?? this.isActive,
      displayOrder: displayOrder ?? this.displayOrder,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  static int? _parseInt(dynamic v) {
    if (v == null) return null;
    if (v is int) return v;
    if (v is num) return v.toInt();
    return int.tryParse(v.toString());
  }

  /// ✅ القائمة الكاملة لأنواع الفرز المتاحة
  static const Map<String, String> sortTypeLabels = {
    'featured': '⭐ المميزة أولاً',
    'cheapest': '💰 الأرخص',
    'expensive': '💎 الأغلى',
    'newest': '🆕 الأحدث',
    'oldest': '📜 الأقدم',
    'name_asc': '🔤 أبجدي (أ-ي)',
    'name_desc': '🔤 أبجدي (ي-أ)',
    'stock_desc': '📊 الأكثر مخزوناً',
    'stock_asc': '📉 الأقل مخزوناً',
    'default': '📦 الافتراضي',
  };

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ProductFilterModel && id == other.id;

  @override
  int get hashCode => id.hashCode;
}