class ProductImageModel {
  final int id;
  final int productId;
  final String fileUrl;
  final bool isMain;
  final int displayOrder;
  final String createdAt;

  ProductImageModel({
    required this.id,
    required this.productId,
    required this.fileUrl,
    required this.isMain,
    required this.displayOrder,
    required this.createdAt,
  });

  factory ProductImageModel.fromJson(Map<String, dynamic> j) {
    return ProductImageModel(
      id: _parseInt(j['id']) ?? 0,
      productId: _parseInt(j['product_id']) ?? 0,
      fileUrl: j['file_url']?.toString() ?? '',
      isMain: j['is_main'] == 1 || j['is_main'] == true,
      displayOrder: _parseInt(j['display_order']) ?? 0,
      createdAt: j['created_at']?.toString() ?? '',
    );
  }

  ProductImageModel copyWith({
    int? id,
    int? productId,
    String? fileUrl,
    bool? isMain,
    int? displayOrder,
    String? createdAt,
  }) {
    return ProductImageModel(
      id: id ?? this.id,
      productId: productId ?? this.productId,
      fileUrl: fileUrl ?? this.fileUrl,
      isMain: isMain ?? this.isMain,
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

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ProductImageModel && id == other.id;

  @override
  int get hashCode => id.hashCode;
}