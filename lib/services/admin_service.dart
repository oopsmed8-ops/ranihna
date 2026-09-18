import '../core/api_client.dart';
import '../core/constants.dart';
import '../models/company_model.dart';
import '../models/home_section_model.dart';
import '../models/stats_model.dart';

class AdminService {
  static Map<String, String> get _adminHeaders => {
        'Authorization': 'Bearer admin_secret_token',
      };

  /// ✅ حجم الصفحة الافتراضي
  static const int pageSize = 20;

  // ============================================================
  // Stats
  // ============================================================
  static Future<StatsModel?> fetchStats() async {
    final res = await ApiClient.get(
      AppConstants.full(AppConstants.epAnalyticsStats),
    );
    if (res['success'] != true) return null;
    final stats = res['stats'];
    if (stats is! Map) return null;
    return StatsModel.fromJson(Map<String, dynamic>.from(stats));
  }

  // ============================================================
  // Users
  // ============================================================
  static Future<List<Map<String, dynamic>>> fetchUsers() async {
    final res = await ApiClient.get(
      AppConstants.full(AppConstants.epUsers),
      extraHeaders: _adminHeaders,
    );
    if (res['success'] != true) return [];
    return ((res['users'] as List?) ?? [])
        .map((e) => Map<String, dynamic>.from(e as Map))
        .toList();
  }

  static Future<Map<String, dynamic>?> fetchUserById(int id) async {
    final res = await ApiClient.get(
      AppConstants.full('/api/users/$id'),
      extraHeaders: _adminHeaders,
    );
    if (res['success'] != true) return null;
    final u = res['user'];
    if (u is! Map) return null;
    return Map<String, dynamic>.from(u);
  }

  static Future<Map<String, dynamic>> updateUser({
    required int id,
    String? name,
    String? phone,
    String? password,
    String? companyCode,
    String? role,
    bool? isActive,
    bool? isVerified,
  }) {
    return ApiClient.post(
      AppConstants.full('/api/users/update/$id'),
      {
        if (name != null) 'name': name,
        if (phone != null) 'phone': phone,
        if (password != null && password.isNotEmpty) 'password': password,
        if (companyCode != null) 'company_code': companyCode,
        if (role != null) 'role': role,
        if (isActive != null) 'is_active': isActive ? 1 : 0,
        if (isVerified != null) 'is_verified': isVerified ? 1 : 0,
      },
      extraHeaders: _adminHeaders,
    );
  }

  static Future<Map<String, dynamic>> deleteUser(int id) {
    return ApiClient.post(
      AppConstants.full('/api/users/delete/$id'),
      {},
      extraHeaders: _adminHeaders,
    );
  }

  static Future<Map<String, dynamic>> toggleUser(int id) {
    return ApiClient.post(
      AppConstants.full('/api/users/toggle/$id'),
      {},
      extraHeaders: _adminHeaders,
    );
  }

  static Future<Map<String, dynamic>> verifyUser(int id) {
    return ApiClient.post(
      AppConstants.full('/api/users/verify/$id'),
      {},
      extraHeaders: _adminHeaders,
    );
  }

  // ============================================================
  // ✅ Orders — Paginated
  // ============================================================
  static Future<PagedResult> fetchOrdersPaged({
    String? type,
    int limit = pageSize,
    int offset = 0,
  }) async {
    limit = limit.clamp(1, 100);
    offset = offset < 0 ? 0 : offset;

    final params = <String>[];
    if (type != null && type != 'all') params.add('type=$type');
    params.add('limit=$limit');
    params.add('offset=$offset');

    final query = '?${params.join('&')}';

    final res = await ApiClient.get(
      AppConstants.full('/api/orders$query'),
    );

    if (res['success'] != true) {
      return PagedResult.empty(limit: limit, offset: offset);
    }

    final rawItems = (res['items'] ?? res['orders']) as List?;
    final list = (rawItems ?? [])
        .map((e) => Map<String, dynamic>.from(e as Map))
        .toList();

    for (final o in list) {
      final av = o['user_avatar']?.toString() ?? '';
      if (av.isNotEmpty && !av.startsWith('http')) {
        final clean = av.startsWith('/') ? av : '/$av';
        o['user_avatar'] = '${AppConstants.serverUrl}$clean';
      }
    }

    return PagedResult(
      items: list,
      total: _parseInt(res['total']) ?? list.length,
      hasMore: res['has_more'] == true,
      offset: _parseInt(res['offset']) ?? offset,
      limit: _parseInt(res['limit']) ?? limit,
    );
  }

