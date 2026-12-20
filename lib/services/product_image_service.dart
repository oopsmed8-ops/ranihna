import '../core/api_client.dart';
import '../core/constants.dart';
import '../models/product_image_model.dart';

class ProductImageService {
  static Map<String, String> get _adminHeaders => <String, String>{};

  static String buildUrl(String url) {
    if (url.isEmpty) return '';
    if (url.startsWith('http://') || url.startsWith('https://')) return url;
    if (AppConstants.serverUrl.isEmpty) return url;
    final clean = url.startsWith('/') ? url : '/$url';
    return '${AppConstants.serverUrl}$clean';
  }

  // ============================================================
  // جلب صور منتج (رئيسية + ثانوية)
  // ============================================================
  static Future<Map<String, List<ProductImageModel>>> fetchImages(
    int productId, {
    bool randomize = false,
  }) async {
    try {
      final q = randomize ? '?randomize=true' : '';
      final res = await ApiClient.get(
        AppConstants.full('/api/products/$productId/images$q'),
      );

      if (res['success'] != true) {
        return {'main': [], 'secondary': []};
      }

      final mainList = ((res['main'] as List?) ?? [])
          .map((e) => ProductImageModel.fromJson(
                _fixUrls(Map<String, dynamic>.from(e as Map)),
              ))
          .toList();

      final secondaryList = ((res['secondary'] as List?) ?? [])
          .map((e) => ProductImageModel.fromJson(
                _fixUrls(Map<String, dynamic>.from(e as Map)),
              ))
          .toList();

      return {'main': mainList, 'secondary': secondaryList};
    } catch (_) {
      return {'main': [], 'secondary': []};
    }
  }

  static Map<String, dynamic> _fixUrls(Map<String, dynamic> m) {
    final url = m['file_url']?.toString() ?? '';
    if (url.isNotEmpty && !url.startsWith('http')) {
      m['file_url'] = buildUrl(url);
    }
    return m;
  }

  // ============================================================
  // إضافة صورة (أدمن)
  // ============================================================
  static Future<Map<String, dynamic>> addImage({
    required int productId,
    required String fileUrl,
    bool isMain = true,
    int? displayOrder,
  }) {
    return ApiClient.post(
      AppConstants.full('/api/products/images/add'),
      {
        'product_id': productId,
        'file_url': fileUrl,
        'is_main': isMain ? 1 : 0,
        if (displayOrder != null) 'display_order': displayOrder,
      },
      extraHeaders: _adminHeaders,
    );
  }

  // ============================================================
  // حذف صورة (أدمن)
  // ============================================================
  static Future<Map<String, dynamic>> deleteImage(int imageId) {
    return ApiClient.post(
      AppConstants.full('/api/products/images/$imageId/delete'),
      {},
      extraHeaders: _adminHeaders,
    );
  }

  // ============================================================
  // تبديل رئيسية ↔ ثانوية
  // ============================================================
  static Future<Map<String, dynamic>> toggleMain(int imageId) {
    return ApiClient.post(
      AppConstants.full('/api/products/images/$imageId/toggle-main'),
      {},
      extraHeaders: _adminHeaders,
    );
  }

  // ============================================================
  // تعيين الصور الرئيسية (دفعة واحدة)
  // ============================================================
  static Future<Map<String, dynamic>> setMainImages({
    required int productId,
    required List<int> imageIds,
  }) {
    return ApiClient.post(
      AppConstants.full('/api/products/images/set-main'),
      {
        'product_id': productId,
        'image_ids': imageIds,
      },
      extraHeaders: _adminHeaders,
    );
  }

  // ============================================================
  // إحصائيات الصور (لحد الأقصى)
  // ============================================================
  static Future<Map<String, dynamic>> fetchStats(int productId) async {
    final res = await ApiClient.get(
      AppConstants.full('/api/products/$productId/images/stats'),
      extraHeaders: _adminHeaders,
    );
    if (res['success'] != true) return {};
    return (res['stats'] as Map?)?.cast<String, dynamic>() ?? {};
  }
}