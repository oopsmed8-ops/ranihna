class HomeSectionModel {
  final int id;
  final String title;
  final String icon;
  final int displayOrder;
  final bool isActive;
  final int maxProducts;

  // ✅ الحقول الجديدة
  final String? logoUrl;
  final String? backgroundUrl;
  final String? keywords;
  final String? description;

  HomeSectionModel({
    required this.id,
    required this.title,
    required this.icon,
    required this.displayOrder,
    required this.isActive,
    required this.maxProducts,
    this.logoUrl,
    this.backgroundUrl,
    this.keywords,
    this.description,
  });

  // ✅ قائمة الكلمات المفتاحية (منفصلة بـ , أو |)
  List<String> get keywordsList {
    final raw = keywords?.trim() ?? '';
    if (raw.isEmpty) return const [];
    return raw
        .split(RegExp(r'[,|،]'))
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();
  }

  // ✅ قائمة صور الخلفية (منفصلة بـ , أو |) — لدعم Carousel
  List<String> get backgroundList {
    final raw = backgroundUrl?.trim() ?? '';
    if (raw.isEmpty) return const [];
    return raw
        .split(RegExp(r'[,|]'))
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();
  }

  // ✅ الصورة الأولى فقط للاستخدام السريع
  String? get firstBackground {
    final list = backgroundList;
    return list.isEmpty ? null : list.first;
  }

  // ✅ الوصف مع بديل افتراضي
  String get displayDescription {
    if (description != null && description!.trim().isNotEmpty) {
      return description!.trim();
    }
    return 'تصفّح منتجات هذا المتجر';
  }

  factory HomeSectionModel.fromJson(Map<String, dynamic> j) =>
      HomeSectionModel(
        id: j['id'] ?? 0,
        title: j['title'] ?? '',
        icon: j['icon'] ?? '📂',
        displayOrder: j['display_order'] ?? 0,
        isActive: j['is_active'] == true || j['is_active'] == 1,
        maxProducts: j['max_products'] ?? 10,
        logoUrl: _nullIfEmpty(j['logo_url']),
        backgroundUrl: _nullIfEmpty(j['background_url']),
        keywords: _nullIfEmpty(j['keywords']),
        description: _nullIfEmpty(j['description']),
      );

  static String? _nullIfEmpty(dynamic v) {
    if (v == null) return null;
    final s = v.toString().trim();
    return s.isEmpty ? null : s;
  }
}