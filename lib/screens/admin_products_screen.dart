import 'dart:async';
import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../core/app_strings.dart';
import '../core/app_locale.dart';
import '../models/category_model.dart';
import '../models/home_section_model.dart';
import '../services/admin_service.dart';
import '../services/product_image_service.dart';
import '../theme/app_colors.dart';
import '../theme/app_radius.dart';
import '../widgets/admin/product_image_manager.dart';
import '../widgets/admin/store_drawer.dart';
import '../widgets/common/app_button.dart';
import '../widgets/common/app_empty.dart';
import '../widgets/common/app_error.dart';
import '../widgets/common/app_text_field.dart';
import '../widgets/common/shimmer_loader.dart';
import 'admin_product_filters_screen.dart';
import 'admin_stores_screen.dart';

import 'package:test_flutter/widgets/common/safe_row.dart';
class AdminProductsScreen extends StatefulWidget {
  const AdminProductsScreen({super.key});

  @override
  State<AdminProductsScreen> createState() => _AdminProductsScreenState();
}

class _AdminProductsScreenState extends State<AdminProductsScreen> {
  final _scaffoldKey = GlobalKey<ScaffoldState>();
  final _searchCtrl = TextEditingController();
  Timer? _searchDebounce;

  List<HomeSectionModel> _stores = [];
  final Map<int, List<Map<String, dynamic>>> _storeProducts = {};
  bool _loadingStores = true;

  List<Map<String, dynamic>> _allProducts = [];
  List<Map<String, dynamic>> _filteredProducts = [];
  bool _loadingAll = true;

  int? _selectedStoreId;
  String _searchQuery = '';

  bool _error = false;
  Map<String, int> _counts = {};

  // ============================================================
  // Theme
  // ============================================================
  ColorScheme get _cs => Theme.of(context).colorScheme;
  bool get _isDark => Theme.of(context).brightness == Brightness.dark;
  Color get _surface => _cs.surface;
  Color get _surfaceAlt => _cs.surfaceContainerHighest;
  Color get _textPrimary => _cs.onSurface;
  Color get _textSecondary => _cs.onSurfaceVariant;
  Color get _textHint => _cs.onSurfaceVariant.withValues(alpha: .55);
  Color get _border => _cs.outlineVariant.withValues(alpha: .5);

  Color get _storeColor => _isDark ? const Color(0xFFFF9E9E) : AppColors.store;

  // ============================================================
  // Computed
  // ============================================================
  List<Map<String, dynamic>> get _displayProducts {
    if (_selectedStoreId == null) return _filteredProducts;

    final storeList = _storeProducts[_selectedStoreId] ?? [];
    final storeIds = storeList.map((p) => p['id']).toSet();
    return _filteredProducts.where((p) => storeIds.contains(p['id'])).toList();
  }

  String get _selectedStoreTitle {
    if (_selectedStoreId == null) {
      return AppStrings.t('كل المتاجر', 'All stores', 'Toutes les boutiques');
    }
    final store = _stores.firstWhere(
      (s) => s.id == _selectedStoreId,
      orElse: () => _stores.first,
    );
    return store.title;
  }

  IconData get _selectedStoreIcon {
    if (_selectedStoreId == null) {
      return Icons.apps_rounded;
    }
    return Icons.storefront_rounded;
  }

  @override
  void initState() {
    super.initState();
    _loadAll();
  }

  @override
  void dispose() {
    _searchDebounce?.cancel();
    _searchCtrl.dispose();
    super.dispose();
  }

  // ============================================================
  // Load
  // ============================================================
  Future<void> _loadAll() async {
    setState(() {
      _loadingStores = true;
      _loadingAll = true;
      _error = false;
    });

    await Future.wait([_loadStores(), _loadAllProducts(), _loadCounts()]);

    if (!mounted) return;
    setState(() {
      _loadingStores = false;
      _loadingAll = false;
    });
  }

