// lib/services/admin_service.dart
// ✅ v2.6 — 4 scopes: current | archived | user_deleted | cancelled
//           + تصحيح fetchProductById + fetchProductsByIds

import 'dart:convert';
import '../core/api_client.dart';
import '../core/constants.dart';
import '../models/company_model.dart';
import '../models/home_section_model.dart';
import '../models/product_model.dart';
import '../models/repair_service_model.dart';
import '../models/stats_model.dart';

class AdminService {
  static Map<String, String> get _adminHeaders => <String, String>{};

  static const int pageSize = 20;

  // ============================================================
  // Stats
  // ============================================================
  static Future<StatsModel?> fetchStats() async {
    final res = await ApiClient.get(
      AppConstants.full(AppConstants.epAnalyticsStats),
      extraHeaders: _adminHeaders,
    );
    if (res['success'] != true) return null;
    final stats = res['stats'];
    if (stats is! Map) return null;
    return StatsModel.fromJson(Map<String, dynamic>.from(stats));
  }

  // ============================================================
  // ✅ v3.0 — Users مع معالجة الصور الكاملة
  // ============================================================
  static Future<List<Map<String, dynamic>>> fetchUsers() async {
    final res = await ApiClient.get(
      AppConstants.full(AppConstants.epUsers),
      extraHeaders: _adminHeaders,
    );
    if (res['success'] != true) return [];

    final list = ((res['users'] as List?) ?? [])
        .map((e) => Map<String, dynamic>.from(e as Map))
        .toList();

    // معالجة الصور
    for (final u in list) {
      final av = u['avatar_url']?.toString() ?? '';
      if (av.isNotEmpty && !av.startsWith('http')) {
        final c = av.startsWith('/') ? av : '/$av';
        u['avatar_url'] = '${AppConstants.serverUrl}$c';
      }
    }

    return list;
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
    return ApiClient.post(AppConstants.full('/api/users/update/$id'), {
      if (name != null) 'name': name,
      if (phone != null) 'phone': phone,
      if (password != null && password.isNotEmpty) 'password': password,
      if (companyCode != null) 'company_code': companyCode,
      if (role != null) 'role': role,
      if (isActive != null) 'is_active': isActive ? 1 : 0,
      if (isVerified != null) 'is_verified': isVerified ? 1 : 0,
    }, extraHeaders: _adminHeaders);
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
  // ✅ v2.6 — Orders Paginated مع 4 scopes
  // ============================================================
  /// [scope]: 'current' | 'archived' | 'user_deleted' | 'cancelled' | 'all'
  static Future<PagedResult> fetchOrdersPaged({
    String? type,
    String? status,
    String? search,
    String scope = 'current',
    int limit = pageSize,
    int offset = 0,
  }) async {
    limit = limit.clamp(1, 100);
    offset = offset < 0 ? 0 : offset;

    final params = <String, String>{
      'limit': '$limit',
      'offset': '$offset',
      'archive': scope, // الباكند يفهمه عبر archive_filter
    };
    if (type != null && type != 'all') params['type'] = type;
    if (status != null && status != 'all') params['status'] = status;
    if (search != null && search.trim().isNotEmpty) {
      params['search'] = search.trim();
    }

    final query = Uri(queryParameters: params).query;
    final res = await ApiClient.get(
      AppConstants.full('/api/orders?$query'),
      extraHeaders: _adminHeaders,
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
        final c = av.startsWith('/') ? av : '/$av';
        o['user_avatar'] = '${AppConstants.serverUrl}$c';
      }
      _fixMediaUrls(o);
      _fixPaymentReceipt(o);
    }

    return PagedResult(
      items: list,
      total: _parseInt(res['total']) ?? list.length,
      hasMore: res['has_more'] == true,
      offset: _parseInt(res['offset']) ?? offset,
      limit: _parseInt(res['limit']) ?? limit,
    );
  }

