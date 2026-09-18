import '../core/api_client.dart';
import '../core/constants.dart';
import '../core/session_manager.dart';
import '../models/cart_item_model.dart';

class CartService {
  // ============ Helpers ============
  static String _buildImageUrl(String url) {
    if (url.isEmpty) return '';
    if (url.startsWith('http://') || url.startsWith('https://')) return url;
    if (AppConstants.serverUrl.isEmpty) return url;
    final clean = url.startsWith('/') ? url : '/$url';
    return '${AppConstants.serverUrl}$clean';
  }

  // ============ Fetch Cart ============
  static Future<Map<String, dynamic>> fetchCart() async {
    final u = await SessionManager.getUser();
    if (u == null) {
      return {'success': false, 'cart': [], 'count': 0, 'total': 0.0};
    }

    final res = await ApiClient.get(
      AppConstants.full('/api/cart/${u['id']}'),
    );

    if (res['success'] != true) {
      return {'success': false, 'cart': [], 'count': 0, 'total': 0.0};
    }

    final items = ((res['cart'] as List?) ?? []).map((e) {
      final m = Map<String, dynamic>.from(e as Map);
      m['image_url'] = _buildImageUrl(m['image_url']?.toString() ?? '');
      return CartItemModel.fromJson(m);
    }).toList();

    return {
      'success': true,
      'cart': items,
      'count': res['count'] ?? items.length,
      'total':
          (res['total'] is num) ? (res['total'] as num).toDouble() : 0.0,
    };
  }

  // ============ Add ============
  static Future<Map<String, dynamic>> addToCart({
    required int productId,
    int quantity = 1,
  }) async {
    final u = await SessionManager.getUser();
    if (u == null) {
      return {'success': false, 'message': 'يجب تسجيل الدخول'};
    }

    return ApiClient.post(
      AppConstants.full('/api/cart/add'),
      {
        'user_id': u['id'],
        'product_id': productId,
        'quantity': quantity,
      },
    );
  }

  // ============ Update Quantity ============
  static Future<Map<String, dynamic>> updateQuantity({
    required int cartId,
    required int quantity,
  }) {
    return ApiClient.post(
      AppConstants.full('/api/cart/update/$cartId'),
      {'quantity': quantity},
    );
  }

  // ============ Remove ============
  static Future<Map<String, dynamic>> removeItem(int cartId) {
    return ApiClient.post(
      AppConstants.full('/api/cart/remove/$cartId'),
      {},
    );
  }

  // ============ Clear ============
  static Future<Map<String, dynamic>> clearCart() async {
    final u = await SessionManager.getUser();
    if (u == null) {
      return {'success': false, 'message': 'يجب تسجيل الدخول'};
    }

    return ApiClient.post(
      AppConstants.full('/api/cart/clear'),
      {'user_id': u['id']},
    );
  }

  // ============ Cart Count (لشارة السلة) ============
  static Future<int> fetchCartCount() async {
    final res = await fetchCart();
    if (res['success'] != true) return 0;
    return (res['count'] ?? 0) as int;
  }
}