class RepairServiceModel {
  final int id;
  final String name;
  final String description;
  final String icon;
  final String category;
  final double price;
  final String duration;
  final bool isActive;
  final List<RepairItemModel> items;

  RepairServiceModel({
    required this.id,
    required this.name,
    required this.description,
    required this.icon,
    required this.category,
    required this.price,
    required this.duration,
    required this.isActive,
    required this.items,
  });

  factory RepairServiceModel.fromJson(Map<String, dynamic> j) {
    final rawItems = (j['items'] as List?) ?? [];
    return RepairServiceModel(
      id: j['id'] ?? 0,
      name: j['name'] ?? '',
      description: j['description'] ?? '',
      icon: j['icon'] ?? '🔧',
      category: j['category'] ?? 'general',
      price: (j['price'] is num) ? (j['price'] as num).toDouble() : 0.0,
      duration: j['duration'] ?? '',
      isActive: j['is_active'] == true || j['is_active'] == 1,
      items: rawItems
          .map((e) => RepairItemModel.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }
}

class RepairItemModel {
  final int id;
  final String name;
  final String description;
  final double price;

  RepairItemModel({
    required this.id,
    required this.name,
    required this.description,
    required this.price,
  });

  factory RepairItemModel.fromJson(Map<String, dynamic> j) => RepairItemModel(
        id: j['id'] ?? 0,
        name: j['item_name'] ?? '',
        description: j['item_description'] ?? '',
        price: (j['price'] is num) ? (j['price'] as num).toDouble() : 0.0,
      );
}