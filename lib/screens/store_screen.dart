import 'package:flutter/material.dart';
import '../core/tracking_manager.dart';
import '../models/category_model.dart';
import '../models/product_model.dart';
import '../services/store_service.dart';
import '../services/wishlist_service.dart';
import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';
import '../widgets/common/app_error.dart';
import '../widgets/common/app_loader.dart';
import '../widgets/store/cart_fab.dart';
import '../widgets/store/store_product_card.dart';
import '../widgets/store/store_search_bar.dart';
import 'cart_screen.dart';
import 'product_details_screen.dart';

class StoreScreen extends StatefulWidget {
  final String category;

  const StoreScreen({super.key, required this.category});

  @override
  State<StoreScreen> createState() => _StoreScreenState();
}

class _StoreScreenState extends State<StoreScreen> {
  final _searchCtrl = TextEditingController();

  List<ProductModel> _products = [];
  List<ProductModel> _displayed = [];

  bool _loading = true;
  String? _error;
  String _searchQuery = '';

  final Set<int> _addingIds = {};
  final Set<int> _favoriteIds = {};
  int _cartCount = 0;

  StoreCategory? get _cat => categoryByKey(widget.category);

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    final products =
        await StoreService.fetchProductsByCategory(widget.category);
    final cartCount = await StoreService.fetchCartCount();
    final wishlistIds = await WishlistService.fetchWishlistIds();

    if (!mounted) return;
    setState(() {
      _products = products;
      _displayed = _applySearch(products);
      _cartCount = cartCount;
      _favoriteIds
        ..clear()
        ..addAll(wishlistIds);
      _loading = false;
    });

    TrackingManager.trackScreen('StoreScreen(${widget.category})');
  }

  List<ProductModel> _applySearch(List<ProductModel> list) {
    if (_searchQuery.isEmpty) return list;
    final q = _searchQuery.toLowerCase();
    return list
        .where((p) =>
            p.name.toLowerCase().contains(q) ||
            p.description.toLowerCase().contains(q))
        .toList();
  }

  void _onSearch(String v) {
    setState(() {
      _searchQuery = v.trim();
      _displayed = _applySearch(_products);
    });
  }

  Future<void> _addToCart(ProductModel p) async {
    if (_addingIds.contains(p.id)) return;

    setState(() => _addingIds.add(p.id));
    TrackingManager.trackClick(
        'store_add_to_cart_${p.id}', p.name, 'StoreScreen');

    final res = await StoreService.addToCart(productId: p.id);

    if (!mounted) return;
    setState(() => _addingIds.remove(p.id));

    final ok = res['success'] == true;
    if (ok) {
      setState(() => _cartCount++);
      TrackingManager.trackEvent('add_to_cart', screen: 'StoreScreen');
    }

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          ok
              ? '✅ تمت إضافة "${p.name}" للسلة'
              : '❌ ${res['message'] ?? 'فشل الإضافة'}',
        ),
        duration: const Duration(seconds: 2),
        behavior: SnackBarBehavior.floating,
        backgroundColor: ok ? AppColors.success : AppColors.error,
      ),
    );
  }

  Future<void> _toggleFavorite(ProductModel p) async {
    final isFav = _favoriteIds.contains(p.id);

    // تحديث فوري
    setState(() {
      if (isFav) {
        _favoriteIds.remove(p.id);
      } else {
        _favoriteIds.add(p.id);
      }
    });

    TrackingManager.trackClick(
        'store_favorite_${p.id}', p.name, 'StoreScreen');

    final res = isFav
        ? await WishlistService.remove(p.id)
        : await WishlistService.add(p.id);

    if (!mounted) return;

    final ok = res['success'] == true;
    if (!ok) {
      // إرجاع الحالة عند الفشل
      setState(() {
        if (isFav) {
          _favoriteIds.add(p.id);
        } else {
          _favoriteIds.remove(p.id);
        }
      });
    }

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          ok
              ? (isFav ? '💔 أُزيل من المفضلة' : '❤️ أُضيف للمفضلة')
              : '❌ ${res['message'] ?? 'فشل'}',
        ),
        duration: const Duration(seconds: 1),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Future<void> _openDetails(ProductModel p) async {
    TrackingManager.trackClick(
        'store_product_${p.id}', p.name, 'StoreScreen');
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => ProductDetailsScreen(product: p)),
    );
    // تحديث بعد العودة (قد تتغيّر المفضلة)
    if (!mounted) return;
    final wishlistIds = await WishlistService.fetchWishlistIds();
    if (mounted) {
      setState(() {
        _favoriteIds
          ..clear()
          ..addAll(wishlistIds);
      });
    }
  }

  Future<void> _openCart() async {
    TrackingManager.trackClick('store_open_cart', 'السلة', 'StoreScreen');
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const CartScreen()),
    );
    if (!mounted) return;
    final count = await StoreService.fetchCartCount();
    if (mounted) setState(() => _cartCount = count);
  }

  @override
  Widget build(BuildContext context) {
    final cat = _cat;
    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: AppBar(
        title: Row(
          children: [
            Text(cat?.icon ?? '🛍️', style: const TextStyle(fontSize: 18)),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                cat?.label ?? 'المتجر',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 17),
              ),
            ),
          ],
        ),
        backgroundColor: AppColors.store,
        foregroundColor: Colors.white,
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
                    color: AppColors.store,
                    onRefresh: _load,
                    child: _buildContent(),
                  ),
      ),
    );
  }

  Widget _buildContent() {
    return CustomScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      slivers: [
        // Search
        SliverToBoxAdapter(
          child: StoreSearchBar(
            controller: _searchCtrl,
            onChanged: _onSearch,
          ),
        ),

        // Count row
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 8),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: AppColors.store.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    '${_displayed.length} منتج',
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: AppColors.store,
                    ),
                  ),
                ),
                const Spacer(),
                if (_searchQuery.isNotEmpty)
                  TextButton.icon(
                    onPressed: () {
                      _searchCtrl.clear();
                      _onSearch('');
                    },
                    icon: const Icon(Icons.close_rounded, size: 14),
                    label: const Text('مسح',
                        style: TextStyle(fontSize: 11)),
                    style: TextButton.styleFrom(
                      foregroundColor: AppColors.textSecondary,
                    ),
                  ),
              ],
            ),
          ),
        ),

        // Grid / Empty
        if (_displayed.isEmpty)
          SliverFillRemaining(
            hasScrollBody: false,
            child: _buildEmpty(),
          )
        else
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 100),
            sliver: SliverGrid(
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
                mainAxisExtent: 300,
              ),
              delegate: SliverChildBuilderDelegate(
                (_, i) {
                  final p = _displayed[i];
                  return StoreProductCard(
                    product: p,
                    onTap: () => _openDetails(p),
                    onAddToCart: () => _addToCart(p),
                    onToggleFavorite: () => _toggleFavorite(p),
                    adding: _addingIds.contains(p.id),
                    isFavorite: _favoriteIds.contains(p.id),
                  );
                },
                childCount: _displayed.length,
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildEmpty() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 80, height: 80,
              decoration: BoxDecoration(
                color: AppColors.store.withValues(alpha: 0.08),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.inventory_2_outlined,
                  size: 40, color: AppColors.store),
            ),
            const SizedBox(height: 16),
            Text(
              _searchQuery.isNotEmpty
                  ? '🔍 لا توجد نتائج مطابقة'
                  : '📭 لا توجد منتجات في هذا المتجر',
              textAlign: TextAlign.center,
              style: AppTextStyles.title.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}