  // ← للتوافق الخلفي
  static Future<List<Map<String, dynamic>>> fetchOrdersByType({
    String? type,
  }) async {
    final result = await fetchOrdersPaged(
      type: type,
      limit: 100,
      offset: 0,
    );
    return result.items;
  }

  static Future<List<Map<String, dynamic>>> fetchOrders() async {
    final res = await ApiClient.get(AppConstants.full(AppConstants.epOrders));
    if (res['success'] != true) return [];
    return ((res['orders'] as List?) ?? [])
        .map((e) => Map<String, dynamic>.from(e as Map))
        .toList();
  }

  static Future<Map<String, dynamic>> updateOrderStatus(
      int orderId, String status) {
    return ApiClient.post(
      AppConstants.full('/api/order/update/$orderId'),
      {'status': status},
      extraHeaders: _adminHeaders,
    );
  }

  static Future<Map<String, dynamic>> deleteOrder(int orderId) async {
    return ApiClient.post(
      AppConstants.full('/api/order/delete/$orderId'),
      {},
      extraHeaders: _adminHeaders,
    );
  }

  static Future<Map<String, dynamic>> bulkDeleteOrders(
      List<int> orderIds) async {
    if (orderIds.isEmpty) {
      return {'success': false, 'message': 'لا توجد طلبات'};
    }

    return ApiClient.post(
      AppConstants.full('/api/orders/bulk-delete'),
      {
        'order_ids': orderIds,
        'is_admin': true,
      },
      extraHeaders: _adminHeaders,
    );
  }

  // ============================================================
  // ✅ Orders Count By Type
  // ============================================================
  static Future<Map<String, int>> fetchOrdersCount() async {
    final res = await ApiClient.get(
      AppConstants.full('/api/orders/stats'),
    );
    if (res['success'] != true) return {};

    final stats = res['stats'];
    if (stats is! Map) return {};

    final byType = stats['by_type'];
    final result = <String, int>{};

    if (byType is Map) {
      byType.forEach((k, v) {
        if (v is int) result[k.toString()] = v;
        if (v is num) result[k.toString()] = v.toInt();
      });
    }

    final total = stats['total'];
    if (total is int) result['all'] = total;
    if (total is num) result['all'] = total.toInt();

    return result;
  }

  // ============================================================
  // Repair
  // ============================================================
  static Future<List<Map<String, dynamic>>> fetchRepairRequests() async {
    final res = await ApiClient.get(
      AppConstants.full(AppConstants.epRepairAll),
      extraHeaders: _adminHeaders,
    );
    if (res['success'] != true) return [];
    return ((res['requests'] as List?) ?? [])
        .map((e) => Map<String, dynamic>.from(e as Map))
        .toList();
  }

  static Future<Map<String, dynamic>> updateRepairStatus(
      int requestId, String status) {
    return ApiClient.post(
      AppConstants.full('/api/repair/update/$requestId'),
      {'status': status},
      extraHeaders: _adminHeaders,
    );
  }

  static Future<Map<String, dynamic>> deleteRepairRequest(
      int requestId) async {
    return ApiClient.post(
      AppConstants.full('/api/repair/delete/$requestId'),
      {},
      extraHeaders: _adminHeaders,
    );
  }

  // ============================================================
  // ✅ Products — Paginated + Search
  // ============================================================
  static Future<PagedResult> fetchProductsPaged({
    String? category,
    String? search,
    int limit = pageSize,
    int offset = 0,
  }) async {
    limit = limit.clamp(1, 100);
    offset = offset < 0 ? 0 : offset;

    final params = <String>[];
    if (category != null && category.isNotEmpty && category != 'all') {
      params.add('category=$category');
    }
    if (search != null && search.isNotEmpty) {
      params.add('search=${Uri.encodeComponent(search)}');
    }
    params.add('limit=$limit');
    params.add('offset=$offset');

    final query = '?${params.join('&')}';

    final res = await ApiClient.get(
      AppConstants.full('/api/products$query'),
    );

    if (res['success'] != true) {
      return PagedResult.empty(limit: limit, offset: offset);
    }

    final rawItems = (res['items'] ?? res['products']) as List?;
    final list = (rawItems ?? [])
        .map((e) => Map<String, dynamic>.from(e as Map))
        .toList();

    // ✅ بناء روابط الصور
    for (final p in list) {
      final img = p['image_url']?.toString() ?? '';
      if (img.isNotEmpty && !img.startsWith('http')) {
        final clean = img.startsWith('/') ? img : '/$img';
        p['image_url'] = '${AppConstants.serverUrl}$clean';
      }
    }

    return PagedResult(
      items: list,
      total: _parseInt(res['total']) ?? list.length,
      hasMore: res['has_more'] == true,
      offset: _parseInt(res['offset']) ?? offset,
      limit: _parseInt(res['limit']) ?? limit,
    );
  }