  Future<void> _loadStores() async {
    final stores = await AdminService.fetchActiveSections();
    if (!mounted) return;

    final Map<int, List<Map<String, dynamic>>> products = {};
    for (final s in stores) {
      products[s.id] = await AdminService.fetchSectionProducts(s.id);
    }

    if (!mounted) return;
    setState(() {
      _stores = stores;
      _storeProducts.clear();
      _storeProducts.addAll(products);
    });
  }

  Future<void> _loadAllProducts() async {
    final result = await AdminService.fetchProductsPaged(limit: 100, offset: 0);
    if (!mounted) return;
    setState(() {
      _allProducts = result.items;
      _filteredProducts = result.items;
    });
  }

  Future<void> _loadCounts() async {
    final counts = await AdminService.fetchProductsCount();
    if (!mounted) return;
    setState(() => _counts = counts);
  }

  Future<void> _refresh() async {
    await _loadAll();
  }

  // ============================================================
  // Filters
  // ============================================================
  void _onSearchChanged(String q) {
    _searchDebounce?.cancel();
    _searchDebounce = Timer(const Duration(milliseconds: 300), () {
      if (!mounted) return;
      setState(() => _searchQuery = q.trim().toLowerCase());
      _applyFilters();
    });
  }

  void _applyFilters() {
    var list = _allProducts;

    if (_searchQuery.isNotEmpty) {
      list = list.where((p) {
        final name = (p['name']?.toString() ?? '').toLowerCase();
        final desc = (p['description']?.toString() ?? '').toLowerCase();
        return name.contains(_searchQuery) || desc.contains(_searchQuery);
      }).toList();
    }

    setState(() => _filteredProducts = list);
  }

  // ============================================================
  // Actions
  // ============================================================
  Future<void> _delete(Map<String, dynamic> p) async {
    final ok = await _confirm(
      AppStrings.t('حذف المنتج', 'Delete product', 'Supprimer'),
      AppStrings.t(
        'حذف "${p['name']}" نهائياً؟',
        'Delete "${p['name']}" permanently?',
        'Supprimer "${p['name']}" définitivement ?',
      ),
      confirmText: AppStrings.t('حذف', 'Delete', 'Supprimer'),
      confirmColor: _cs.error,
    );
    if (!ok) return;

    setState(() {
      _allProducts.removeWhere((x) => x['id'] == p['id']);
      _applyFilters();
      for (final key in _storeProducts.keys) {
        _storeProducts[key]?.removeWhere((x) => x['id'] == p['id']);
      }
    });

    final res = await AdminService.deleteProduct(p['id']);
    if (!mounted) return;

    _snack(res['message']?.toString() ?? '');
    if (res['success'] != true) {
      await _refresh();
    } else {
      await _loadCounts();
    }
  }

  Future<void> _toggleFeatured(Map<String, dynamic> p) async {
    final res = await AdminService.toggleProductFeatured(p['id']);
    if (!mounted) return;
    _snack(res['message']?.toString() ?? '');

    final newStatus = res['is_featured'] == 1;
    setState(() {
      for (var i = 0; i < _allProducts.length; i++) {
        if (_allProducts[i]['id'] == p['id']) {
          _allProducts[i]['is_featured'] = newStatus ? 1 : 0;
        }
      }
      _applyFilters();
      for (final key in _storeProducts.keys) {
        final list = _storeProducts[key];
        if (list == null) continue;
        for (var i = 0; i < list.length; i++) {
          if (list[i]['id'] == p['id']) {
            list[i]['is_featured'] = newStatus ? 1 : 0;
          }
        }
      }
    });
  }

