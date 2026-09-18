class HomeSectionModel {
  final int id;
  final String title;
  final String icon;
  final int displayOrder;
  final bool isActive;
  final int maxProducts;

  HomeSectionModel({
    required this.id,
    required this.title,
    required this.icon,
    required this.displayOrder,
    required this.isActive,
    required this.maxProducts,
  });

  factory HomeSectionModel.fromJson(Map<String, dynamic> j) => HomeSectionModel(
        id: j['id'] ?? 0,
        title: j['title'] ?? '',
        icon: j['icon'] ?? '📂',
        displayOrder: j['display_order'] ?? 0,
        isActive: j['is_active'] == true || j['is_active'] == 1,
        maxProducts: j['max_products'] ?? 10,
      );
}