  // ✅ عدد المنتجات حسب الفئة
  static Future<Map<String, int>> fetchProductsCount() async {
    final res = await ApiClient.get(
      AppConstants.full('/api/products/stats'),
    );
    if (res['success'] != true) return {};

    final stats = res['stats'];
    if (stats is! Map) return {};

    final result = <String, int>{};

    final total = stats['total'];
    if (total is int) result['all'] = total;
    if (total is num) result['all'] = total.toInt();

    final categories = stats['categories'];
    if (categories is List) {
      for (final c in categories) {
        if (c is Map) {
          final key = c['category']?.toString();
          final count = c['count'];
          if (key != null) {
            result[key] = (count is int)
                ? count
                : (count is num ? count.toInt() : 0);
          }
        }
      }
    }

    return result;
  }

  static Future<List<Map<String, dynamic>>> fetchProducts() async {
    final res = await ApiClient.get(AppConstants.full('/api/products'));
    if (res['success'] != true) return [];
    return ((res['products'] as List?) ?? [])
        .map((e) => Map<String, dynamic>.from(e as Map))
        .toList();
  }

  static Future<List<Map<String, dynamic>>> fetchProductsByCategory(
      String category) async {
    final res = await ApiClient.get(
      AppConstants.full('/api/products?category=$category'),
    );
    if (res['success'] != true) return [];
    return ((res['products'] as List?) ?? [])
        .map((e) => Map<String, dynamic>.from(e as Map))
        .toList();
  }

  static Future<Map<String, dynamic>> addProduct({
    required String name,
    required String description,
    required double price,
    required int stock,
    String? imageUrl,
    bool isFeatured = false,
    String? category,
  }) {
    return ApiClient.post(
      AppConstants.full(AppConstants.epProductsAdd),
      {
        'name': name,
        'description': description,
        'price': price,
        'stock': stock,
        if (imageUrl != null && imageUrl.isNotEmpty) 'image_url': imageUrl,
        'is_featured': isFeatured ? 1 : 0,
        if (category != null) 'category': category,
      },
    );
  }

  static Future<Map<String, dynamic>> updateProduct({
    required int id,
    required String name,
    required String description,
    required double price,
    required int stock,
    String? imageUrl,
    bool? isFeatured,
    String? category,
  }) {
    return ApiClient.post(
      AppConstants.full('${AppConstants.epProductsUpdate}/$id'),
      {
        'name': name,
        'description': description,
        'price': price,
        'stock': stock,
        if (imageUrl != null) 'image_url': imageUrl,
        if (isFeatured != null) 'is_featured': isFeatured ? 1 : 0,
        if (category != null) 'category': category,
      },
    );
  }

  static Future<Map<String, dynamic>> deleteProduct(int id) {
    return ApiClient.post(
      AppConstants.full('${AppConstants.epProductsDelete}/$id'),
      {},
    );
  }

  static Future<Map<String, dynamic>> toggleProductFeatured(int id) {
    return ApiClient.post(
      AppConstants.full('${AppConstants.epProductsToggleFeatured}/$id'),
      {},
    );
  }

