import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';

import '../core/app_strings.dart';
import '../core/app_locale.dart';
import '../core/tracking_manager.dart';
import '../core/wishlist_notifier.dart';
import '../models/category_model.dart';
import '../models/product_filter_model.dart';
import '../models/product_model.dart';
import '../services/product_filter_service.dart';
import '../services/store_service.dart';
import '../theme/app_colors.dart';
import '../theme/app_radius.dart';
import '../widgets/common/app_error.dart';
import '../widgets/common/app_loader.dart';
import '../widgets/store/cart_fab.dart';
import '../widgets/store/store_product_card.dart';
import 'cart_screen.dart';
import 'product_details_screen.dart';

import 'package:test_flutter/widgets/common/safe_row.dart';
class StoreScreen extends StatefulWidget {
  final String? category;
  final int? sectionId;
  final String? sectionTitle;
  final String? sectionIcon;

  const StoreScreen({
    super.key,
    this.category,
    this.sectionId,
    this.sectionTitle,
    this.sectionIcon,
  });

  @override
  State<StoreScreen> createState() => _StoreScreenState();
}

class _StoreScreenState extends State<StoreScreen> {
  static const int _pageSize = 20;

  final _scrollCtrl = ScrollController();
  final _searchCtrl = TextEditingController();

  // Products
  List<ProductModel> _allProducts = [];
  List<ProductModel> _filteredProducts = [];
  List<ProductModel> _gridProducts = [];

  // Filters
  List<ProductFilterModel> _filters = [];
  String _selectedFilterKey = 'all';
  String _selectedSortType = 'default';

  bool _loading = true;
  bool _loadingMore = false;
  bool _hasMore = true;
  int _offset = 0;
  String? _error;

  String _searchQuery = '';

  final Set<int> _addingIds = {};
  int _cartCount = 0;

  @override
  void initState() {
    super.initState();
    _scrollCtrl.addListener(_onScroll);
    _load();

    // ✅ الاستماع لتغييرات المفضلة
    WishlistNotifier.instance.addListener(_onWishlistChanged);
  }

  @override
  void dispose() {
    _scrollCtrl.dispose();
    _searchCtrl.dispose();
    WishlistNotifier.instance.removeListener(_onWishlistChanged);
    super.dispose();
  }

  void _onWishlistChanged() {
    if (mounted) setState(() {});
  }

  // ============================================================
  // Theme
  // ============================================================
  ColorScheme get _cs => Theme.of(context).colorScheme;
  bool get _isDark => Theme.of(context).brightness == Brightness.dark;
  Color get _textPrimary => _cs.onSurface;
  Color get _textSecondary => _cs.onSurfaceVariant;
  Color get _textHint => _cs.onSurfaceVariant.withValues(alpha: .55);
  Color get _border => _cs.outlineVariant.withValues(alpha: .5);

  // ============================================================
  // Computed
  // ============================================================
  StoreCategory? get _cat =>
      widget.category != null ? categoryByKey(widget.category!) : null;

  String get _displayTitle =>
      widget.sectionTitle ??
      _cat?.label ??
      AppStrings.t('كل المنتجات', 'All products', 'Tous les produits');

  String get _displayIcon => widget.sectionIcon ?? _cat?.icon ?? '🛍️';

  bool get _hasActiveFilter =>
      _selectedFilterKey != 'all' || _searchQuery.isNotEmpty;

  // ============================================================
  // Scroll
  // ============================================================
  void _onScroll() {
    if (!_scrollCtrl.hasClients) return;
    final threshold = _scrollCtrl.position.maxScrollExtent - 500;
    if (_scrollCtrl.position.pixels >= threshold) _loadMore();
  }

  // ============================================================
  // Fetch
  // ============================================================
  Future<List<ProductModel>> _fetchProducts() async {
    if (widget.sectionId != null) {
      return await StoreService.fetchSectionProducts(widget.sectionId!);
    }
    if (widget.category != null) {
      return await StoreService.fetchProductsByCategory(widget.category!);
    }
    return await StoreService.fetchAllProducts();
  }

  Future<List<ProductFilterModel>> _fetchFilters() async {
    try {
      return await ProductFilterService.fetchActive();
    } catch (_) {
      return [];
    }
  }

