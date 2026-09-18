class StoreCategory {
  final String key;
  final String label;
  final String icon;
  final String description;

  const StoreCategory({
    required this.key,
    required this.label,
    required this.icon,
    required this.description,
  });
}

const List<StoreCategory> kStoreCategories = [
  StoreCategory(
    key: 'electronics',
    label: 'إلكترونيات',
    icon: '💻',
    description: 'شواحن • هواتف • سماعات • إكسسوارات',
  ),
  StoreCategory(
    key: 'school',
    label: 'أدوات مدرسية',
    icon: '📚',
    description: 'دفاتر • أقلام • حقائب • قرطاسية',
  ),
  StoreCategory(
    key: 'cosmetic',
    label: 'كوسميتيك',
    icon: '🌸',
    description: 'عطور • عناية • مكياج • شعر',
  ),
  // ✅ السوق المختلط
  StoreCategory(
    key: 'mixed',
    label: 'السوق المختلط',
    icon: '🎪',
    description: 'أدوات منزلية • مستلزمات • هدايا • متنوع',
  ),
];

StoreCategory? categoryByKey(String? key) {
  if (key == null || key.isEmpty) return null;
  try {
    return kStoreCategories.firstWhere((c) => c.key == key);
  } catch (_) {
    return null;
  }
}

String categoryLabel(String? key) {
  if (key == null || key.isEmpty) return 'غير مصنّف';
  return categoryByKey(key)?.label ?? key;
}

String categoryIcon(String? key) {
  if (key == null || key.isEmpty) return '📦';
  return categoryByKey(key)?.icon ?? '📦';
}