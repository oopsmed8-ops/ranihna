import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';

import '../core/app_strings.dart';
import '../core/app_locale.dart';
import '../core/tracking_manager.dart';
import '../core/wishlist_notifier.dart';
import '../models/product_model.dart';
import '../services/store_service.dart';
import '../services/wishlist_service.dart';
import '../theme/app_colors.dart';
import '../theme/app_radius.dart';
import '../widgets/common/app_empty.dart';
import '../widgets/common/app_error.dart';
import '../widgets/common/app_loader.dart';
import 'product_details_screen.dart';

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
  final Set<int> _removingIds = {};

  @override
  void initState() {
    super.initState();
    _load();
    WishlistNotifier.instance.addListener(_onNotifierChanged);
  }

  @override
  void dispose() {
    WishlistNotifier.instance.removeListener(_onNotifierChanged);
    super.dispose();
  }

  void _onNotifierChanged() {
    if (!mounted) return;
    // إزالة المنتجات التي أُزيلت من الـ notifier (من شاشات أخرى)
    final notifierIds = WishlistNotifier.instance.ids;
    final toRemove = _items
        .where((p) => !notifierIds.contains(p.id))
        .map((p) => p.id)
        .toList();

    if (toRemove.isNotEmpty) {
      setState(() {
        _items.removeWhere((p) => toRemove.contains(p.id));
      });
    }
  }

  // ============================================================
  ColorScheme get _cs => Theme.of(context).colorScheme;
  bool get _isDark => Theme.of(context).brightness == Brightness.dark;
  Color get _textPrimary => _cs.onSurface;
  Color get _textHint => _cs.onSurfaceVariant.withValues(alpha: .55);
  Color get _border => _cs.outlineVariant.withValues(alpha: .5);

  // ============================================================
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

    // ✅ زامن الـ notifier
    await WishlistNotifier.instance.load(force: true);

    TrackingManager.trackScreen('WishlistScreen');
  }

  // ============================================================
  Future<void> _remove(ProductModel p) async {
    if (_removingIds.contains(p.id)) return;

    TrackingManager.trackClick(
      'wishlist_remove_${p.id}',
      p.name,
      'WishlistScreen',
    );

    setState(() => _removingIds.add(p.id));

    // ✅ استخدم الـ notifier (optimistic + rollback)
    final res = await WishlistNotifier.instance.remove(p.id);

    if (!mounted) return;

    setState(() => _removingIds.remove(p.id));

    if (res['success'] == true) {
      setState(() => _items.removeWhere((x) => x.id == p.id));
      _snack(
        AppStrings.t(
          'أُزيل من المفضلة',
          'Removed from wishlist',
          'Retiré des favoris',
        ),
      );
    } else {
      _snack(
        res['message']?.toString() ?? AppStrings.t('فشل', 'Failed', 'Échec'),
        isError: true,
      );
    }
  }

  Future<void> _addToCart(ProductModel p) async {
    if (_addingIds.contains(p.id)) return;
    setState(() => _addingIds.add(p.id));

    final res = await StoreService.addToCart(productId: p.id);

    if (!mounted) return;
    setState(() => _addingIds.remove(p.id));

    final ok = res['success'] == true;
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

  void _openDetails(ProductModel p) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => ProductDetailsScreen(product: p)),
    ).then((_) => _load());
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
  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: AppLocaleController.instance.direction,
      child: Scaffold(
        backgroundColor: _cs.surface,
        appBar: AppBar(
          leading: const BackButton(),
          title: Text(
            AppStrings.t('المفضلة', 'Wishlist', 'Favoris'),
            style: TextStyle(fontWeight: FontWeight.w900, color: _cs.onSurface),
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
          actions: [
            if (_items.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(left: 8, right: 12),
                child: Center(
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: _cs.error.withValues(alpha: .12),
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(
                        color: _cs.error.withValues(alpha: .25),
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.favorite_rounded,
                          size: 12,
                          color: _cs.error,
                        ),
                        const SizedBox(width: 4),
                        Flexible(child: Text(
                          '${_items.length}', maxLines: 1, overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: _cs.error,
                            fontWeight: FontWeight.w800,
                            fontSize: 12,
                          ),
                        )),
                      ],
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
                  color: _cs.primary,
                  onRefresh: _load,
                  child: _items.isEmpty ? _buildEmpty() : _buildGrid(),
                ),
        ),
      ),
    );
  }

  // ============================================================
  Widget _buildEmpty() {
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      children: [
        const SizedBox(height: 120),
        AppEmpty(
          message: AppStrings.t(
            'لا توجد منتجات في المفضلة\nاضغط على القلب في أي منتج لإضافته',
            'No products in your wishlist\nTap the heart on any product to add it',
            'Aucun produit dans les favoris\nAppuyez sur le cœur pour ajouter',
          ),
          icon: Icons.favorite_border_rounded,
        ),
      ],
    );
  }

  Widget _buildGrid() {
    return GridView.builder(
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 100),
      physics: const AlwaysScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: 12,
        mainAxisSpacing: 12,
        mainAxisExtent: 310,
      ),
      itemCount: _items.length,
      itemBuilder: (_, i) => _buildCard(_items[i]),
    );
  }

  // ============================================================
  Widget _buildCard(ProductModel p) {
    final removing = _removingIds.contains(p.id);
    final adding = _addingIds.contains(p.id);

    // ✅ stock الحقيقي بعد جلب التفاصيل
    final stock = p.stock;
    final inStock = stock > 0;
    final lowStock = stock > 0 && stock <= 5;

    final imageUrl = p.mainImages.isNotEmpty
        ? p.mainImages.first
        : (p.imageUrl.isNotEmpty ? p.imageUrl : '');

    return AnimatedOpacity(
      duration: const Duration(milliseconds: 250),
      opacity: removing ? .4 : 1.0,
      child: Container(
        decoration: BoxDecoration(
          color: _cs.surface,
          borderRadius: BorderRadius.circular(AppRadius.lg),
          border: Border.all(
            color: _isDark ? _border : AppColors.border.withValues(alpha: .65),
          ),
          boxShadow: _isDark
              ? null
              : [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: .05),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  ),
                ],
        ),
        clipBehavior: Clip.antiAlias,
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: removing ? null : () => _openDetails(p),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Stack(
                  children: [
                    AspectRatio(
                      aspectRatio: 1.1,
                      child: imageUrl.isEmpty
                          ? Container(
                              color: _cs.surfaceContainerHighest,
                              alignment: Alignment.center,
                              child: Icon(
                                Icons.image_outlined,
                                size: 44,
                                color: _textHint,
                              ),
                            )
                          : CachedNetworkImage(
                              imageUrl: imageUrl,
                              fit: BoxFit.cover,
                              placeholder: (_, __) => Container(
                                color: _cs.surfaceContainerHighest,
                                alignment: Alignment.center,
                                child: const SizedBox(
                                  width: 24,
                                  height: 24,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                ),
                              ),
                              errorWidget: (_, __, ___) => Container(
                                color: _cs.surfaceContainerHighest,
                                alignment: Alignment.center,
                                child: Icon(
                                  Icons.broken_image_rounded,
                                  size: 32,
                                  color: _textHint,
                                ),
                              ),
                            ),
                    ),

                    // ── زر الحذف ──
                    Positioned(
                      top: 8,
                      left: 8,
                      child: Material(
                        color: _cs.surface.withValues(alpha: .95),
                        shape: const CircleBorder(),
                        child: InkWell(
                          customBorder: const CircleBorder(),
                          onTap: removing ? null : () => _remove(p),
                          child: Padding(
                            padding: const EdgeInsets.all(6),
                            child: removing
                                ? SizedBox(
                                    width: 16,
                                    height: 16,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: _cs.error,
                                    ),
                                  )
                                : Icon(
                                    Icons.favorite_rounded,
                                    color: _cs.error,
                                    size: 18,
                                  ),
                          ),
                        ),
                      ),
                    ),

                    // ── مميز ──
                    if (p.isFeatured)
                      Positioned(
                        top: 8,
                        right: 8,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: _isDark
                                  ? [
                                      const Color(0xFFFFB74D),
                                      const Color(0xFFF57C00),
                                    ]
                                  : [
                                      const Color(0xFFFFD54F),
                                      const Color(0xFFFFA000),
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
                                  fontSize: 9,
                                  fontWeight: FontWeight.w800,
                                ),
                              )),
                            ],
                          ),
                        ),
                      ),

                    // ── نفذ ──
                    if (!inStock)
                      Positioned(
                        bottom: 8,
                        right: 8,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: _cs.error,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            AppStrings.t('نفذ', 'Out', 'Épuisé'),
                            style: TextStyle(
                              color: _cs.onError,
                              fontSize: 10,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),

                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(10, 10, 10, 10),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SizedBox(
                          height: 36,
                          child: Text(
                            p.name.isEmpty ? '—' : p.name,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w800,
                              color: _textPrimary,
                              height: 1.3,
                            ),
                          ),
                        ),
                        const SizedBox(height: 6),

                        if (inStock)
                          _stockChip(inStock, lowStock, stock)
                        else
                          _stockChip(false, false, 0),

                        const Spacer(),

                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                '${p.price.toStringAsFixed(0)} DA',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w900,
                                  color: inStock ? _cs.primary : _textHint,
                                  letterSpacing: .2,
                                ),
                              ),
                            ),
                            _addButton(p, adding, inStock),
                          ],
                        ),
                      ],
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

  Widget _stockChip(bool inStock, bool lowStock, int stock) {
    Color color;
    IconData icon;
    String label;

    if (!inStock) {
      color = _cs.error;
      icon = Icons.block_rounded;
      label = AppStrings.t('نفذ المخزون', 'Out of stock', 'Épuisé');
    } else if (lowStock) {
      color = _isDark ? const Color(0xFFFFB74D) : const Color(0xFFF57C00);
      icon = Icons.warning_amber_rounded;
      label = AppStrings.t(
        'متبقي $stock',
        'Only $stock left',
        'Plus que $stock',
      );
    } else {
      color = _isDark ? const Color(0xFF81C784) : const Color(0xFF43A047);
      icon = Icons.check_circle_rounded;
      label = AppStrings.t('متوفر', 'Available', 'Disponible');
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: .10),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: color.withValues(alpha: .25)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 11, color: color),
          const SizedBox(width: 4),
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w800,
                color: color,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _addButton(ProductModel p, bool adding, bool inStock) {
    final color = inStock ? _cs.primary : _textHint;

    return Material(
      color: color.withValues(alpha: inStock ? 1 : .12),
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: (adding || !inStock) ? null : () => _addToCart(p),
        child: Container(
          width: 34,
          height: 34,
          alignment: Alignment.center,
          child: adding
              ? SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: _cs.onPrimary,
                  ),
                )
              : Icon(
                  inStock
                      ? Icons.add_shopping_cart_rounded
                      : Icons.block_rounded,
                  color: inStock ? _cs.onPrimary : color,
                  size: 17,
                ),
        ),
      ),
    );
  }
}
