import '../core/api_client.dart';
import '../core/constants.dart';
import '../models/ad_model.dart';
import '../models/product_model.dart';

class HomeService {
  // ============================================================
  // Helpers
  // ============================================================

  /// يبني الرابط الكامل للصورة (يعالج النسبي والمطلق)
  static String buildImageUrl(String url) {
    if (url.isEmpty) return '';
    if (url.startsWith('http://') || url.startsWith('https://')) return url;
    if (AppConstants.serverUrl.isEmpty) return url;
    final clean = url.startsWith('/') ? url : '/$url';
    return '${AppConstants.serverUrl}$clean';
  }

  // ============================================================
  // Ads
  // ============================================================

  /// جلب الإعلانات النشطة فقط (للعرض في الرئيسية)
  static Future<List<AdModel>> fetchAds() async {
    final res = await ApiClient.get(
      AppConstants.full('/api/ads/active'),
    );

    if (res['success'] != true) return [];

    final list = (res['ads'] as List?) ?? [];
    return list.map((e) {
      final m = Map<String, dynamic>.from(e as Map);
      m['image_url'] = buildImageUrl(m['image_url']?.toString() ?? '');
      return AdModel.fromJson(m);
    }).toList();
  }

  /// جلب كل الإعلانات (للاستخدام الإداري إن لزم)
  static Future<List<AdModel>> fetchAllAds() async {
    final res = await ApiClient.get(
      AppConstants.full('/api/ads'),
    );

    if (res['success'] != true) return [];

    final list = (res['ads'] as List?) ?? [];
    return list.map((e) {
      final m = Map<String, dynamic>.from(e as Map);
      m['image_url'] = buildImageUrl(m['image_url']?.toString() ?? '');
      return AdModel.fromJson(m);
    }).toList();
  }

  // ============================================================
  // ✅ تتبع الإعلانات (تحليلات)
  // ============================================================

  /// تسجيل نقرة على الإعلان (صامت — لا يُزعج المستخدم عند الفشل)
  static Future<void> registerAdClick(int adId) async {
    if (adId <= 0) return;
    if (AppConstants.serverUrl.isEmpty) return;
    try {
      await ApiClient.post(
        AppConstants.full('/api/ads/click/$adId'),
        {},
      );
    } catch (_) {
      // صامت
    }
  }

  /// تسجيل مشاهدة الإعلان
  static Future<void> registerAdView(int adId) async {
    if (adId <= 0) return;
    if (AppConstants.serverUrl.isEmpty) return;
    try {
      await ApiClient.post(
        AppConstants.full('/api/ads/view/$adId'),
        {},
      );
    } catch (_) {
      // صامت
    }
  }

  // ============================================================
  // Products
  // ============================================================

  /// المنتجات المميزة فقط (للصف الأفقي في الرئيسية)
  static Future<List<ProductModel>> fetchFeaturedProducts() async {
    final res = await ApiClient.get(
      AppConstants.full('/api/products/featured'),
    );

    if (res['success'] != true) return [];

    final list = (res['products'] as List?) ?? [];
    return list.map((e) {
      final m = Map<String, dynamic>.from(e as Map);
      m['image_url'] = buildImageUrl(m['image_url']?.toString() ?? '');
      return ProductModel.fromJson(m);
    }).toList();
  }

  /// كل المنتجات (احتياط للاستخدام العام)
  static Future<List<ProductModel>> fetchAllProducts() async {
    final res = await ApiClient.get(
      AppConstants.full('/api/products'),
    );

    if (res['success'] != true) return [];

    final list = (res['products'] as List?) ?? [];
    return list.map((e) {
      final m = Map<String, dynamic>.from(e as Map);
      m['image_url'] = buildImageUrl(m['image_url']?.toString() ?? '');
      return ProductModel.fromJson(m);
    }).toList();
  }

  // ============================================================
  // Sections
  // ============================================================

  /// جلب جميع الأقسام النشطة
  static Future<List<Map<String, dynamic>>> fetchActiveSections() async {
    final res = await ApiClient.get(
      AppConstants.full(AppConstants.epSectionsActive),
    );
    if (res['success'] != true) return [];
    return ((res['sections'] as List?) ?? [])
        .map((e) => Map<String, dynamic>.from(e as Map))
        .toList();
  }

  /// جلب منتجات قسم معين
  static Future<List<ProductModel>> fetchSectionProducts(int sectionId) async {
    final res = await ApiClient.get(
      AppConstants.full('/api/home/sections/$sectionId/products'),
    );

    if (res['success'] != true) return [];

    final list = (res['products'] as List?) ?? [];
    return list.map((e) {
      final m = Map<String, dynamic>.from(e as Map);
      m['image_url'] = buildImageUrl(m['image_url']?.toString() ?? '');
      return ProductModel.fromJson(m);
    }).toList();
  }
}