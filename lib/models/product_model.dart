// lib/models/product_model.dart

class ProductModel {
  final int id;
  final String name;
  final String description;
  final double price;
  final String imageUrl;
  final String category;
  final int stock;
  final bool isFeatured;
  final String createdAt;
  final String companyCode;

  // ✅ جديد — قائمة الصور الرئيسية للـ Carousel
  final List<String> mainImages;

  ProductModel({
    required this.id,
    required this.name,
    required this.description,
    required this.price,
    required this.imageUrl,
    required this.category,
    required this.stock,
    required this.isFeatured,
    this.createdAt = '',
    this.companyCode = '',
    this.mainImages = const [],
  });

  bool get inStock => stock > 0;

  // ✅ هل توجد أكثر من صورة رئيسية (لتفعيل Carousel)
  bool get hasMultipleImages => mainImages.length > 1;

  // ✅ الصورة الأولى أو imageUrl كـ fallback
  String get primaryImage {
    if (mainImages.isNotEmpty) return mainImages.first;
    return imageUrl;
  }

  factory ProductModel.fromJson(Map<String, dynamic> j) {
    // ───── الصورة الرئيسية المفردة ─────
    final singleImage = j['image_url']?.toString() ?? '';

    // ───── قائمة الصور الرئيسية ─────
    List<String> mains = [];

    final rawMains = j['main_images'];
    if (rawMains is List) {
      mains = rawMains
          .map((e) => e?.toString() ?? '')
          .where((e) => e.isNotEmpty)
          .toList();
    }

    // Fallback: imageUrl إن لم تُرسل قائمة
    if (mains.isEmpty && singleImage.isNotEmpty) {
      mains = [singleImage];
    }

    return ProductModel(
      id: _parseInt(j['id']) ?? 0,
      name: j['name']?.toString() ?? '',
      description: j['description']?.toString() ?? '',
      price: _parseDouble(j['price']),
      imageUrl: singleImage,
      category: j['category']?.toString() ?? '',
      stock: _parseInt(j['stock']) ?? 0,
      isFeatured: j['is_featured'] == true || j['is_featured'] == 1,
      createdAt: j['created_at']?.toString() ?? '',
      companyCode: j['company_code']?.toString() ?? '',
      mainImages: mains,
    );
  }

  ProductModel copyWith({
    int? id,
    String? name,
    String? description,
    double? price,
    String? imageUrl,
    String? category,
    int? stock,
    bool? isFeatured,
    String? createdAt,
    String? companyCode,
    List<String>? mainImages,
  }) {
    return ProductModel(
      id: id ?? this.id,
      name: name ?? this.name,
      description: description ?? this.description,
      price: price ?? this.price,
      imageUrl: imageUrl ?? this.imageUrl,
      category: category ?? this.category,
      stock: stock ?? this.stock,
      isFeatured: isFeatured ?? this.isFeatured,
      createdAt: createdAt ?? this.createdAt,
      companyCode: companyCode ?? this.companyCode,
      mainImages: mainImages ?? this.mainImages,
    );
  }

  // ───── Parsing helpers ─────
  static int? _parseInt(dynamic v) {
    if (v == null) return null;
    if (v is int) return v;
    if (v is num) return v.toInt();
    return int.tryParse(v.toString());
  }

  static double _parseDouble(dynamic v) {
    if (v == null) return 0.0;
    if (v is num) return v.toDouble();
    return double.tryParse(v.toString()) ?? 0.0;
  }

  @override
  String toString() =>
      'ProductModel(id: $id, name: $name, price: $price, mains: ${mainImages.length})';
}