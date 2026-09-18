import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../core/tracking_manager.dart';
import '../models/product_model.dart';
import '../services/store_service.dart';
import '../theme/app_colors.dart';
import '../theme/app_radius.dart';
import '../theme/app_shadows.dart';
import '../theme/app_text_styles.dart';
import '../widgets/common/app_button.dart';

class ProductDetailsScreen extends StatefulWidget {
  final ProductModel product;

  const ProductDetailsScreen({super.key, required this.product});

  @override
  State<ProductDetailsScreen> createState() => _ProductDetailsScreenState();
}

class _ProductDetailsScreenState extends State<ProductDetailsScreen> {
  int _quantity = 1;
  bool _adding = false;

  ProductModel get p => widget.product;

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
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          ok
              ? '✅ تمت إضافة $_quantity × "${p.name}" للسلة'
              : '❌ ${res['message'] ?? 'فشل الإضافة'}',
        ),
        backgroundColor: ok ? AppColors.success : AppColors.error,
      ),
    );

    if (ok) {
      TrackingManager.trackEvent(
        'add_to_cart',
        value: _quantity.toString(),
        screen: 'ProductDetailsScreen',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: AppBar(
        title: Text(p.name, overflow: TextOverflow.ellipsis),
        backgroundColor: AppColors.store,
        foregroundColor: Colors.white,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // ==== Image ====
              _buildImage(),

              const SizedBox(height: 16),

              // ==== Name + Badges ====
              _buildHeader(),

              const SizedBox(height: 12),

              // ==== Description ====
              if (p.description.isNotEmpty) ...[
                Text('📝 الوصف', style: AppTextStyles.title),
                const SizedBox(height: 6),
                Text(p.description, style: AppTextStyles.body),
                const SizedBox(height: 16),
              ],

              // ==== Info Cards ====
              _buildInfoCards(),

              const SizedBox(height: 20),

              // ==== Quantity Selector ====
              if (p.inStock) _buildQuantitySelector(),

              const SizedBox(height: 20),

              // ==== Add Button ====
              AppButton(
                label: p.inStock
                    ? '🛒 أضف للسلة (${(_quantity * p.price).toStringAsFixed(0)} DA)'
                    : '❌ نفذ المخزون',
                color: AppColors.primary,
                loading: _adding,
                onPressed: p.inStock ? _addToCart : null,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildImage() {
    return AspectRatio(
      aspectRatio: 1,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(AppRadius.xl),
        child: Stack(
          fit: StackFit.expand,
          children: [
            p.imageUrl.isEmpty
                ? Container(
                    color: AppColors.surfaceAlt,
                    child: const Icon(Icons.image_outlined,
                        size: 64, color: AppColors.textHint),
                  )
                : CachedNetworkImage(
                    imageUrl: p.imageUrl,
                    fit: BoxFit.cover,
                    placeholder: (_, __) => Container(
                      color: AppColors.surfaceAlt,
                      child: const Center(
                        child: CircularProgressIndicator(strokeWidth: 2),
                      ),
                    ),
                    errorWidget: (_, __, ___) => Container(
                      color: AppColors.surfaceAlt,
                      child: const Icon(Icons.image_not_supported,
                          size: 64, color: AppColors.textHint),
                    ),
                  ),
            if (p.isFeatured)
              Positioned(
                top: 12,
                right: 12,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: Colors.amber,
                    borderRadius: BorderRadius.circular(AppRadius.pill),
                    boxShadow: AppShadows.soft,
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.star_rounded,
                          size: 14, color: Colors.white),
                      SizedBox(width: 4),
                      Text('منتج مميز',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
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

  Widget _buildHeader() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(p.name, style: AppTextStyles.h2),
        const SizedBox(height: 8),
        Row(
          children: [
            Text(
              '${p.price.toStringAsFixed(0)} DA',
              style: AppTextStyles.h3.copyWith(
                color: AppColors.success,
                fontSize: 22,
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
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: (ok ? AppColors.success : AppColors.error)
            .withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(AppRadius.pill),
      ),
      child: Text(
        ok ? '✅ متوفر (${p.stock})' : '❌ نفذ المخزون',
        style: TextStyle(
          color: ok ? AppColors.success : AppColors.error,
          fontWeight: FontWeight.w700,
          fontSize: 12,
        ),
      ),
    );
  }

  Widget _buildInfoCards() {
    return Row(
      children: [
        Expanded(
          child: _infoTile(
            icon: Icons.local_shipping_outlined,
            title: 'توصيل',
            subtitle: 'خلال 1-3 أيام',
            color: AppColors.flexy,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _infoTile(
            icon: Icons.verified_user_outlined,
            title: 'ضمان',
            subtitle: 'أصلي 100%',
            color: AppColors.primary,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _infoTile(
            icon: Icons.currency_exchange_rounded,
            title: 'دفع',
            subtitle: 'عند الاستلام',
            color: AppColors.store,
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
      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: [
          Icon(icon, color: color, size: 22),
          const SizedBox(height: 4),
          Text(title,
              style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary)),
          Text(subtitle,
              style: const TextStyle(
                  fontSize: 9, color: AppColors.textSecondary)),
        ],
      ),
    );
  }

  Widget _buildQuantitySelector() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          const Icon(Icons.shopping_basket_outlined,
              color: AppColors.primary),
          const SizedBox(width: 10),
          Text('الكمية', style: AppTextStyles.title),
          const Spacer(),
          _qtyBtn(Icons.remove_rounded, () {
            if (_quantity > 1) setState(() => _quantity--);
          }),
          Container(
            width: 44,
            alignment: Alignment.center,
            child: Text(
              '$_quantity',
              style: AppTextStyles.h3.copyWith(fontSize: 18),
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
      color: AppColors.surfaceAlt,
      borderRadius: BorderRadius.circular(AppRadius.md),
      child: InkWell(
        borderRadius: BorderRadius.circular(AppRadius.md),
        onTap: onTap,
        child: SizedBox(
          width: 36,
          height: 36,
          child: Icon(icon, size: 18, color: AppColors.primary),
        ),
      ),
    );
  }
}