  // ============================================================
  // Sections
  // ============================================================
  static Future<List<HomeSectionModel>> fetchSections() async {
    final res = await ApiClient.get(
      AppConstants.full(AppConstants.epSections),
    );
    if (res['success'] != true) return [];
    return ((res['sections'] as List?) ?? [])
        .map((e) => HomeSectionModel.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  static Future<Map<String, dynamic>> addSection({
    required String title,
    required String icon,
    int maxProducts = 10,
  }) {
    return ApiClient.post(
      AppConstants.full(AppConstants.epSectionsAdd),
      {'title': title, 'icon': icon, 'max_products': maxProducts},
    );
  }

  static Future<Map<String, dynamic>> updateSection({
    required int id,
    String? title,
    String? icon,
    int? maxProducts,
    bool? isActive,
  }) {
    return ApiClient.post(
      AppConstants.full('${AppConstants.epSectionsUpdate}/$id'),
      {
        if (title != null) 'title': title,
        if (icon != null) 'icon': icon,
        if (maxProducts != null) 'max_products': maxProducts,
        if (isActive != null) 'is_active': isActive ? 1 : 0,
      },
    );
  }

  static Future<Map<String, dynamic>> deleteSection(int id) {
    return ApiClient.post(
      AppConstants.full('${AppConstants.epSectionsDelete}/$id'),
      {},
    );
  }

  static Future<Map<String, dynamic>> reorderSections(List<int> ids) {
    return ApiClient.post(
      AppConstants.full(AppConstants.epSectionsReorder),
      {'section_ids': ids},
    );
  }

  // ============================================================
  // Ads
  // ============================================================
  static Future<List<Map<String, dynamic>>> fetchAds() async {
    final res = await ApiClient.get(AppConstants.full('/api/ads'));
    if (res['success'] != true) return [];
    return ((res['ads'] as List?) ?? [])
        .map((e) => Map<String, dynamic>.from(e as Map))
        .toList();
  }

  static Future<Map<String, dynamic>> addAd({
    required String title,
    required String description,
    String? imageUrl,
    String? linkUrl,
    int priority = 0,
  }) {
    return ApiClient.post(
      AppConstants.full(AppConstants.epAdsAdd),
      {
        'title': title,
        'description': description,
        if (imageUrl != null) 'image_url': imageUrl,
        if (linkUrl != null) 'link_url': linkUrl,
        'priority': priority,
      },
    );
  }

  static Future<Map<String, dynamic>> updateAd({
    required int id,
    required String title,
    required String description,
    String? imageUrl,
    String? linkUrl,
    int? priority,
  }) {
    return ApiClient.post(
      AppConstants.full('${AppConstants.epAdsUpdate}/$id'),
      {
        'title': title,
        'description': description,
        if (imageUrl != null) 'image_url': imageUrl,
        if (linkUrl != null) 'link_url': linkUrl,
        if (priority != null) 'priority': priority,
      },
    );
  }

  static Future<Map<String, dynamic>> toggleAd(int id) {
    return ApiClient.post(
      AppConstants.full('${AppConstants.epAdsToggle}/$id'),
      {},
    );
  }

  static Future<Map<String, dynamic>> deleteAd(int id) {
    return ApiClient.post(
      AppConstants.full('${AppConstants.epAdsDelete}/$id'),
      {},
    );
  }

  // ============================================================
  // Companies
  // ============================================================
  static Future<List<CompanyModel>> fetchCompanies() async {
    final res = await ApiClient.get(
      AppConstants.full(AppConstants.epCompanies),
    );
    if (res['success'] != true) return [];
    return ((res['companies'] as List?) ?? [])
        .map((e) => CompanyModel.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  // ============================================================
  // Helpers
  // ============================================================
  static int? _parseInt(dynamic v) {
    if (v == null) return null;
    if (v is int) return v;
    if (v is num) return v.toInt();
    return int.tryParse(v.toString());
  }
}

// ============================================================
// ✅ PagedResult — عام
// ============================================================
class PagedResult {
  final List<Map<String, dynamic>> items;
  final int total;
  final bool hasMore;
  final int offset;
  final int limit;

  const PagedResult({
    required this.items,
    required this.total,
    required this.hasMore,
    required this.offset,
    required this.limit,
  });

  factory PagedResult.empty({
    int limit = AdminService.pageSize,
    int offset = 0,
  }) {
    return PagedResult(
      items: const [],
      total: 0,
      hasMore: false,
      offset: offset,
      limit: limit,
    );
  }

  bool get isEmpty => items.isEmpty;
  bool get isNotEmpty => items.isNotEmpty;
  int get count => items.length;

  @override
  String toString() =>
      'PagedResult(count: ${items.length}, total: $total, hasMore: $hasMore)';
}