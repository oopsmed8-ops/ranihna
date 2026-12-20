import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';

import '../core/app_strings.dart';
import '../core/app_locale.dart';
import '../core/tracking_manager.dart';
import '../core/wishlist_notifier.dart';
import '../models/product_image_model.dart';
import '../models/product_model.dart';
import '../services/product_image_service.dart';
import '../services/store_service.dart';
import '../theme/app_colors.dart';
import '../theme/app_radius.dart';
import '../widgets/common/app_button.dart';
import '../widgets/store/product_main_carousel.dart';
import '../widgets/store/image_viewer_screen.dart';
import 'installment_screen.dart';

import 'package:test_flutter/widgets/common/safe_row.dart';
class ProductDetailsScreen extends StatefulWidget {
  final ProductModel product;

  const ProductDetailsScreen({super.key, required this.product});

  @override
  State<ProductDetailsScreen> createState() => _ProductDetailsScreenState();
}

class _ProductDetailsScreenState extends State<ProductDetailsScreen> {
  int _quantity = 1;
  bool _adding = false;

  List<String> _allImages = [];
  List<ProductImageModel> _secondaryImages = [];
  bool _loadingImages = false;
  int _currentMainIndex = 0;

  ProductModel get p => widget.product;

  @override
  void initState() {
    super.initState();
    _allImages = List<String>.from(p.mainImages);
    _loadSecondaryImages();

    WishlistNotifier.instance.addListener(_onWishlistChanged);
  }

