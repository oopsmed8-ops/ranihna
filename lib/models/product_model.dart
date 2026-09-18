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
  });

  bool get inStock => stock > 0;

  factory ProductModel.fromJson(Map<String, dynamic> j) => ProductModel(
        id: j['id'] ?? 0,
        name: j['name'] ?? '',
        description: j['description'] ?? '',
        price: (j['price'] is num) ? (j['price'] as num).toDouble() : 0.0,
        imageUrl: j['image_url'] ?? '',
        category: j['category'] ?? '',
        stock: j['stock'] ?? 0,
        isFeatured: j['is_featured'] == true || j['is_featured'] == 1,
        createdAt: j['created_at']?.toString() ?? '',
        companyCode: j['company_code']?.toString() ?? '',
      );
}