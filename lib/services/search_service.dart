import '../models/product_model.dart';
import 'store_service.dart';

class SearchFilters {
  final String? category; // null = الكل
  final bool featuredOnly;
  final double? minPrice;
  final double? maxPrice;
  final bool inStockOnly;

  const SearchFilters({
    this.category,
    this.featuredOnly = false,
    this.minPrice,
    this.maxPrice,
    this.inStockOnly = false,
  });

  SearchFilters copyWith({
    String? category,
    bool? featuredOnly,
    double? minPrice,
    double? maxPrice,
    bool? inStockOnly,
    bool clearCategory = false,
    bool clearMinPrice = false,
    bool clearMaxPrice = false,
  }) {
    return SearchFilters(
      category: clearCategory ? null : (category ?? this.category),
      featuredOnly: featuredOnly ?? this.featuredOnly,
      minPrice: clearMinPrice ? null : (minPrice ?? this.minPrice),
      maxPrice: clearMaxPrice ? null : (maxPrice ?? this.maxPrice),
      inStockOnly: inStockOnly ?? this.inStockOnly,
    );
  }

  bool get hasActiveFilters =>
      category != null ||
      featuredOnly ||
      minPrice != null ||
      maxPrice != null ||
      inStockOnly;

  int get activeCount {
    int count = 0;
    if (category != null) count++;
    if (featuredOnly) count++;
    if (minPrice != null || maxPrice != null) count++;
    if (inStockOnly) count++;
    return count;
  }
}

class SearchService {
  static List<ProductModel> _cache = [];
  static DateTime? _cacheTime;

  /// جلب كل المنتجات للبحث (مع cache لمدة دقيقة)
  static Future<List<ProductModel>> _getAll() async {
    if (_cache.isNotEmpty &&
        _cacheTime != null &&
        DateTime.now().difference(_cacheTime!).inMinutes < 1) {
      return _cache;
    }

    _cache = await StoreService.fetchAllProducts();
    _cacheTime = DateTime.now();
    return _cache;
  }

  static void clearCache() {
    _cache = [];
    _cacheTime = null;
  }

  /// البحث
  static Future<List<ProductModel>> search(
    String query, {
    SearchFilters filters = const SearchFilters(),
  }) async {
    final all = await _getAll();

    var results = all;

    // نص البحث
    if (query.trim().isNotEmpty) {
      final q = query.toLowerCase().trim();
      results = results.where((p) {
        return p.name.toLowerCase().contains(q) ||
            p.description.toLowerCase().contains(q) ||
            p.category.toLowerCase().contains(q);
      }).toList();
    }

    // الفلاتر
    if (filters.category != null) {
      results = results
          .where((p) => p.category == filters.category)
          .toList();
    }
    if (filters.featuredOnly) {
      results = results.where((p) => p.isFeatured).toList();
    }
    if (filters.minPrice != null) {
      results = results.where((p) => p.price >= filters.minPrice!).toList();
    }
    if (filters.maxPrice != null) {
      results = results.where((p) => p.price <= filters.maxPrice!).toList();
    }
    if (filters.inStockOnly) {
      results = results.where((p) => p.inStock).toList();
    }

    return results;
  }

  /// اقتراحات فورية (بناءً على الأسماء)
  static Future<List<String>> suggestions(String prefix) async {
    if (prefix.trim().isEmpty) return [];
    final q = prefix.toLowerCase().trim();
    final all = await _getAll();
    final matches = <String>{};
    for (final p in all) {
      if (p.name.toLowerCase().contains(q)) {
        matches.add(p.name);
      }
      if (matches.length >= 6) break;
    }
    return matches.toList();
  }
}