  @override
  void dispose() {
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
  // Load secondary images
  // ============================================================
  Future<void> _loadSecondaryImages() async {
    setState(() => _loadingImages = true);

    try {
      final res = await ProductImageService.fetchImages(p.id, randomize: false);

      final main = res['main'] ?? [];
      final secondary = res['secondary'] ?? [];

      final mainUrls = main
          .map((m) => m.fileUrl)
          .where((u) => u.isNotEmpty)
          .toList();
      final secUrls = secondary
          .map((m) => m.fileUrl)
          .where((u) => u.isNotEmpty)
          .toList();

      if (!mounted) return;
      setState(() {
        if (mainUrls.isNotEmpty) {
          _allImages = [...mainUrls, ...secUrls];
        } else if (secUrls.isNotEmpty) {
          _allImages = [..._allImages, ...secUrls];
        }
        _secondaryImages = secondary;
        _loadingImages = false;
      });
    } catch (_) {
      if (mounted) setState(() => _loadingImages = false);
    }
  }

  // ============================================================
  // Actions
  // ============================================================
  void _openImageViewer({int initialIndex = 0}) {
    if (_allImages.isEmpty) return;
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ImageViewerScreen(
          images: _allImages,
          initialIndex: initialIndex,
          title: p.name,
        ),
      ),
    );
  }

  Future<void> _addToCart() async {
    if (_adding || !p.inStock) return;

    setState(() => _adding = true);

    TrackingManager.trackClick(
      'details_add_to_cart_${p.id}',
      p.name,
      'ProductDetailsScreen',
    );

    final res = await StoreService.addToCart(
      productId: p.id,
      quantity: _quantity,
    );

    if (!mounted) return;
    setState(() => _adding = false);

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

  /// ✅ يستخدم WishlistNotifier
  Future<void> _toggleFavorite() async {
    final res = await WishlistNotifier.instance.toggle(p.id);

    if (!mounted) return;

    if (res['success'] != true) {
      _snack(
        res['message']?.toString() ?? AppStrings.t('فشل', 'Failed', 'Échec'),
        isError: true,
      );
    }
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
    final isFav = WishlistNotifier.instance.isFavorite(p.id);

    return Directionality(
      textDirection: AppLocaleController.instance.direction,
      child: Scaffold(
        backgroundColor: _cs.surface,
        appBar: AppBar(
          title: Text(
            p.name,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: _cs.onSurface,
              fontSize: 16,
              fontWeight: FontWeight.w800,
            ),
          ),
          backgroundColor: _cs.surface,
          foregroundColor: _cs.onSurface,
          surfaceTintColor: Colors.transparent,
          elevation: 0,
          iconTheme: IconThemeData(color: _cs.onSurface),
          actions: [
            // ✅ زر القلب في AppBar
            IconButton(
              tooltip: isFav
                  ? AppStrings.t(
                      'إزالة من المفضلة',
                      'Remove from wishlist',
                      'Retirer des favoris',
                    )
                  : AppStrings.t(
                      'إضافة للمفضلة',
                      'Add to wishlist',
                      'Ajouter aux favoris',
                    ),
              onPressed: _toggleFavorite,
              icon: Icon(
                isFav ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                color: isFav ? _cs.error : _cs.onSurface,
              ),
            ),
          ],
          bottom: PreferredSize(
            preferredSize: const Size.fromHeight(1),
            child: Container(
              height: 1,
              color: _cs.outlineVariant.withValues(alpha: .4),
            ),
          ),
        ),
        body: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _buildImage(),
                const SizedBox(height: 16),
                _buildHeader(),
                const SizedBox(height: 12),
                if (_allImages.length > 1) ...[
                  _buildThumbnailsStrip(),
                  const SizedBox(height: 16),
                ],
                if (p.description.isNotEmpty) ...[
                  _buildDescription(),
                  const SizedBox(height: 16),
                ],
                _buildInfoCards(),
                const SizedBox(height: 20),
                if (p.inStock) _buildQuantitySelector(),
                const SizedBox(height: 12),
                _buildInstallmentButton(),
                const SizedBox(height: 10),
                AppButton(
                  label: p.inStock
                      ? '${AppStrings.t("أضف للسلة", "Add to cart", "Ajouter")} (${(_quantity * p.price).toStringAsFixed(0)} DA)'
                      : AppStrings.t('نفد المخزون', 'Out of stock', 'Épuisé'),
                  color: _cs.primary,
                  loading: _adding,
                  onPressed: p.inStock ? _addToCart : null,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ============================================================
  // Image Carousel
  // ============================================================
  Widget _buildImage() {
    final mainImages = p.mainImages.isNotEmpty
        ? p.mainImages
        : (p.imageUrl.isNotEmpty ? [p.imageUrl] : <String>[]);

    return AspectRatio(
      aspectRatio: 1,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(AppRadius.xl),
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (mainImages.isEmpty)
              Container(
                color: _cs.surfaceContainerHighest,
                alignment: Alignment.center,
                child: Icon(Icons.image_outlined, size: 64, color: _textHint),
              )
            else if (mainImages.length > 1)
              ProductMainCarousel(
                imageUrls: mainImages,
                height: double.infinity,
                showIndicator: true,
              )
            else
              CachedNetworkImage(
                imageUrl: mainImages.first,
                fit: BoxFit.cover,
                placeholder: (_, __) => Container(
                  color: _cs.surfaceContainerHighest,
                  alignment: Alignment.center,
                  child: const CircularProgressIndicator(strokeWidth: 2),
                ),
                errorWidget: (_, __, ___) => Container(
                  color: _cs.surfaceContainerHighest,
                  alignment: Alignment.center,
                  child: Icon(
                    Icons.image_not_supported,
                    size: 64,
                    color: _textHint,
                  ),
                ),
              ),

            if (_allImages.isNotEmpty)
              Positioned(
                bottom: 12,
                left: 12,
                child: Material(
                  color: Colors.black.withValues(alpha: .55),
                  borderRadius: BorderRadius.circular(999),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(999),
                    onTap: () =>
                        _openImageViewer(initialIndex: _currentMainIndex),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.zoom_in_rounded,
                            color: Colors.white,
                            size: 14,
                          ),
                          const SizedBox(width: 4),
                          Flexible(child: Text(
                            AppStrings.t('عرض', 'View', 'Voir'), maxLines: 1, overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                            ),
                          )),
                        ],
                      ),
                    ),
                  ),
                ),
              ),

            if (p.isFeatured)
              Positioned(
                top: 12,
                right: 12,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [Colors.amber.shade500, Colors.orange.shade700],
                    ),
                    borderRadius: BorderRadius.circular(AppRadius.pill),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.star_rounded,
                        size: 14,
                        color: Colors.white,
                      ),
                      const SizedBox(width: 4),
                      Flexible(child: Text(
                        AppStrings.t('منتج مميز', 'Featured', 'À la une'), maxLines: 1, overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                        ),
                      )),
                    ],
                  ),
                ),
              ),

            if (_allImages.length > 1)
              Positioned(
                top: 12,
                left: 12,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: .55),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.photo_library_rounded,
                        size: 11,
                        color: Colors.white,
                      ),
                      const SizedBox(width: 4),
                      Flexible(child: Text(
                        '${_allImages.length}', maxLines: 1, overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                        ),
                      )),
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
  // Thumbnails
  // ============================================================
  Widget _buildThumbnailsStrip() {
    return SizedBox(
      height: 72,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: _allImages.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (_, i) {
          final isSelected = i == _currentMainIndex;
          final isSecondary = i >= p.mainImages.length;

          return GestureDetector(
            onTap: () => _openImageViewer(initialIndex: i),
            child: Container(
              width: 72,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(AppRadius.md),
                border: Border.all(
                  color: isSelected ? _cs.primary : _border,
                  width: isSelected ? 2 : 1,
                ),
              ),
              clipBehavior: Clip.antiAlias,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  CachedNetworkImage(
                    imageUrl: _allImages[i],
                    fit: BoxFit.cover,
                    placeholder: (_, __) =>
                        Container(color: _cs.surfaceContainerHighest),
                    errorWidget: (_, __, ___) => Container(
                      color: _cs.surfaceContainerHighest,
                      child: Icon(
                        Icons.broken_image_rounded,
                        color: _textHint,
                        size: 20,
                      ),
                    ),
                  ),
                  if (isSecondary)
                    Positioned(
                      bottom: 2,
                      right: 2,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 4,
                          vertical: 1,
                        ),
                        decoration: BoxDecoration(
                          color: _cs.tertiary,
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Text(
                          AppStrings.t('إضافية', 'Extra', 'Ext.'),
                          style: TextStyle(
                            color: _cs.onTertiary,
                            fontSize: 7.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  // ============================================================
  // Header
  // ============================================================
  Widget _buildHeader() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          p.name,
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w900,
            color: _textPrimary,
            height: 1.3,
          ),
        ),
        const SizedBox(height: 8),
        SafeRow(
          children: [
            Text(
              '${p.price.toStringAsFixed(0)} DA',
              style: TextStyle(
                color: _cs.primary,
                fontSize: 24,
                fontWeight: FontWeight.w900,
              ),
            ),
            const Spacer(),
            _stockBadge(),
          ],
        ),
      ],
    );
  }

  Widget _stockBadge() {
    final ok = p.inStock;
    final color = ok ? _cs.primary : _cs.error;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: .12),
        borderRadius: BorderRadius.circular(AppRadius.pill),
        border: Border.all(color: color.withValues(alpha: .25)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            ok ? Icons.check_circle_rounded : Icons.block_rounded,
            size: 13,
            color: color,
          ),
          const SizedBox(width: 4),
          Flexible(child: Text(
            ok
                ? AppStrings.t(
                    'متوفر (${p.stock})',
                    'Available (${p.stock})',
                    'Disponible (${p.stock})',
                  )
                : AppStrings.t('نفد المخزون', 'Out of stock', 'Épuisé'), maxLines: 1, overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: color,
              fontWeight: FontWeight.w800,
              fontSize: 11.5,
            ),
          )),
        ],
      ),
    );
  }

  // ============================================================
  // Description
  // ============================================================
  Widget _buildDescription() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: _cs.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: _border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SafeRow(
            children: [
              Icon(Icons.description_rounded, size: 16, color: _cs.primary),
              const SizedBox(width: 6),
              Text(
                AppStrings.t('الوصف', 'Description', 'Description'),
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w900,
                  color: _textPrimary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            p.description,
            style: TextStyle(fontSize: 13.5, height: 1.6, color: _textPrimary),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // Info Cards
  // ============================================================
  Widget _buildInfoCards() {
    return Row(
      children: [
        Expanded(
          child: _infoTile(
            icon: Icons.local_shipping_outlined,
            title: AppStrings.t('التوصيل', 'Delivery', 'Livraison'),
            subtitle: AppStrings.t(
              'خلال 1-3 أيام',
              'Within 1-3 days',
              'Sous 1-3 jours',
            ),
            color: _cs.tertiary,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _infoTile(
            icon: Icons.verified_user_outlined,
            title: AppStrings.t('ضمان', 'Warranty', 'Garantie'),
            subtitle: AppStrings.t('أصلي 100%', 'Authentic', 'Authentique'),
            color: _cs.primary,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _infoTile(
            icon: Icons.currency_exchange_rounded,
            title: AppStrings.t('دفع', 'Payment', 'Paiement'),
            subtitle: AppStrings.t(
              'عند الاستلام',
              'On delivery',
              'À la livraison',
            ),
            color: _cs.secondary,
          ),
        ),
      ],
    );
  }

  Widget _infoTile({
    required IconData icon,
    required String title,
    required String subtitle,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
      decoration: BoxDecoration(
        color: _cs.surface,
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: _border),
      ),
      child: Column(
        children: [
          Icon(icon, color: color, size: 22),
          const SizedBox(height: 6),
          Text(
            title,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w800,
              color: _textPrimary,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            subtitle,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(fontSize: 9.5, color: _textHint),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // Quantity Selector
  // ============================================================
  Widget _buildQuantitySelector() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: _cs.surface,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: _border),
      ),
      child: SafeRow(
        children: [
          Icon(Icons.shopping_basket_outlined, color: _cs.primary),
          const SizedBox(width: 10),
          Text(
            AppStrings.t('الكمية', 'Quantity', 'Quantité'),
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w800,
              color: _textPrimary,
            ),
          ),
          const Spacer(),
          _qtyBtn(Icons.remove_rounded, () {
            if (_quantity > 1) setState(() => _quantity--);
          }),
          Container(
            width: 48,
            alignment: Alignment.center,
            child: Text(
              '$_quantity',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w900,
                color: _textPrimary,
              ),
            ),
          ),
          _qtyBtn(Icons.add_rounded, () {
            if (_quantity < p.stock) setState(() => _quantity++);
          }),
        ],
      ),
    );
  }

  Widget _qtyBtn(IconData icon, VoidCallback onTap) {
    return Material(
      color: _cs.surfaceContainerHighest,
      borderRadius: BorderRadius.circular(AppRadius.md),
      child: InkWell(
        borderRadius: BorderRadius.circular(AppRadius.md),
        onTap: onTap,
        child: SizedBox(
          width: 38,
          height: 38,
          child: Icon(icon, size: 18, color: _cs.primary),
        ),
      ),
    );
  }

  // ============================================================
  // Installment Button
  // ============================================================
  Widget _buildInstallmentButton() {
    return SizedBox(
      height: 50,
      child: OutlinedButton.icon(
        onPressed: p.inStock
            ? () {
                TrackingManager.trackClick(
                  'open_installment_${p.id}',
                  p.name,
                  'ProductDetailsScreen',
                );
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => InstallmentScreen(product: p),
                  ),
                );
              }
            : null,
        icon: const Icon(Icons.credit_score_rounded),
        label: Text(
          p.inStock
              ? AppStrings.t(
                  'طلب التقسيط',
                  'Request installment',
                  'Demander échelonnement',
                )
              : AppStrings.t(
                  'التقسيط غير متاح',
                  'Installment unavailable',
                  'Indisponible',
                ),
        ),
        style: OutlinedButton.styleFrom(
          foregroundColor: const Color(0xFF6D3DF5),
          side: const BorderSide(color: Color(0xFF6D3DF5)),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.md),
          ),
        ),
      ),
    );
  }
}
