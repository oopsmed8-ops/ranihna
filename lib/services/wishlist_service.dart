// lib/services/wishlist_service.dart
// ✅ v3.0 — مبسّط: الباكند يُرجع stock الحقيقي مباشرة
//           لا حاجة لجلب كل منتج من /api/products/<id>

import '../core/api_client.dart';
import '../core/constants.dart';
import '../core/session_manager.dart';
import '../models/product_model.dart';

class WishlistService {
  // ═══════════════════════════════════════════════════════════════
  // Cache محلي للـ IDs (للاستخدام السريع)
  // ═══════════════════════════════════════════════════════════════
  static Set<int>? _cachedIds;
  static DateTime? _cacheTime;
  static const _cacheTtl = Duration(seconds: 60);

  // ============================================================
  // Helpers
  // ============================================================
  static String _buildImageUrl(String url) {
    if (url.isEmpty) return '';
    if (url.startsWith('http://') || url.startsWith('https://')) return url;
    if (AppConstants.serverUrl.isEmpty) return url;
    final clean = url.startsWith('/') ? url : '/$url';
    return '${AppConstants.serverUrl}$clean';
  }

  // ============================================================
  // Fetch Wishlist — استعلام واحد فقط (بعد تحديث الباكند)
  // ============================================================
  static Future<List<ProductModel>> fetchWishlist() async {
    final u = await SessionManager.getUser();
    if (u == null) return [];

    final res = await ApiClient.get(
      AppConstants.full('/api/wishlist/${u['id']}'),
    );

    if (res['success'] != true) return [];

    final raw = (res['wishlist'] as List?) ?? [];
    final products = <ProductModel>[];

    for (final e in raw) {
      try {
        final m = Map<String, dynamic>.from(e as Map);

        // ✅ معالجة image_url
        m['image_url'] = _buildImageUrl(m['image_url']?.toString() ?? '');

        // ✅ معالجة main_images
        final rawMains = m['main_images'];
        if (rawMains is List) {
          m['main_images'] = rawMains
              .map((x) => _buildImageUrl(x?.toString() ?? ''))
              .where((x) => x.isNotEmpty)
              .toList();
        }

        // ✅ الباكند يُرجع stock الحقيقي — لا حاجة لجلب إضافي
        final product = ProductModel.fromJson(m);
        products.add(product);
      } catch (_) {
        // تجاهل المنتجات التالفة
      }
    }

    // ✅ تحديث الـ cache
    _cachedIds = products.map((p) => p.id).toSet();
    _cacheTime = DateTime.now();

    return products;
  }

  // ============================================================
  // Add
  // ============================================================
  static Future<Map<String, dynamic>> add(int productId) async {
    final u = await SessionManager.getUser();
    if (u == null) {
      return {'success': false, 'message': 'يجب تسجيل الدخول'};
    }

    final res = await ApiClient.post(AppConstants.full('/api/wishlist/add'), {
      'user_id': u['id'],
      'product_id': productId,
    });

    // ✅ تحديث cache فوراً عند النجاح
    if (res['success'] == true) {
      _cachedIds ??= {};
      _cachedIds!.add(productId);
      _cacheTime = DateTime.now();
    }

    return res;
  }

  // ============================================================
  // Remove
  // ============================================================
  static Future<Map<String, dynamic>> remove(int productId) async {
    final u = await SessionManager.getUser();
    if (u == null) {
      return {'success': false, 'message': 'يجب تسجيل الدخول'};
    }

    final res = await ApiClient.post(
      AppConstants.full('/api/wishlist/remove'),
      {'user_id': u['id'], 'product_id': productId},
    );

    // ✅ حذف من cache عند النجاح
    if (res['success'] == true) {
      _cachedIds?.remove(productId);
      _cacheTime = DateTime.now();
    }

    return res;
  }

  // ============================================================
  // Check
  // ============================================================
  static Future<bool> isInWishlist(int productId) async {
    final u = await SessionManager.getUser();
    if (u == null) return false;

    final res = await ApiClient.get(
      AppConstants.full('/api/wishlist/check/${u['id']}/$productId'),
    );

    if (res['success'] != true) return false;
    return res['is_in_wishlist'] == true;
  }

  // ============================================================
  // Fetch IDs (مع cache داخلي 60 ثانية)
  // ============================================================
  static Future<Set<int>> fetchWishlistIds({bool forceRefresh = false}) async {
    // ✅ من الـ cache
    if (!forceRefresh &&
        _cachedIds != null &&
        _cacheTime != null &&
        DateTime.now().difference(_cacheTime!) < _cacheTtl) {
      return Set.from(_cachedIds!);
    }

    // ✅ من السيرفر
    final list = await fetchWishlist();
    final ids = list.map((p) => p.id).toSet();

    _cachedIds = ids;
    _cacheTime = DateTime.now();

    return ids;
  }

  // ============================================================
  // Clear cache (يُستدعى عند logout)
  // ============================================================
  static void clearCache() {
    _cachedIds = null;
    _cacheTime = null;
  }
}
