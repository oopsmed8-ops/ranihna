import '../core/api_client.dart';
import '../core/constants.dart';
import '../core/session_manager.dart';
import '../models/product_model.dart';

class WishlistService {
  static String _buildImageUrl(String url) {
    if (url.isEmpty) return '';
    if (url.startsWith('http://') || url.startsWith('https://')) return url;
    if (AppConstants.serverUrl.isEmpty) return url;
    final clean = url.startsWith('/') ? url : '/$url';
    return '${AppConstants.serverUrl}$clean';
  }

  // ============ Fetch Wishlist ============
  static Future<List<ProductModel>> fetchWishlist() async {
    final u = await SessionManager.getUser();
    if (u == null) return [];

    final res = await ApiClient.get(
      AppConstants.full('/api/wishlist/${u['id']}'),
    );

    if (res['success'] != true) return [];

    return ((res['wishlist'] as List?) ?? []).map((e) {
      final m = Map<String, dynamic>.from(e as Map);
      m['image_url'] = _buildImageUrl(m['image_url']?.toString() ?? '');
      // الـ API يعيد بيانات المنتج داخل نفس الكائن
      return ProductModel.fromJson(m);
    }).toList();
  }

  // ============ Add ============
  static Future<Map<String, dynamic>> add(int productId) async {
    final u = await SessionManager.getUser();
    if (u == null) {
      return {'success': false, 'message': 'يجب تسجيل الدخول'};
    }

    return ApiClient.post(
      AppConstants.full('/api/wishlist/add'),
      {
        'user_id': u['id'],
        'product_id': productId,
      },
    );
  }

  // ============ Remove ============
  static Future<Map<String, dynamic>> remove(int productId) async {
    final u = await SessionManager.getUser();
    if (u == null) {
      return {'success': false, 'message': 'يجب تسجيل الدخول'};
    }

    return ApiClient.post(
      AppConstants.full('/api/wishlist/remove'),
      {
        'user_id': u['id'],
        'product_id': productId,
      },
    );
  }

  // ============ Check ============
  static Future<bool> isInWishlist(int productId) async {
    final u = await SessionManager.getUser();
    if (u == null) return false;

    final res = await ApiClient.get(
      AppConstants.full('/api/wishlist/check/${u['id']}/$productId'),
    );

    if (res['success'] != true) return false;
    return res['is_in_wishlist'] == true;
  }

  // ============ All IDs (لتحميل دفعة واحدة) ============
  static Future<Set<int>> fetchWishlistIds() async {
    final list = await fetchWishlist();
    return list.map((p) => p.id).toSet();
  }
}