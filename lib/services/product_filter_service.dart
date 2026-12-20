import '../core/api_client.dart';
import '../core/constants.dart';
import '../models/product_filter_model.dart';

class ProductFilterService {
  static Map<String, String> get _adminHeaders => <String, String>{};

  // ============================================================
  // Public — الفئات النشطة (للمستخدم)
  // ============================================================
  static Future<List<ProductFilterModel>> fetchActive() async {
    try {
      final res = await ApiClient.get(
        AppConstants.full('/api/product-filters'),
      );
      if (res['success'] != true) return [];
      return ((res['filters'] as List?) ?? [])
          .map((e) => ProductFilterModel.fromJson(
                Map<String, dynamic>.from(e as Map),
              ))
          .toList();
    } catch (_) {
      return [];
    }
  }

  // ============================================================
  // Admin — كل الفئات (نشطة + معطلة)
  // ============================================================
  static Future<List<ProductFilterModel>> fetchAll() async {
    try {
      final res = await ApiClient.get(
        AppConstants.full('/api/product-filters/all'),
        extraHeaders: _adminHeaders,
      );
      if (res['success'] != true) return [];
      return ((res['filters'] as List?) ?? [])
          .map((e) => ProductFilterModel.fromJson(
                Map<String, dynamic>.from(e as Map),
              ))
          .toList();
    } catch (_) {
      return [];
    }
  }

  // ============================================================
  // إضافة
  // ============================================================
  static Future<Map<String, dynamic>> add({
    required String key,
    required String label,
    String icon = '📦',
    required String sortType,
    bool isActive = true,
    int? displayOrder,
  }) {
    return ApiClient.post(
      AppConstants.full('/api/product-filters/add'),
      {
        'key': key,
        'label': label,
        'icon': icon,
        'sort_type': sortType,
        'is_active': isActive ? 1 : 0,
        if (displayOrder != null) 'display_order': displayOrder,
      },
      extraHeaders: _adminHeaders,
    );
  }

  // ============================================================
  // تحديث
  // ============================================================
  static Future<Map<String, dynamic>> update({
    required int id,
    String? key,
    String? label,
    String? icon,
    String? sortType,
    bool? isActive,
    int? displayOrder,
  }) {
    return ApiClient.post(
      AppConstants.full('/api/product-filters/update/$id'),
      {
        if (key != null) 'key': key,
        if (label != null) 'label': label,
        if (icon != null) 'icon': icon,
        if (sortType != null) 'sort_type': sortType,
        if (isActive != null) 'is_active': isActive ? 1 : 0,
        if (displayOrder != null) 'display_order': displayOrder,
      },
      extraHeaders: _adminHeaders,
    );
  }

  // ============================================================
  // تبديل تفعيل/تعطيل
  // ============================================================
  static Future<Map<String, dynamic>> toggle(int id) {
    return ApiClient.post(
      AppConstants.full('/api/product-filters/toggle/$id'),
      {},
      extraHeaders: _adminHeaders,
    );
  }

  // ============================================================
  // حذف
  // ============================================================
  static Future<Map<String, dynamic>> delete(int id) {
    return ApiClient.post(
      AppConstants.full('/api/product-filters/delete/$id'),
      {},
      extraHeaders: _adminHeaders,
    );
  }

  // ============================================================
  // إعادة ترتيب
  // ============================================================
  static Future<Map<String, dynamic>> reorder(List<int> ids) {
    return ApiClient.post(
      AppConstants.full('/api/product-filters/reorder'),
      {'filter_ids': ids},
      extraHeaders: _adminHeaders,
    );
  }
}