  Future<void> _openEditor([Map<String, dynamic>? product]) async {
    await _loadStores();
    if (!mounted) return;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _ProductEditor(
        product: product,
        stores: _stores,
        currentStoreIds: product != null
            ? _getProductStoreIds(product['id'])
            : [],
        onSaved: _refresh,
      ),
    );
  }

  List<int> _getProductStoreIds(int productId) {
    final ids = <int>[];
    for (final entry in _storeProducts.entries) {
      if (entry.value.any((p) => p['id'] == productId)) {
        ids.add(entry.key);
      }
    }
    return ids;
  }

  void _openStoresManager() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const AdminStoresScreen()),
    ).then((_) => _refresh());
  }

  void _openProductFilters() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const AdminProductFiltersScreen()),
    ).then((_) => _refresh());
  }

  Future<bool> _confirm(
    String title,
    String message, {
    String confirmText = '',
    Color confirmColor = AppColors.primary,
  }) async {
    final res = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.xl),
        ),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.w900)),
        content: Text(message, style: const TextStyle(height: 1.5)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(AppStrings.t('تراجع', 'Cancel', 'Annuler')),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: confirmColor),
            child: Text(
              confirmText.isEmpty
                  ? AppStrings.t('تأكيد', 'Confirm', 'Confirmer')
                  : confirmText,
              style: const TextStyle(fontWeight: FontWeight.w800),
            ),
          ),
        ],
      ),
    );
    return res ?? false;
  }

  void _snack(String msg) {
    if (msg.isEmpty || !mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg), behavior: SnackBarBehavior.floating),
    );
  }

  // ============================================================
  // Build
  // ============================================================
  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: AppLocaleController.instance.direction,
      child: Scaffold(
        key: _scaffoldKey,
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        drawer: StoreDrawer(
          stores: _stores,
          selectedStoreId: _selectedStoreId,
          onSelect: (id) => setState(() => _selectedStoreId = id),
        ),
        appBar: AppBar(
          leading: GestureDetector(
            onTap: () => _scaffoldKey.currentState?.openDrawer(),
            child: Container(
              margin: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: _cs.primary.withValues(alpha: .12),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(Icons.menu_rounded, color: _cs.primary, size: 20),
            ),
          ),
          title: Row(
            children: [
              Icon(_selectedStoreIcon, color: _storeColor, size: 18),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  _selectedStoreTitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 16),
                ),
              ),
            ],
          ),
          backgroundColor: _surface,
          foregroundColor: _textPrimary,
          surfaceTintColor: Colors.transparent,
          elevation: 0,
          iconTheme: IconThemeData(color: _textPrimary),
          bottom: PreferredSize(
            preferredSize: const Size.fromHeight(1),
            child: Container(
              height: 1,
              color: _cs.outlineVariant.withValues(alpha: .4),
            ),
          ),
          actions: [
            IconButton(
              tooltip: AppStrings.t(
                'فئات المنتجات',
                'Product filters',
                'Filtres',
              ),
              icon: const Icon(Icons.tune_rounded),
              onPressed: _openProductFilters,
            ),
            IconButton(
              tooltip: AppStrings.t(
                'إدارة المتاجر',
                'Manage stores',
                'Gérer les boutiques',
              ),
              icon: const Icon(Icons.storefront_rounded),
              onPressed: _openStoresManager,
            ),
          ],
        ),
        floatingActionButton: FloatingActionButton.extended(
          onPressed: () => _openEditor(),
          backgroundColor: _cs.primary,
          foregroundColor: _cs.onPrimary,
          icon: const Icon(Icons.add_rounded),
          label: Text(
            AppStrings.t('منتج جديد', 'New product', 'Nouveau produit'),
          ),
        ),
        body: SafeArea(
          child: RefreshIndicator(
            color: _cs.primary,
            onRefresh: _refresh,
            child: _loadingStores && _loadingAll
                ? _buildSkeleton()
                : _error
                ? ListView(
                    children: [
                      const SizedBox(height: 100),
                      AppError(
                        message: AppStrings.t(
                          'حدث خطأ',
                          'An error occurred',
                          'Une erreur est survenue',
                        ),
                        onRetry: _refresh,
                      ),
                    ],
                  )
                : _buildContent(),
          ),
        ),
      ),
    );
  }

  Widget _buildSkeleton() {
    return ShimmerLoader(
      child: ListView(
        physics: const NeverScrollableScrollPhysics(),
        children: [
          const SizedBox(height: 12),
          ...List.generate(
            4,
            (_) => Padding(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const ShimmerBox(width: 150, height: 18, radius: 4),
                  const SizedBox(height: 10),
                  SizedBox(
                    height: 220,
                    child: Row(
                      children: List.generate(
                        3,
                        (_) => Padding(
                          padding: const EdgeInsets.only(left: 8),
                          child: Container(
                            width: 160,
                            decoration: BoxDecoration(
                              color: _surface,
                              borderRadius: BorderRadius.circular(AppRadius.lg),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildContent() {
    final products = _displayProducts;

    return CustomScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      slivers: [
        SliverToBoxAdapter(child: _buildSearchBar()),
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: Row(
              children: [
                Container(
                  width: 4,
                  height: 20,
                  decoration: BoxDecoration(
                    color: _storeColor,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    _searchQuery.isNotEmpty
                        ? AppStrings.t(
                            'نتائج البحث',
                            'Search results',
                            'Résultats de recherche',
                          )
                        : _selectedStoreId == null
                        ? AppStrings.t(
                            'كل المنتجات',
                            'All products',
                            'Tous les produits',
                          )
                        : AppStrings.t(
                            'منتجات $_selectedStoreTitle',
                            'Products in $_selectedStoreTitle',
                            'Produits dans $_selectedStoreTitle',
                          ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w900,
                      color: _textPrimary,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: _storeColor.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    '${products.length}',
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                      color: _storeColor,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        if (products.isEmpty)
          SliverFillRemaining(hasScrollBody: false, child: _buildEmpty())
        else
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(12, 0, 12, 100),
            sliver: SliverGrid(
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
                mainAxisExtent: 272,
              ),
              delegate: SliverChildBuilderDelegate(
                (_, i) => _productCard(products[i]),
                childCount: products.length,
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildSearchBar() {
    return Container(
      color: _surface,
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 6),
      child: TextField(
        controller: _searchCtrl,
        onChanged: _onSearchChanged,
        decoration: InputDecoration(
          hintText: AppStrings.t(
            'ابحث في المنتجات',
            'Search products',
            'Rechercher',
          ),
          prefixIcon: Icon(Icons.search_rounded, color: _storeColor),
          suffixIcon: _searchCtrl.text.isNotEmpty
              ? IconButton(
                  icon: const Icon(Icons.close_rounded),
                  onPressed: () {
                    _searchCtrl.clear();
                    _onSearchChanged('');
                  },
                )
              : null,
          filled: true,
          fillColor: _surfaceAlt,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 14,
            vertical: 12,
          ),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(AppRadius.md),
            borderSide: BorderSide.none,
          ),
        ),
      ),
    );
  }

  // ─── تحويلات آمنة: الخادم قد يرسل أرقاماً كنصوص أو double ───
  static double _asDouble(dynamic v) {
    if (v is num) return v.toDouble();
    if (v is String) return double.tryParse(v.trim()) ?? 0.0;
    return 0.0;
  }

  static int _asInt(dynamic v) {
    if (v is int) return v;
    if (v is num) return v.toInt();
    if (v is String) {
      return int.tryParse(v.trim()) ?? double.tryParse(v.trim())?.toInt() ?? 0;
    }
    return 0;
  }

  static bool _asBool(dynamic v) {
    if (v is bool) return v;
    if (v is num) return v != 0;
    if (v is String) {
      final t = v.trim().toLowerCase();
      return t == '1' || t == 'true';
    }
    return false;
  }

  Widget _productCard(Map<String, dynamic> p) {
    final name = p['name']?.toString() ?? '';
    final imageUrl = p['image_url']?.toString() ?? '';
    final price = _asDouble(p['price']);
    final stock = _asInt(p['stock']);
    final isFeatured = _asBool(p['is_featured']);
    final category = p['category']?.toString() ?? '';

    return MediaQuery.withClampedTextScaling(
      minScaleFactor: 1.0,
      maxScaleFactor: 1.15,
      child: Container(
      decoration: BoxDecoration(
        color: _surface,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: _border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // الصورة مرنة: تأخذ المساحة المتبقية فقط، فلا يحدث فيض مهما كان عرض الشاشة
          Expanded(
            child: Stack(
            fit: StackFit.expand,
            children: [
              ClipRRect(
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(AppRadius.lg),
                ),
                child: SizedBox.expand(
                  child: imageUrl.isEmpty
                      ? Container(
                          color: _surfaceAlt,
                          child: Icon(
                            Icons.image_outlined,
                            size: 40,
                            color: _textHint,
                          ),
                        )
                      : CachedNetworkImage(
                          imageUrl: imageUrl,
                          fit: BoxFit.cover,
                          placeholder: (_, __) => Container(
                            color: _surfaceAlt,
                            alignment: Alignment.center,
                            child: const SizedBox(
                              width: 22,
                              height: 22,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            ),
                          ),
                          errorWidget: (_, __, ___) => Container(
                            color: _surfaceAlt,
                            child: Icon(
                              Icons.image_not_supported_outlined,
                              color: _textHint,
                            ),
                          ),
                        ),
                ),
              ),
              if (isFeatured)
                PositionedDirectional(
                  top: 6,
                  end: 6,
                  child: Container(
                    padding: const EdgeInsets.all(5),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [Colors.amber.shade400, Colors.orange.shade600],
                      ),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.star_rounded,
                      color: Colors.white,
                      size: 14,
                    ),
                  ),
                ),
              if (category.isNotEmpty)
                PositionedDirectional(
                  top: 6,
                  start: 6,
                  end: isFeatured ? 34 : 6,
                  child: Align(
                    alignment: AlignmentDirectional.centerStart,
                    heightFactor: 1,
                    child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.6),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      categoryLabel(category),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  ),
                ),
              if (stock <= 0)
                PositionedDirectional(
                  bottom: 6,
                  start: 6,
                  end: 6,
                  child: Align(
                    alignment: AlignmentDirectional.centerStart,
                    heightFactor: 1,
                    child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: _cs.error,
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      AppStrings.t('نفذ', 'Out of stock', 'Rupture'),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 9,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  ),
                ),
            ],
            ),
          ),
          Padding(
              padding: const EdgeInsets.fromLTRB(10, 8, 10, 8),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(
                    height: 32,
                    child: Text(
                      name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: _textPrimary,
                        height: 1.3,
                      ),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          '${price.toStringAsFixed(0)} DA',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w800,
                            color: _isDark
                                ? const Color(0xFF81C784)
                                : AppColors.success,
                          ),
                        ),
                      ),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.inventory_2_outlined,
                            size: 12,
                            color: _textHint,
                          ),
                          const SizedBox(width: 3),
                          Flexible(child: Text(
                            '$stock', maxLines: 1, overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: _textSecondary,
                            ),
                          )),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: _actionBtn(
                          icon: Icons.edit_rounded,
                          color: _isDark
                              ? const Color(0xFF64B5F6)
                              : AppColors.info,
                          onTap: () => _openEditor(p),
                        ),
                      ),
                      const SizedBox(width: 4),
                      Expanded(
                        child: _actionBtn(
                          icon: isFeatured
                              ? Icons.star_rounded
                              : Icons.star_outline_rounded,
                          color: Colors.amber.shade700,
                          onTap: () => _toggleFeatured(p),
                        ),
                      ),
                      const SizedBox(width: 4),
                      Expanded(
                        child: _actionBtn(
                          icon: Icons.delete_outline_rounded,
                          color: _cs.error,
                          onTap: () => _delete(p),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
          ),
        ],
      ),
      ),
    );
  }

  Widget _actionBtn({
    required IconData icon,
    required Color color,
    required VoidCallback onTap,
  }) {
    return Material(
      color: color.withValues(alpha: 0.1),
      borderRadius: BorderRadius.circular(8),
      child: InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Icon(icon, color: color, size: 18),
        ),
      ),
    );
  }

  Widget _buildEmpty() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: AppEmpty(
          message: _searchQuery.isNotEmpty
              ? AppStrings.t('لا توجد نتائج', 'No results', 'Aucun résultat')
              : _selectedStoreId == null
              ? AppStrings.t('لا توجد منتجات', 'No products', 'Aucun produit')
              : AppStrings.t(
                  'لا توجد منتجات في هذا المتجر',
                  'No products in this store',
                  'Aucun produit dans cette boutique',
                ),
          icon: Icons.inventory_2_outlined,
        ),
      ),
    );
  }
}

// ============================================================
// Product Editor
// ============================================================
class _ProductEditor extends StatefulWidget {
  final Map<String, dynamic>? product;
  final List<HomeSectionModel> stores;
  final List<int> currentStoreIds;
  final VoidCallback onSaved;

  const _ProductEditor({
    this.product,
    required this.stores,
    required this.currentStoreIds,
    required this.onSaved,
  });

  @override
  State<_ProductEditor> createState() => _ProductEditorState();
}

class _ProductEditorState extends State<_ProductEditor> {
  final _formKey = GlobalKey<FormState>();
  final _imageManagerKey = GlobalKey<ProductImageManagerState>();

  final _name = TextEditingController();
  final _desc = TextEditingController();
  final _price = TextEditingController();
  final _stock = TextEditingController();

  String _category = 'electronics';
  bool _featured = false;
  bool _saving = false;
  String _savingStage = '';

  late List<int> _selectedStoreIds;

  // ============================================================
  // ✅ Theme Getters — أُضيفت هنا لتصحيح الخطأ
  // ============================================================
  ColorScheme get _cs => Theme.of(context).colorScheme;
  bool get _isDark => Theme.of(context).brightness == Brightness.dark;
  Color get _surface => _cs.surface;
  Color get _surfaceAlt => _cs.surfaceContainerHighest;
  Color get _textPrimary => _cs.onSurface;
  Color get _textSecondary => _cs.onSurfaceVariant;
  Color get _textHint => _cs.onSurfaceVariant.withValues(alpha: .55);
  Color get _border => _cs.outlineVariant.withValues(alpha: .5);
  Color get _storeColor => _isDark ? const Color(0xFFFF9E9E) : AppColors.store;

  bool get _isEdit => widget.product != null;
  int? get _productId => _isEdit ? widget.product!['id'] : null;

  @override
  void initState() {
    super.initState();
    _selectedStoreIds = List.from(widget.currentStoreIds);

    if (_isEdit) {
      final p = widget.product!;
      _name.text = p['name']?.toString() ?? '';
      _desc.text = p['description']?.toString() ?? '';
      _price.text = p['price']?.toString() ?? '';
      _stock.text = p['stock']?.toString() ?? '';
      _featured = p['is_featured'] == true || p['is_featured'] == 1;

      final cat = p['category']?.toString() ?? '';
      if (cat.isNotEmpty && kStoreCategories.any((c) => c.key == cat)) {
        _category = cat;
      }
    }
  }

  @override
  void dispose() {
    _name.dispose();
    _desc.dispose();
    _price.dispose();
    _stock.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _saving = true;
      _savingStage = AppStrings.t(
        'جاري الحفظ...',
        'Saving...',
        'Enregistrement...',
      );
    });

    final price = double.tryParse(_price.text.trim()) ?? 0;
    final stock = int.tryParse(_stock.text.trim()) ?? 0;

    final res = _isEdit
        ? await AdminService.updateProduct(
            id: widget.product!['id'],
            name: _name.text.trim(),
            description: _desc.text.trim(),
            price: price,
            stock: stock,
            imageUrl: null,
            isFeatured: _featured,
            category: _category,
          )
        : await AdminService.addProduct(
            name: _name.text.trim(),
            description: _desc.text.trim(),
            price: price,
            stock: stock,
            imageUrl: null,
            isFeatured: _featured,
            category: _category,
          );

    if (!mounted) return;

    if (res['success'] != true) {
      setState(() => _saving = false);
      _snack(
        res['message']?.toString() ??
            AppStrings.t('فشل الحفظ', 'Save failed', 'Échec'),
      );
      return;
    }

    final productId = _isEdit
        ? widget.product!['id'] as int
        : (res['product_id'] is int ? res['product_id'] as int : null);

    if (productId == null) {
      setState(() => _saving = false);
      _snack(
        AppStrings.t(
          'لم يتم استلام معرف المنتج',
          'Product ID missing',
          'ID manquant',
        ),
      );
      return;
    }

    // رفع الصور
    if (!_isEdit) {
      final managerState = _imageManagerKey.currentState;
      if (managerState != null && managerState.hasPending) {
        setState(
          () => _savingStage = AppStrings.t(
            'جاري رفع الصور...',
            'Uploading images...',
            'Téléchargement...',
          ),
        );

        final uploadedImages = await managerState.uploadPendingImages();

        if (uploadedImages.isNotEmpty) {
          setState(
            () => _savingStage = AppStrings.t(
              'حفظ الصور (${uploadedImages.length})',
              'Saving images (${uploadedImages.length})',
              'Enregistrement (${uploadedImages.length})',
            ),
          );

          for (final img in uploadedImages) {
            await ProductImageService.addImage(
              productId: productId,
              fileUrl: img['file_url'] as String,
              isMain: img['is_main'] == 1,
            );
          }
        }

        managerState.clearPending();
      }
    }

    // ربط بالمتاجر
    setState(
      () => _savingStage = AppStrings.t(
        'جاري الربط بالمتاجر...',
        'Linking to stores...',
        'Liaison...',
      ),
    );
    await AdminService.assignProductToSections(productId, _selectedStoreIds);

    if (!mounted) return;
    setState(() => _saving = false);

    Navigator.pop(context);
    widget.onSaved();
    _snack(AppStrings.t('تم الحفظ', 'Saved', 'Enregistré'));
  }

  void _snack(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg), behavior: SnackBarBehavior.floating),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.only(
        left: 20,
        right: 20,
        top: 16,
        bottom: MediaQuery.of(context).viewInsets.bottom + 20,
      ),
      decoration: BoxDecoration(
        color: _surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
      ),
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.92,
      ),
      child: Stack(
        children: [
          SingleChildScrollView(
            child: Form(
              key: _formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: Container(
                      width: 44,
                      height: 4,
                      decoration: BoxDecoration(
                        color: _cs.outlineVariant,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    _isEdit
                        ? AppStrings.t(
                            'تعديل منتج',
                            'Edit product',
                            'Modifier le produit',
                          )
                        : AppStrings.t(
                            'منتج جديد',
                            'New product',
                            'Nouveau produit',
                          ),
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w900,
                      color: _textPrimary,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 6),
                  Text(
                    _isEdit
                        ? AppStrings.t(
                            'حدّث بيانات المنتج',
                            'Update product details',
                            'Mettre à jour le produit',
                          )
                        : AppStrings.t(
                            'أضف منتجاً جديداً مع صور متعددة',
                            'Add a new product with images',
                            'Ajouter un produit avec des images',
                          ),
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 12, color: _textHint),
                  ),
                  const SizedBox(height: 20),

                  ProductImageManager(
                    key: _imageManagerKey,
                    productId: _productId,
                    maxMain: 3,
                  ),
                  const SizedBox(height: 20),

                  _sectionLabel(
                    AppStrings.t(
                      'المعلومات الأساسية',
                      'Basic info',
                      'Informations',
                    ),
                  ),
                  const SizedBox(height: 10),
                  AppTextField(
                    controller: _name,
                    label: AppStrings.t('اسم المنتج', 'Product name', 'Nom'),
                    icon: Icons.label_outline,
                    validator: (v) => (v == null || v.trim().isEmpty)
                        ? AppStrings.t('مطلوب', 'Required', 'Requis')
                        : null,
                  ),
                  const SizedBox(height: 12),
                  AppTextField(
                    controller: _desc,
                    label: AppStrings.t('الوصف', 'Description', 'Description'),
                    icon: Icons.description_outlined,
                    maxLines: 3,
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: AppTextField(
                          controller: _price,
                          label: AppStrings.t(
                            'السعر (DA)',
                            'Price (DA)',
                            'Prix (DA)',
                          ),
                          icon: Icons.attach_money_rounded,
                          keyboardType: TextInputType.number,
                          validator: (v) => double.tryParse(v ?? '') == null
                              ? AppStrings.t('رقم', 'Number', 'Nombre')
                              : null,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: AppTextField(
                          controller: _stock,
                          label: AppStrings.t('المخزون', 'Stock', 'Stock'),
                          icon: Icons.inventory_2_outlined,
                          keyboardType: TextInputType.number,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),

                  _sectionLabel(AppStrings.t('الفئة', 'Category', 'Catégorie')),
                  const SizedBox(height: 8),
                  _buildCategoryDropdown(),

                  if (widget.stores.isNotEmpty) ...[
                    const SizedBox(height: 16),
                    _sectionLabel(
                      AppStrings.t('المتاجر', 'Stores', 'Boutiques'),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: widget.stores.map((s) {
                        final selected = _selectedStoreIds.contains(s.id);
                        return FilterChip(
                          selected: selected,
                          label: Text('${s.icon} ${s.title}'),
                          onSelected: (v) {
                            setState(() {
                              if (v) {
                                _selectedStoreIds.add(s.id);
                              } else {
                                _selectedStoreIds.remove(s.id);
                              }
                            });
                          },
                          selectedColor: _storeColor.withValues(alpha: 0.2),
                          checkmarkColor: _storeColor,
                        );
                      }).toList(),
                    ),
                  ],

                  const SizedBox(height: 12),
                  SwitchListTile(
                    value: _featured,
                    onChanged: (v) => setState(() => _featured = v),
                    contentPadding: EdgeInsets.zero,
                    activeColor: Colors.amber,
                    title: SafeRow(
                      children: [
                        const Icon(Icons.star_rounded, color: Colors.amber),
                        const SizedBox(width: 8),
                        Text(AppStrings.t('منتج مميز', 'Featured', 'À la une')),
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),
                  AppButton(
                    label: _isEdit
                        ? AppStrings.t('تحديث', 'Update', 'Mettre à jour')
                        : AppStrings.t('إضافة', 'Add', 'Ajouter'),
                    icon: _isEdit ? Icons.save_rounded : Icons.add_rounded,
                    color: _storeColor,
                    loading: _saving,
                    onPressed: _save,
                  ),
                ],
              ),
            ),
          ),

          if (_saving && _savingStage.isNotEmpty)
            Positioned.fill(
              child: Container(
                color: Colors.black.withValues(alpha: 0.55),
                alignment: Alignment.center,
                child: Container(
                  padding: const EdgeInsets.all(24),
                  margin: const EdgeInsets.symmetric(horizontal: 40),
                  decoration: BoxDecoration(
                    color: _surface,
                    borderRadius: BorderRadius.circular(AppRadius.lg),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      SizedBox(
                        width: 36,
                        height: 36,
                        child: CircularProgressIndicator(
                          strokeWidth: 3,
                          color: _storeColor,
                        ),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        _savingStage,
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                          color: _textPrimary,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _sectionLabel(String text) {
    return SafeRow(
      children: [
        Container(
          width: 4,
          height: 16,
          decoration: BoxDecoration(
            color: _storeColor,
            borderRadius: BorderRadius.circular(2),
          ),
        ),
        const SizedBox(width: 8),
        Text(
          text,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w900,
            color: _textPrimary,
          ),
        ),
      ],
    );
  }

  Widget _buildCategoryDropdown() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      decoration: BoxDecoration(
        color: _surfaceAlt,
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: _border),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: _category,
          isExpanded: true,
          icon: Icon(Icons.arrow_drop_down, color: _textSecondary),
          dropdownColor: _surface,
          items: kStoreCategories.map((c) {
            return DropdownMenuItem<String>(
              value: c.key,
              child: Row(
                children: [
                  Text(c.icon, style: const TextStyle(fontSize: 20)),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          c.label,
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: _textPrimary,
                          ),
                        ),
                        Text(
                          c.description,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(fontSize: 10, color: _textHint),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            );
          }).toList(),
          onChanged: (v) {
            if (v != null) setState(() => _category = v);
          },
        ),
      ),
    );
  }
}