  // ============================================================
  // Load
  // ============================================================
  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
      _offset = 0;
      _hasMore = true;
    });

    final results = await Future.wait([
      _fetchProducts(),
      StoreService.fetchCartCount(),
      _fetchFilters(),
    ]);

    if (!mounted) return;

    final products = results[0] as List<ProductModel>;
    final cartCount = results[1] as int;
    final filters = results[2] as List<ProductFilterModel>;

    if (filters.isEmpty) {
      filters.add(
        ProductFilterModel(
          id: 0,
          key: 'all',
          label: AppStrings.t('📦 الكل', '📦 All', '📦 Tous'),
          icon: '📦',
          sortType: 'default',
          isActive: true,
          displayOrder: 0,
          createdAt: '',
        ),
      );
    }

    setState(() {
      _filters = filters;
      _allProducts = products;
      _cartCount = cartCount;
      _loading = false;
    });

    _applyFilters();

    TrackingManager.trackScreen('StoreScreen($_displayTitle)');
  }

  Future<void> _loadMore() async {
    if (_loadingMore || !_hasMore || _loading) return;
    setState(() => _loadingMore = true);

    await Future.delayed(const Duration(milliseconds: 100));

    if (!mounted) return;
    setState(() {
      final next = _filteredProducts.skip(_offset).take(_pageSize).toList();
      _gridProducts = [..._gridProducts, ...next];
      _offset += next.length;
      _hasMore = _offset < _filteredProducts.length;
      _loadingMore = false;
    });
  }

  Future<void> _refresh() async {
    await _load();
  }

  // ============================================================
  // Filters
  // ============================================================
  void _applySearch(String q) {
    _searchQuery = q.trim().toLowerCase();
    _applyFilters();
  }

  void _selectFilter(ProductFilterModel f) {
    setState(() {
      _selectedFilterKey = f.key;
      _selectedSortType = f.sortType;
    });
    _applyFilters();

    TrackingManager.trackClick('store_filter_${f.key}', f.label, 'StoreScreen');
  }

  void _applyFilters() {
    var list = List<ProductModel>.from(_allProducts);

    if (_searchQuery.isNotEmpty) {
      list = list.where((p) {
        final n = p.name.toLowerCase();
        final d = p.description.toLowerCase();
        return n.contains(_searchQuery) || d.contains(_searchQuery);
      }).toList();
    }

    list = _applySortType(list, _selectedSortType);

    setState(() {
      _filteredProducts = list;
      _gridProducts = list.take(_pageSize).toList();
      _offset = _gridProducts.length;
      _hasMore = _offset < list.length;
    });
  }

  List<ProductModel> _applySortType(List<ProductModel> list, String sortType) {
    final copy = List<ProductModel>.from(list);

    switch (sortType) {
      case 'featured':
        return copy.where((p) => p.isFeatured).toList();

      case 'cheapest':
        copy.sort((a, b) => a.price.compareTo(b.price));
        return copy;

      case 'expensive':
        copy.sort((a, b) => b.price.compareTo(a.price));
        return copy;

      case 'newest':
        copy.sort((a, b) => b.createdAt.compareTo(a.createdAt));
        return copy;

      case 'oldest':
        copy.sort((a, b) => a.createdAt.compareTo(b.createdAt));
        return copy;

      case 'name_asc':
        copy.sort((a, b) => a.name.compareTo(b.name));
        return copy;

      case 'name_desc':
        copy.sort((a, b) => b.name.compareTo(a.name));
        return copy;

      case 'stock_desc':
        copy.sort((a, b) => b.stock.compareTo(a.stock));
        return copy;

      case 'stock_asc':
        copy.sort((a, b) => a.stock.compareTo(b.stock));
        return copy;

      case 'default':
      default:
        return copy;
    }
  }

  // ============================================================
  // Actions
  // ============================================================
  Future<void> _addToCart(ProductModel p) async {
    if (_addingIds.contains(p.id)) return;
    setState(() => _addingIds.add(p.id));

    final res = await StoreService.addToCart(productId: p.id);

    if (!mounted) return;
    setState(() => _addingIds.remove(p.id));

    final ok = res['success'] == true;
    if (ok) setState(() => _cartCount++);

    _snack(
      ok
          ? AppStrings.t(
              'تمت الإضافة للسلة',
              'Added to cart',
              'Ajouté au panier',
            )
          : (res['message']?.toString() ??
                AppStrings.t('فشل', 'Failed', 'Échec')),
      isError: !ok,
    );
  }

  /// ✅ يستخدم WishlistNotifier (المصدر الواحد)
  Future<void> _toggleFavorite(ProductModel p) async {
    final res = await WishlistNotifier.instance.toggle(p.id);

    if (!mounted) return;

    if (res['success'] != true) {
      _snack(
        res['message']?.toString() ?? AppStrings.t('فشل', 'Failed', 'Échec'),
        isError: true,
      );
    }
  }

  Future<void> _openDetails(ProductModel p) async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => ProductDetailsScreen(product: p)),
    );
    if (mounted) {
      // ✅ لا حاجة لجلب favorites — الـ notifier يُحدّث نفسه
      setState(() {});
    }
  }

  Future<void> _openCart() async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const CartScreen()),
    );
    if (!mounted) return;
    final count = await StoreService.fetchCartCount();
    if (mounted) setState(() => _cartCount = count);
  }

  void _snack(String msg, {bool isError = false}) {
    if (!mounted || msg.isEmpty) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        behavior: SnackBarBehavior.floating,
        backgroundColor: isError ? _cs.error : _cs.primary,
        duration: const Duration(seconds: 2),
      ),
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
        backgroundColor: _cs.surface,
        appBar: AppBar(
          title: Row(
            children: [
              Text(_displayIcon, style: const TextStyle(fontSize: 18)),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  _displayTitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: _cs.onSurface,
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
          backgroundColor: _cs.surface,
          foregroundColor: _cs.onSurface,
          surfaceTintColor: Colors.transparent,
          elevation: 0,
          iconTheme: IconThemeData(color: _cs.onSurface),
          bottom: PreferredSize(
            preferredSize: const Size.fromHeight(1),
            child: Container(
              height: 1,
              color: _cs.outlineVariant.withValues(alpha: .4),
            ),
          ),
        ),
        floatingActionButton: _loading
            ? null
            : CartFab(count: _cartCount, onTap: _openCart),
        body: SafeArea(
          child: _loading
              ? const AppLoader()
              : _error != null
              ? AppError(message: _error!, onRetry: _load)
              : RefreshIndicator(
                  color: _cs.primary,
                  onRefresh: _refresh,
                  child: CustomScrollView(
                    controller: _scrollCtrl,
                    physics: const AlwaysScrollableScrollPhysics(),
                    slivers: [
                      SliverToBoxAdapter(child: _buildSearchBar()),

                      if (_filters.isNotEmpty)
                        SliverToBoxAdapter(child: _buildDynamicFilterChips()),

                      if (!_hasActiveFilter)
                        SliverToBoxAdapter(child: _buildHorizontalSections()),

                      SliverToBoxAdapter(child: _buildAllProductsHeader()),

                      if (_gridProducts.isEmpty)
                        SliverFillRemaining(
                          hasScrollBody: false,
                          child: _buildEmpty(),
                        )
                      else
                        SliverPadding(
                          padding: const EdgeInsets.fromLTRB(16, 0, 16, 100),
                          sliver: SliverGrid(
                            gridDelegate:
                                const SliverGridDelegateWithFixedCrossAxisCount(
                                  crossAxisCount: 2,
                                  crossAxisSpacing: 12,
                                  mainAxisSpacing: 12,
                                  mainAxisExtent: 300,
                                ),
                            delegate: SliverChildBuilderDelegate(
                              (_, i) => _buildGridCard(_gridProducts[i]),
                              childCount: _gridProducts.length,
                            ),
                          ),
                        ),

                      if (_loadingMore)
                        const SliverToBoxAdapter(
                          child: Padding(
                            padding: EdgeInsets.symmetric(vertical: 20),
                            child: Center(
                              child: SizedBox(
                                width: 28,
                                height: 28,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2.5,
                                ),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
        ),
      ),
    );
  }

  // ============================================================
  // Search Bar
  // ============================================================
  Widget _buildSearchBar() {
    return Container(
      color: _cs.surface,
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
      child: TextField(
        controller: _searchCtrl,
        onChanged: _applySearch,
        decoration: InputDecoration(
          hintText: AppStrings.t(
            'ابحث في $_displayTitle...',
            'Search in $_displayTitle...',
            'Rechercher dans $_displayTitle...',
          ),
          prefixIcon: Icon(Icons.search_rounded, color: _cs.primary),
          suffixIcon: _searchCtrl.text.isNotEmpty
              ? IconButton(
                  icon: const Icon(Icons.close_rounded),
                  onPressed: () {
                    _searchCtrl.clear();
                    _applySearch('');
                  },
                )
              : null,
          filled: true,
          fillColor: _cs.surfaceContainerHighest,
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

  // ============================================================
  // Filter Chips
  // ============================================================
  Widget _buildDynamicFilterChips() {
    return Container(
      color: _cs.surface,
      padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: _filters.map((f) {
            final selected = _selectedFilterKey == f.key;
            return Padding(
              padding: const EdgeInsets.only(left: 6),
              child: ChoiceChip(
                selected: selected,
                label: Text(
                  f.label,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: selected ? _cs.primary : _cs.onSurface,
                  ),
                ),
                onSelected: (_) => _selectFilter(f),
                selectedColor: _cs.primary.withValues(alpha: .15),
                backgroundColor: _cs.surfaceContainerHighest,
                showCheckmark: false,
                side: BorderSide(
                  color: selected
                      ? _cs.primary.withValues(alpha: .4)
                      : _cs.outlineVariant,
                ),
              ),
            );
          }).toList(),
        ),
      ),
    );
  }

  // ============================================================
  // Horizontal Sections
  // ============================================================
  Widget _buildHorizontalSections() {
    if (_allProducts.length < 8) return const SizedBox.shrink();

    final featured = _allProducts.where((p) => p.isFeatured).take(10).toList();

    final cheapest = [..._allProducts]
      ..sort((a, b) => a.price.compareTo(b.price));
    final cheapList = cheapest.take(10).toList();

    final expensive = [..._allProducts]
      ..sort((a, b) => b.price.compareTo(a.price));
    final expensiveList = expensive.take(10).toList();

    return Column(
      children: [
        if (featured.isNotEmpty)
          _buildSection(
            AppStrings.t(
              'الأفضل اختياراً',
              'Top picks',
              'Meilleures sélections',
            ),
            featured,
            _isDark ? const Color(0xFFFFB74D) : const Color(0xFFF57C00),
            Icons.star_rounded,
          ),
        if (cheapList.isNotEmpty)
          _buildSection(
            AppStrings.t('أسعار مناسبة', 'Good prices', 'Bons prix'),
            cheapList,
            _isDark ? const Color(0xFF81C784) : const Color(0xFF43A047),
            Icons.trending_down_rounded,
          ),
        if (expensiveList.isNotEmpty)
          _buildSection(
            AppStrings.t('الفاخرة', 'Premium', 'Premium'),
            expensiveList,
            _isDark ? const Color(0xFFB39DDB) : const Color(0xFF7E57C2),
            Icons.workspace_premium_rounded,
          ),
      ],
    );
  }

  Widget _buildSection(
    String title,
    List<ProductModel> products,
    Color color,
    IconData icon,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 10),
          child: SafeRow(
            children: [
              Container(
                width: 4,
                height: 20,
                decoration: BoxDecoration(
                  color: color,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(width: 8),
              Icon(icon, size: 16, color: color),
              const SizedBox(width: 6),
              Text(
                title,
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                  color: _textPrimary,
                ),
              ),
            ],
          ),
        ),
        SizedBox(
          height: 260,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.symmetric(horizontal: 16),
            itemCount: products.length,
            separatorBuilder: (_, __) => const SizedBox(width: 12),
            itemBuilder: (_, i) => _buildHorizontalCard(products[i]),
          ),
        ),
      ],
    );
  }

  Widget _buildHorizontalCard(ProductModel p) {
    final isFav = WishlistNotifier.instance.isFavorite(p.id);
    final isAdding = _addingIds.contains(p.id);
    final inStock = p.stock > 0;

    final imageUrl = p.mainImages.isNotEmpty
        ? p.mainImages.first
        : (p.imageUrl.isNotEmpty ? p.imageUrl : '');

    return GestureDetector(
      onTap: () => _openDetails(p),
      child: Container(
        width: 160,
        decoration: BoxDecoration(
          color: _cs.surface,
          borderRadius: BorderRadius.circular(AppRadius.lg),
          border: Border.all(color: _border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Stack(
              children: [
                ClipRRect(
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(AppRadius.lg),
                  ),
                  child: AspectRatio(
                    aspectRatio: 1.1,
                    child: imageUrl.isEmpty
                        ? Container(
                            color: _cs.surfaceContainerHighest,
                            child: Icon(
                              Icons.image_outlined,
                              size: 40,
                              color: _textHint,
                            ),
                          )
                        : CachedNetworkImage(
                            imageUrl: imageUrl,
                            fit: BoxFit.cover,
                            placeholder: (_, __) =>
                                Container(color: _cs.surfaceContainerHighest),
                            errorWidget: (_, __, ___) => Container(
                              color: _cs.surfaceContainerHighest,
                              child: Icon(
                                Icons.image_not_supported,
                                color: _textHint,
                              ),
                            ),
                          ),
                  ),
                ),
                if (p.isFeatured)
                  Positioned(
                    top: 6,
                    right: 6,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            Colors.amber.shade400,
                            Colors.orange.shade600,
                          ],
                        ),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.star_rounded,
                            color: Colors.white,
                            size: 10,
                          ),
                          const SizedBox(width: 2),
                          Flexible(child: Text(
                            AppStrings.t('مميز', 'Featured', 'À la une'), maxLines: 1, overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 8,
                              fontWeight: FontWeight.w800,
                            ),
                          )),
                        ],
                      ),
                    ),
                  ),
                Positioned(
                  top: 6,
                  left: 6,
                  child: GestureDetector(
                    onTap: () => _toggleFavorite(p),
                    child: Container(
                      padding: const EdgeInsets.all(5),
                      decoration: BoxDecoration(
                        color: _cs.surface.withValues(alpha: .9),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        isFav
                            ? Icons.favorite_rounded
                            : Icons.favorite_border_rounded,
                        color: isFav ? _cs.error : _textHint,
                        size: 14,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(8, 8, 8, 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(
                      height: 32,
                      child: Text(
                        p.name,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                          color: _textPrimary,
                          height: 1.3,
                        ),
                      ),
                    ),
                    const Spacer(),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            '${p.price.toStringAsFixed(0)} DA',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w800,
                              color: inStock ? _cs.primary : _textHint,
                            ),
                          ),
                        ),
                        GestureDetector(
                          onTap: (isAdding || !inStock)
                              ? null
                              : () => _addToCart(p),
                          child: Container(
                            width: 26,
                            height: 26,
                            decoration: BoxDecoration(
                              color: inStock
                                  ? _cs.primary
                                  : _textHint.withValues(alpha: .3),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: isAdding
                                ? Padding(
                                    padding: const EdgeInsets.all(5),
                                    child: CircularProgressIndicator(
                                      color: _cs.onPrimary,
                                      strokeWidth: 2,
                                    ),
                                  )
                                : Icon(
                                    Icons.add_rounded,
                                    color: inStock ? _cs.onPrimary : _textHint,
                                    size: 16,
                                  ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ============================================================
  // Header
  // ============================================================
  Widget _buildAllProductsHeader() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 10),
      child: Row(
        children: [
          Container(
            width: 4,
            height: 20,
            decoration: BoxDecoration(
              color: _cs.primary,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              _searchQuery.isNotEmpty
                  ? AppStrings.t('نتائج البحث', 'Search results', 'Résultats')
                  : _selectedFilterKey != 'all'
                  ? _selectedFilterLabel()
                  : AppStrings.t(
                      'كل المنتجات',
                      'All products',
                      'Tous les produits',
                    ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w800,
                color: _textPrimary,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
            decoration: BoxDecoration(
              color: _cs.primary.withValues(alpha: .12),
              borderRadius: BorderRadius.circular(999),
            ),
            child: Text(
              '${_filteredProducts.length}',
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w800,
                color: _cs.primary,
              ),
            ),
          ),
        ],
      ),
    );
  }

  String _selectedFilterLabel() {
    if (_selectedFilterKey == 'all') {
      return AppStrings.t('كل المنتجات', 'All products', 'Tous');
    }
    try {
      return _filters.firstWhere((f) => f.key == _selectedFilterKey).label;
    } catch (_) {
      return AppStrings.t('المنتجات', 'Products', 'Produits');
    }
  }

  // ============================================================
  // Grid Card
  // ============================================================
  Widget _buildGridCard(ProductModel p) {
    return StoreProductCard(
      product: p,
      onTap: () => _openDetails(p),
      onAddToCart: () => _addToCart(p),
      onToggleFavorite: () => _toggleFavorite(p),
      adding: _addingIds.contains(p.id),
      isFavorite: WishlistNotifier.instance.isFavorite(p.id),
    );
  }

  // ============================================================
  // Empty
  // ============================================================
  Widget _buildEmpty() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                color: _cs.primary.withValues(alpha: .08),
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.inventory_2_outlined,
                size: 40,
                color: _cs.primary,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              _searchQuery.isNotEmpty
                  ? AppStrings.t(
                      'لا توجد نتائج مطابقة',
                      'No matching results',
                      'Aucun résultat',
                    )
                  : _selectedFilterKey != 'all'
                  ? AppStrings.t(
                      'لا توجد منتجات مطابقة للفلتر',
                      'No products match the filter',
                      'Aucun produit ne correspond',
                    )
                  : AppStrings.t(
                      'لا توجد منتجات في هذا القسم',
                      'No products in this section',
                      'Aucun produit dans cette section',
                    ),
              textAlign: TextAlign.center,
              style: TextStyle(
                fontWeight: FontWeight.w700,
                color: _textSecondary,
                fontSize: 14,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
