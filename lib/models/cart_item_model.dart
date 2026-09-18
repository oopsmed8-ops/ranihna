class CartItemModel {
  final int id; // cart.id (للتحديث والحذف)
  final int productId;
  final int quantity;
  final String name;
  final double price;
  final String imageUrl;
  final int stock;
  final String category;

  CartItemModel({
    required this.id,
    required this.productId,
    required this.quantity,
    required this.name,
    required this.price,
    required this.imageUrl,
    required this.stock,
    required this.category,
  });

  /// السعر الإجمالي لهذا العنصر
  double get lineTotal => price * quantity;

  /// هل الكمية تتجاوز المخزون؟
  bool get exceedsStock => quantity > stock;

  factory CartItemModel.fromJson(Map<String, dynamic> j) => CartItemModel(
        id: j['id'] ?? 0,
        productId: j['product_id'] ?? 0,
        quantity: j['quantity'] ?? 1,
        name: j['name'] ?? '',
        price: (j['price'] is num) ? (j['price'] as num).toDouble() : 0.0,
        imageUrl: j['image_url'] ?? '',
        stock: j['stock'] ?? 0,
        category: j['category'] ?? '',
      );

  /// يحوّل العنصر إلى Map لاستخدامه في إنشاء الطلب
  Map<String, dynamic> toOrderItem() => {
        'id': productId,
        'name': name,
        'price': price,
        'qty': quantity,
        'total': lineTotal,
      };
}