  static Future<Map<String, dynamic>?> fetchOrderDetails(int orderId) async {
    final res = await ApiClient.get(
      AppConstants.full('/api/orders/$orderId'),
      extraHeaders: _adminHeaders,
    );
    if (res['success'] != true || res['order'] is! Map) return null;

    final o = Map<String, dynamic>.from(res['order']);

    final av = o['user_avatar']?.toString() ?? '';
    if (av.isNotEmpty && !av.startsWith('http')) {
      final c = av.startsWith('/') ? av : '/$av';
      o['user_avatar'] = '${AppConstants.serverUrl}$c';
    }

    _fixMediaUrls(o);
    _fixPaymentReceipt(o);

    return o;
  }

  // ============================================================
  // ARCHIVE
  // ============================================================
  static Future<Map<String, dynamic>> archiveOrder(int orderId) {
    return ApiClient.post(
      AppConstants.full('/api/order/archive/$orderId'),
      {},
      extraHeaders: _adminHeaders,
    );
  }

  static Future<Map<String, dynamic>> unarchiveOrder(int orderId) {
    return ApiClient.post(
      AppConstants.full('/api/order/unarchive/$orderId'),
      {},
      extraHeaders: _adminHeaders,
    );
  }

  static Future<Map<String, dynamic>> archiveRepairRequest(int requestId) {
    return ApiClient.post(
      AppConstants.full('/api/repair/archive/$requestId'),
      {},
      extraHeaders: _adminHeaders,
    );
  }

  static Future<Map<String, dynamic>> unarchiveRepairRequest(int requestId) {
    return ApiClient.post(
      AppConstants.full('/api/repair/unarchive/$requestId'),
      {},
      extraHeaders: _adminHeaders,
    );
  }

  // ============================================================
  // USER-DELETED
  // ============================================================
  static Future<PagedResult> fetchUserDeletedOrders({
    int limit = 50,
    int offset = 0,
  }) async {
    limit = limit.clamp(1, 100);
    offset = offset < 0 ? 0 : offset;

    final res = await ApiClient.get(
      AppConstants.full('/api/orders/user-deleted?limit=$limit&offset=$offset'),
      extraHeaders: _adminHeaders,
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
        final c = av.startsWith('/') ? av : '/$av';
        o['user_avatar'] = '${AppConstants.serverUrl}$c';
      }
      _fixMediaUrls(o);
      _fixPaymentReceipt(o);
    }

