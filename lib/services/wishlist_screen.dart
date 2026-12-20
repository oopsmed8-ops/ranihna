import 'package:flutter/material.dart';
import '../core/tracking_manager.dart';
import '../models/product_model.dart';
import '../services/store_service.dart';
import '../services/wishlist_service.dart';
import '../theme/app_colors.dart';
import '../theme/app_radius.dart';
import '../theme/app_text_styles.dart';
import '../widgets/common/app_empty.dart';
import '../widgets/common/app_error.dart';
import '../widgets/common/app_loader.dart';
import '../widgets/store/store_product_card.dart';
import 'product_details_screen.dart';
import '../core/localized_text.dart';

class WishlistScreen extends StatefulWidget {
  const WishlistScreen({super.key});

  @override
  State<WishlistScreen> createState() => _WishlistScreenState();
}

class _WishlistScreenState extends State<WishlistScreen> {
  List<ProductModel> _items = [];
  bool _loading = true;
  String? _error;

  final Set<int> _addingIds = {};

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    final list = await WishlistService.fetchWishlist();

    if (!mounted) return;
    setState(() {
      _items = list;
      _loading = false;
    });

    TrackingManager.trackScreen('WishlistScreen');
  }

  Future<void> _remove(ProductModel p) async {
    TrackingManager.trackClick(
        'wishlist_remove_${p.id}', p.name, 'WishlistScreen');

    final res = await WishlistService.remove(p.id);
    if (!mounted) return;

    final ok = res['success'] == true;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          ok ? '💔 أُزيل من المفضلة' : '❌ ${res['message'] ?? 'فشل'}',
        ),
        duration: const Duration(seconds: 1),
        behavior: SnackBarBehavior.floating,
      ),
    );

    if (ok) _load();
  }

  Future<void> _addToCart(ProductModel p) async {
    if (_addingIds.contains(p.id)) return;

    setState(() => _addingIds.add(p.id));
    TrackingManager.trackClick(
        'wishlist_add_cart_${p.id}', p.name, 'WishlistScreen');

    final res = await StoreService.addToCart(productId: p.id);

    if (!mounted) return;
    setState(() => _addingIds.remove(p.id));

    final ok = res['success'] == true;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          ok
              ? '✅ تمت إضافة "${p.name}" للسلة'
              : '❌ ${res['message'] ?? 'فشل'}',
        ),
        duration: const Duration(seconds: 2),
        behavior: SnackBarBehavior.floating,
        backgroundColor: ok ? AppColors.success : AppColors.error,
      ),
    );
  }

  void _openDetails(ProductModel p) {
    TrackingManager.trackClick(
        'wishlist_product_${p.id}', p.name, 'WishlistScreen');
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => ProductDetailsScreen(product: p)),
    ).then((_) => _load());
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        title: const LText('❤️ المفضلة'),
        backgroundColor: AppColors.error,
        foregroundColor: Colors.white,
        actions: [
          if (_items.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(left: 12, right: 8),
              child: Center(
                child: Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    '${_items.length}',
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
      body: SafeArea(
        child: _loading
            ? const AppLoader()
            : _error != null
                ? AppError(message: _error!, onRetry: _load)
                : RefreshIndicator(
                    color: AppColors.error,
                    onRefresh: _load,
                    child: _items.isEmpty ? _buildEmpty() : _buildGrid(),
                  ),
      ),
    );
  }

  Widget _buildEmpty() {
    return ListView(
      children: const [
        SizedBox(height: 120),
        AppEmpty(
          message: '💔 لا توجد منتجات في المفضلة\nاضغط ❤️ على المنتجات لإضافتها',
          icon: Icons.favorite_border_rounded,
        ),
      ],
    );
  }

  Widget _buildGrid() {
    return GridView.builder(
      padding: const EdgeInsets.all(12),
      physics: const AlwaysScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: 12,
        mainAxisSpacing: 12,
        mainAxisExtent: 300,
      ),
      itemCount: _items.length,
      itemBuilder: (_, i) {
        final p = _items[i];
        return StoreProductCard(
          product: p,
          onTap: () => _openDetails(p),
          onAddToCart: () => _addToCart(p),
          onToggleFavorite: () => _remove(p),
          adding: _addingIds.contains(p.id),
          isFavorite: true,
        );
      },
    );
  }
}