    return PagedResult(
      items: list,
      total: _parseInt(res['total']) ?? list.length,
      hasMore: res['has_more'] == true,
      offset: _parseInt(res['offset']) ?? offset,
      limit: _parseInt(res['limit']) ?? limit,
    );
  }

  static Future<Map<String, dynamic>> restoreUserDeletedOrder(int orderId) {
    return ApiClient.post(
      AppConstants.full('/api/order/restore-user-deleted/$orderId'),
      {},
      extraHeaders: _adminHeaders,
    );
  }

  // ============================================================
  // ✅ v2.6 — DELETE (فردي + جماعي)
  // ============================================================
  static Future<Map<String, dynamic>> deleteOrder(int orderId) async {
    return ApiClient.post(AppConstants.full('/api/order/delete/$orderId'), {
      'is_admin': true,
    }, extraHeaders: _adminHeaders);
  }

  static Future<Map<String, dynamic>> deleteRepairRequest(int requestId) async {
    return ApiClient.post(
      AppConstants.full('/api/repair/delete/$requestId'),
      {},
      extraHeaders: _adminHeaders,
    );
  }

  static Future<Map<String, dynamic>> bulkDeleteOrders(
    List<int> orderIds,
  ) async {
    if (orderIds.isEmpty) {
      return {'success': false, 'message': '❌ لا توجد طلبات'};
    }

    return ApiClient.post(AppConstants.full('/api/orders/bulk-delete'), {
      'order_ids': orderIds,
      'is_admin': true,
    }, extraHeaders: _adminHeaders);
  }

  // ============================================================
  // ✅ v2.6 — جلب المنتجات (مُصحّح)
  // ============================================================
  /// جلب منتج واحد بالمعرف — يستخدم endpoint عام بدون admin headers
  static Future<ProductModel?> fetchProductById(int productId) async {
    if (productId <= 0) return null;

    try {
      final res = await ApiClient.get(
        AppConstants.full('/api/products/$productId'),
        // ⚠️ لا admin headers — endpoint عام
      );

      if (res['success'] != true) return null;
      if (res['product'] is! Map) return null;

      final m = Map<String, dynamic>.from(res['product'] as Map);

      // ─── معالجة image_url ───
      final img = m['image_url']?.toString() ?? '';
      if (img.isNotEmpty && !img.startsWith('http')) {
        final c = img.startsWith('/') ? img : '/$img';
        m['image_url'] = '${AppConstants.serverUrl}$c';
      }

      // ─── معالجة main_images ───
      final rawMains = m['main_images'];
      if (rawMains is List) {
        final processed = rawMains
            .map((e) {
              final u = e?.toString() ?? '';
              if (u.isEmpty) return '';
              if (u.startsWith('http')) return u;
              final c = u.startsWith('/') ? u : '/$u';
              return '${AppConstants.serverUrl}$c';
            })
            .where((e) => e.isNotEmpty)
            .toList();
        m['main_images'] = processed;
      }

      // ─── معالجة main_image_url ───
      final mainImg = m['main_image_url']?.toString() ?? '';
      if (mainImg.isNotEmpty && !mainImg.startsWith('http')) {
        final c = mainImg.startsWith('/') ? mainImg : '/$mainImg';
        m['main_image_url'] = '${AppConstants.serverUrl}$c';
      }

      return ProductModel.fromJson(m);
    } catch (e) {
      return null;
    }
  }

  /// جلب عدة منتجات دفعة واحدة
  static Future<Map<int, ProductModel>> fetchProductsByIds(
    List<int> ids,
  ) async {
    if (ids.isEmpty) return {};

    final uniqueIds = ids.toSet().toList();

    final results = await Future.wait(
      uniqueIds.map((id) => fetchProductById(id)),
    );

    final map = <int, ProductModel>{};
    for (int i = 0; i < uniqueIds.length; i++) {
      final p = results[i];
      if (p != null) map[uniqueIds[i]] = p;
    }
    return map;
  }

  // ============================================================
  // Revenue
  // ============================================================
  static Future<Map<String, dynamic>> fetchRevenueTransactions({
    int limit = 500,
  }) async {
    final res = await ApiClient.get(
      AppConstants.full('/api/analytics/revenue-transactions?limit=$limit'),
      extraHeaders: _adminHeaders,
    );
    if (res['success'] != true) {
      return {'transactions': <Map<String, dynamic>>[], 'total_revenue': 0};
    }
    final list = ((res['transactions'] as List?) ?? []).map((e) {
      final o = Map<String, dynamic>.from(e as Map);
      _fixMediaUrls(o);
      return o;
    }).toList();
    return {
      'transactions': list,
      'total_revenue': res['total_revenue'] ?? 0,
      'count': res['count'] ?? list.length,
    };
  }

  static Future<List<Map<String, dynamic>>> fetchOrdersByType({
    String? type,
  }) async {
    final result = await fetchOrdersPaged(type: type, limit: 100, offset: 0);
    return result.items;
  }

  static Future<List<Map<String, dynamic>>> fetchOrders() async {
    final res = await ApiClient.get(
      AppConstants.full(AppConstants.epOrders),
      extraHeaders: _adminHeaders,
    );
    if (res['success'] != true) return [];
    return ((res['orders'] as List?) ?? [])
        .map((e) => Map<String, dynamic>.from(e as Map))
        .toList();
  }

  static Future<Map<String, dynamic>> updateOrderStatus(
    int orderId,
    String status,
  ) {
    return ApiClient.post(AppConstants.full('/api/order/update/$orderId'), {
      'status': status,
    }, extraHeaders: _adminHeaders);
  }

  static Future<Map<String, dynamic>> replyToInstallmentOrder({
    required int orderId,
    required String reply,
  }) {
    return ApiClient.post(AppConstants.full('/api/order/reply/$orderId'), {
      'reply': reply,
    }, extraHeaders: _adminHeaders);
  }

  // ============================================================
  // Orders Count By Type
  // ============================================================
  static Future<Map<String, int>> fetchOrdersCount() async {
    final res = await ApiClient.get(
      AppConstants.full('/api/orders/stats'),
      extraHeaders: _adminHeaders,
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
  // Repair Requests
  // ============================================================
  static Future<List<Map<String, dynamic>>> fetchRepairRequests() async {
    final res = await ApiClient.get(
      AppConstants.full(AppConstants.epRepairAll),
      extraHeaders: _adminHeaders,
    );
    if (res['success'] != true) return [];
    return ((res['requests'] as List?) ?? []).map((e) {
      final m = Map<String, dynamic>.from(e as Map);
      _fixMediaUrls(m);
      return m;
    }).toList();
  }

  static Future<Map<String, dynamic>?> fetchRepairDetails(int requestId) async {
    final res = await ApiClient.get(
      AppConstants.full('/api/repair/request/$requestId'),
      extraHeaders: _adminHeaders,
    );
    if (res['success'] != true || res['request'] is! Map) return null;
    final m = Map<String, dynamic>.from(res['request']);
    _fixMediaUrls(m);
    return m;
  }

  static Future<Map<String, dynamic>> updateRepairStatus(
    int requestId,
    String status,
  ) {
    return ApiClient.post(
      AppConstants.full('/api/repair/update/$requestId'),
      {'status': status},
      extraHeaders: _adminHeaders,
    );
  }

  // ============================================================
  // Payment
  // ============================================================
  static Future<List<Map<String, dynamic>>> fetchPayments({
    String? status,
    int limit = 100,
    int offset = 0,
  }) async {
    final params = <String>[];
    if (status != null && status.isNotEmpty) params.add('status=$status');
    params.add('limit=$limit');
    params.add('offset=$offset');
    final query = params.join('&');

    final res = await ApiClient.get(
      AppConstants.full('/api/payment/all?$query'),
      extraHeaders: _adminHeaders,
    );

    if (res['success'] != true) return [];

    final list = ((res['items'] ?? res['orders']) as List?) ?? [];
    return list.map((e) {
      final m = Map<String, dynamic>.from(e as Map);
      final av = m['user_avatar']?.toString() ?? '';
      if (av.isNotEmpty && !av.startsWith('http')) {
        final clean = av.startsWith('/') ? av : '/$av';
        m['user_avatar'] = '${AppConstants.serverUrl}$clean';
      }
      _fixPaymentReceipt(m);
      return m;
    }).toList();
  }

  static Future<Map<String, dynamic>> updatePaymentStatus({
    required int orderId,
    required String status,
    String? adminNotes,
  }) {
    return ApiClient.post(
      AppConstants.full('/api/payment/update/$orderId'),
      {'status': status, if (adminNotes != null) 'admin_notes': adminNotes},
      extraHeaders: _adminHeaders,
    );
  }

  static Future<Map<String, dynamic>> fetchPaymentStats() async {
    final res = await ApiClient.get(
      AppConstants.full('/api/payment/stats'),
      extraHeaders: _adminHeaders,
    );
    if (res['success'] != true) return {};
    return (res['stats'] as Map?)?.cast<String, dynamic>() ?? {};
  }

  // ============================================================
  // Payment Accounts
  // ============================================================
  static Future<List<Map<String, dynamic>>> fetchPaymentAccounts({
    bool activeOnly = false,
  }) async {
    final endpoint = activeOnly
        ? '/api/payment/accounts'
        : '/api/payment/accounts/all';
    final res = await ApiClient.get(
      AppConstants.full(endpoint),
      extraHeaders: activeOnly ? null : _adminHeaders,
    );
    if (res['success'] != true) return [];

    final list = (res['accounts'] as List?) ?? [];
    return list.map((e) {
      final m = Map<String, dynamic>.from(e as Map);
      final qr = m['qr_image_url']?.toString() ?? '';
      if (qr.isNotEmpty && !qr.startsWith('http')) {
        final clean = qr.startsWith('/') ? qr : '/$qr';
        m['qr_image_url'] = '${AppConstants.serverUrl}$clean';
      }
      return m;
    }).toList();
  }

  static Future<Map<String, dynamic>> addPaymentAccount({
    required String type,
    required String holderName,
    required String accountNumber,
    String? qrImageUrl,
    String? notes,
    int displayOrder = 0,
  }) {
    return ApiClient.post(AppConstants.full('/api/payment/accounts/add'), {
      'type': type,
      'holder_name': holderName,
      'account_number': accountNumber,
      if (qrImageUrl != null) 'qr_image_url': qrImageUrl,
      if (notes != null) 'notes': notes,
      'display_order': displayOrder,
    }, extraHeaders: _adminHeaders);
  }

  static Future<Map<String, dynamic>> updatePaymentAccount({
    required int id,
    String? type,
    String? holderName,
    String? accountNumber,
    String? qrImageUrl,
    String? notes,
    bool? isActive,
    int? displayOrder,
  }) {
    return ApiClient.post(
      AppConstants.full('/api/payment/accounts/update/$id'),
      {
        if (type != null) 'type': type,
        if (holderName != null) 'holder_name': holderName,
        if (accountNumber != null) 'account_number': accountNumber,
        if (qrImageUrl != null) 'qr_image_url': qrImageUrl,
        if (notes != null) 'notes': notes,
        if (isActive != null) 'is_active': isActive ? 1 : 0,
        if (displayOrder != null) 'display_order': displayOrder,
      },
      extraHeaders: _adminHeaders,
    );
  }

  static Future<Map<String, dynamic>> deletePaymentAccount(int id) {
    return ApiClient.post(
      AppConstants.full('/api/payment/accounts/delete/$id'),
      {},
      extraHeaders: _adminHeaders,
    );
  }

  static Future<Map<String, dynamic>> reorderPaymentAccounts(List<int> ids) {
    return ApiClient.post(
      AppConstants.full('/api/payment/accounts/reorder'),
      {'account_ids': ids},
      extraHeaders: _adminHeaders,
    );
  }

  // ============================================================
  // Repair Services
  // ============================================================
  static Future<List<RepairServiceModel>> fetchAllRepairServices() async {
    final res = await ApiClient.get(
      AppConstants.full('/api/repair/services?active=false'),
      extraHeaders: _adminHeaders,
    );
    if (res['success'] != true) return [];
    return ((res['services'] as List?) ?? []).map((e) {
      final m = Map<String, dynamic>.from(e as Map);
      _fixServiceMediaUrls(m);
      return RepairServiceModel.fromJson(m);
    }).toList();
  }

  static Future<RepairServiceModel?> fetchRepairServiceById(int id) async {
    final res = await ApiClient.get(
      AppConstants.full('/api/repair/services/$id'),
      extraHeaders: _adminHeaders,
    );
    if (res['success'] != true) return null;
    final m = Map<String, dynamic>.from(res['service'] as Map);
    _fixServiceMediaUrls(m);
    return RepairServiceModel.fromJson(m);
  }

  static Future<Map<String, dynamic>> addRepairService({
    required String name,
    required String description,
    String icon = '🔧',
    String category = 'general',
    double price = 0,
    String duration = '',
    int displayOrder = 0,
    String? imageUrl,
    bool showPrice = true,
    bool showDuration = true,
    List<Map<String, dynamic>> items = const [],
  }) {
    return ApiClient.post(AppConstants.full('/api/repair/services/add'), {
      'name': name,
      'description': description,
      'icon': icon,
      'category': category,
      'price': price,
      'duration': duration,
      'display_order': displayOrder,
      if (imageUrl != null) 'image_url': imageUrl,
      'show_price': showPrice ? 1 : 0,
      'show_duration': showDuration ? 1 : 0,
      if (items.isNotEmpty) 'items': items,
    }, extraHeaders: _adminHeaders);
  }

  static Future<Map<String, dynamic>> updateRepairService({
    required int id,
    String? name,
    String? description,
    String? icon,
    String? category,
    double? price,
    String? duration,
    bool? isActive,
    int? displayOrder,
    String? imageUrl,
    bool? showPrice,
    bool? showDuration,
  }) {
    return ApiClient.post(
      AppConstants.full('/api/repair/services/update/$id'),
      {
        if (name != null) 'name': name,
        if (description != null) 'description': description,
        if (icon != null) 'icon': icon,
        if (category != null) 'category': category,
        if (price != null) 'price': price,
        if (duration != null) 'duration': duration,
        if (isActive != null) 'is_active': isActive ? 1 : 0,
        if (displayOrder != null) 'display_order': displayOrder,
        if (imageUrl != null) 'image_url': imageUrl,
        if (showPrice != null) 'show_price': showPrice ? 1 : 0,
        if (showDuration != null) 'show_duration': showDuration ? 1 : 0,
      },
      extraHeaders: _adminHeaders,
    );
  }

  static Future<Map<String, dynamic>> deleteRepairService(int id) {
    return ApiClient.post(
      AppConstants.full('/api/repair/services/delete/$id'),
      {},
      extraHeaders: _adminHeaders,
    );
  }

  static Future<Map<String, dynamic>> addRepairServiceItem({
    required int serviceId,
    required String itemName,
    String itemDescription = '',
    double price = 0,
  }) {
    return ApiClient.post(
      AppConstants.full('/api/repair/services/item/add'),
      {
        'service_id': serviceId,
        'item_name': itemName,
        'item_description': itemDescription,
        'price': price,
      },
      extraHeaders: _adminHeaders,
    );
  }

  static Future<Map<String, dynamic>> updateRepairServiceItem({
    required int id,
    String? itemName,
    String? itemDescription,
    double? price,
    bool? isActive,
  }) {
    return ApiClient.post(
      AppConstants.full('/api/repair/services/item/update/$id'),
      {
        if (itemName != null) 'item_name': itemName,
        if (itemDescription != null) 'item_description': itemDescription,
        if (price != null) 'price': price,
        if (isActive != null) 'is_active': isActive ? 1 : 0,
      },
      extraHeaders: _adminHeaders,
    );
  }

  static Future<Map<String, dynamic>> deleteRepairServiceItem(int id) {
    return ApiClient.post(
      AppConstants.full('/api/repair/services/item/delete/$id'),
      {},
      extraHeaders: _adminHeaders,
    );
  }

  static Future<Map<String, dynamic>> addRepairServiceMedia({
    required int serviceId,
    required String mediaType,
    required String fileUrl,
    String? thumbnailUrl,
    int fileSize = 0,
    int? displayOrder,
  }) {
    return ApiClient.post(
      AppConstants.full('/api/repair/services/media/add'),
      {
        'service_id': serviceId,
        'media_type': mediaType,
        'file_url': fileUrl,
        if (thumbnailUrl != null) 'thumbnail_url': thumbnailUrl,
        'file_size': fileSize,
        if (displayOrder != null) 'display_order': displayOrder,
      },
      extraHeaders: _adminHeaders,
    );
  }

  static Future<Map<String, dynamic>> deleteRepairServiceMedia(int id) {
    return ApiClient.post(
      AppConstants.full('/api/repair/services/media/$id/delete'),
      {},
      extraHeaders: _adminHeaders,
    );
  }

  // ============================================================
  // Products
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

    final res = await ApiClient.get(AppConstants.full('/api/products$query'));

    if (res['success'] != true) {
      return PagedResult.empty(limit: limit, offset: offset);
    }

    final rawItems = (res['items'] ?? res['products']) as List?;
    final list = (rawItems ?? [])
        .map((e) => Map<String, dynamic>.from(e as Map))
        .toList();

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

  static Future<Map<String, int>> fetchProductsCount() async {
    final res = await ApiClient.get(AppConstants.full('/api/products/stats'));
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
    String category,
  ) async {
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
    return ApiClient.post(AppConstants.full(AppConstants.epProductsAdd), {
      'name': name,
      'description': description,
      'price': price,
      'stock': stock,
      if (imageUrl != null && imageUrl.isNotEmpty) 'image_url': imageUrl,
      'is_featured': isFeatured ? 1 : 0,
      if (category != null) 'category': category,
    });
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
    final res = await ApiClient.get(AppConstants.full(AppConstants.epSections));
    if (res['success'] != true) return [];
    return ((res['sections'] as List?) ?? [])
        .map(
          (e) => HomeSectionModel.fromJson(Map<String, dynamic>.from(e as Map)),
        )
        .toList();
  }

  static Future<List<HomeSectionModel>> fetchActiveSections() async {
    final res = await ApiClient.get(
      AppConstants.full(AppConstants.epSectionsActive),
    );
    if (res['success'] != true) return [];
    return ((res['sections'] as List?) ?? [])
        .map(
          (e) => HomeSectionModel.fromJson(Map<String, dynamic>.from(e as Map)),
        )
        .toList();
  }

  static Future<List<Map<String, dynamic>>> fetchSectionProducts(
    int sectionId,
  ) async {
    final res = await ApiClient.get(
      AppConstants.full('/api/home/sections/$sectionId/products'),
    );
    if (res['success'] != true) return [];

    final list = ((res['products'] as List?) ?? [])
        .map((e) => Map<String, dynamic>.from(e as Map))
        .toList();

    for (final p in list) {
      final img = p['image_url']?.toString() ?? '';
      if (img.isNotEmpty && !img.startsWith('http')) {
        final clean = img.startsWith('/') ? img : '/$img';
        p['image_url'] = '${AppConstants.serverUrl}$clean';
      }
    }

    return list;
  }

  static Future<Map<String, dynamic>> assignProductToSections(
    int productId,
    List<int> sectionIds,
  ) {
    return ApiClient.post(AppConstants.full('/api/products/assign-sections'), {
      'product_id': productId,
      'section_ids': sectionIds,
    });
  }

  static Future<Map<String, dynamic>> addSection({
    required String title,
    required String icon,
    int maxProducts = 10,
    String? logoUrl,
    String? backgroundUrl,
    String? keywords,
    String? description,
  }) {
    return ApiClient.post(AppConstants.full(AppConstants.epSectionsAdd), {
      'title': title,
      'icon': icon,
      'max_products': maxProducts,
      if (logoUrl != null) 'logo_url': logoUrl,
      if (backgroundUrl != null) 'background_url': backgroundUrl,
      if (keywords != null) 'keywords': keywords,
      if (description != null) 'description': description,
    });
  }

  static Future<Map<String, dynamic>> updateSection({
    required int id,
    String? title,
    String? icon,
    int? maxProducts,
    bool? isActive,
    String? logoUrl,
    String? backgroundUrl,
    String? keywords,
    String? description,
  }) {
    return ApiClient.post(
      AppConstants.full('${AppConstants.epSectionsUpdate}/$id'),
      {
        if (title != null) 'title': title,
        if (icon != null) 'icon': icon,
        if (maxProducts != null) 'max_products': maxProducts,
        if (isActive != null) 'is_active': isActive ? 1 : 0,
        if (logoUrl != null) 'logo_url': logoUrl,
        if (backgroundUrl != null) 'background_url': backgroundUrl,
        if (keywords != null) 'keywords': keywords,
        if (description != null) 'description': description,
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
    return ApiClient.post(AppConstants.full(AppConstants.epSectionsReorder), {
      'section_ids': ids,
    });
  }

  // ============================================================
  // Helpers — Ordering
  // ============================================================
  static int getNextOrder(List<HomeSectionModel> stores) {
    if (stores.isEmpty) return 1;
    final maxOrder = stores
        .map((s) => s.displayOrder)
        .reduce((a, b) => a > b ? a : b);
    return maxOrder + 1;
  }

  static Future<Map<String, dynamic>> insertAtOrder({
    required int sectionId,
    required int newOrder,
    required List<HomeSectionModel> allStores,
  }) async {
    final ids = <int>[];

    final others = allStores.where((s) => s.id != sectionId).toList()
      ..sort((a, b) => a.displayOrder.compareTo(b.displayOrder));

    for (var i = 0; i < others.length; i++) {
      if (ids.length == newOrder - 1) {
        ids.add(sectionId);
      }
      ids.add(others[i].id);
    }

    if (!ids.contains(sectionId)) ids.add(sectionId);

    return reorderSections(ids);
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
    return ApiClient.post(AppConstants.full(AppConstants.epAdsAdd), {
      'title': title,
      'description': description,
      if (imageUrl != null) 'image_url': imageUrl,
      if (linkUrl != null) 'link_url': linkUrl,
      'priority': priority,
    });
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
        .map((e) => CompanyModel.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();
  }

  // ============================================================
  // Helpers (private)
  // ============================================================
  static int? _parseInt(dynamic v) {
    if (v == null) return null;
    if (v is int) return v;
    if (v is num) return v.toInt();
    return int.tryParse(v.toString());
  }

  static void _fixMediaUrls(Map<String, dynamic> item) {
    final media = (item['media'] as List?) ?? [];
    for (final m in media) {
      if (m is Map) {
        final u = m['file_url']?.toString() ?? '';
        if (u.isNotEmpty && !u.startsWith('http')) {
          final c = u.startsWith('/') ? u : '/$u';
          m['file_url'] = '${AppConstants.serverUrl}$c';
        }
        final t = m['thumbnail_url']?.toString() ?? '';
        if (t.isNotEmpty && !t.startsWith('http')) {
          final c = t.startsWith('/') ? t : '/$t';
          m['thumbnail_url'] = '${AppConstants.serverUrl}$c';
        }
      }
    }
  }

  static void _fixServiceMediaUrls(Map<String, dynamic> s) {
    final img = s['image_url']?.toString() ?? '';
    if (img.isNotEmpty && !img.startsWith('http')) {
      final c = img.startsWith('/') ? img : '/$img';
      s['image_url'] = '${AppConstants.serverUrl}$c';
    }

    final media = (s['media'] as List?) ?? [];
    for (final m in media) {
      if (m is Map) {
        final u = m['file_url']?.toString() ?? '';
        if (u.isNotEmpty && !u.startsWith('http')) {
          final c = u.startsWith('/') ? u : '/$u';
          m['file_url'] = '${AppConstants.serverUrl}$c';
        }
        final t = m['thumbnail_url']?.toString() ?? '';
        if (t.isNotEmpty && !t.startsWith('http')) {
          final c = t.startsWith('/') ? t : '/$t';
          m['thumbnail_url'] = '${AppConstants.serverUrl}$c';
        }
      }
    }
  }

  static void _fixPaymentReceipt(Map<String, dynamic> item) {
    try {
      final raw = item['items'];
      if (raw == null) return;

      List<dynamic> decoded;

      if (raw is List) {
        decoded = raw;
      } else if (raw is String && raw.isNotEmpty) {
        final parsed = jsonDecode(raw);
        if (parsed is! List) return;
        decoded = parsed;
      } else {
        return;
      }

      if (decoded.isEmpty) return;
      final first = decoded.first;
      if (first is! Map) return;

      final receipt = first['receipt_url']?.toString() ?? '';
      if (receipt.isNotEmpty && !receipt.startsWith('http')) {
        final c = receipt.startsWith('/') ? receipt : '/$receipt';
        first['receipt_url'] = '${AppConstants.serverUrl}$c';
      }

      item['items'] = jsonEncode(decoded);
    } catch (_) {}
  }
}

// ============================================================
// PagedResult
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
