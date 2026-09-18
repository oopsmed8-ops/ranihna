import 'package:flutter/material.dart';
import '../../models/product_model.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_text_styles.dart';
import 'store_product_card.dart';

class StoreSectionRow extends StatelessWidget {
  final String title;
  final String icon;
  final List<ProductModel> products;
  final Set<int> favoriteIds;
  final Set<int> addingIds;
  final void Function(ProductModel) onProductTap;
  final void Function(ProductModel) onAddToCart;
  final void Function(ProductModel) onToggleFavorite;
  final VoidCallback? onViewAll;

  const StoreSectionRow({
    super.key,
    required this.title,
    required this.icon,
    required this.products,
    required this.favoriteIds,
    required this.addingIds,
    required this.onProductTap,
    required this.onAddToCart,
    required this.onToggleFavorite,
    this.onViewAll,
  });

  @override
  Widget build(BuildContext context) {
    if (products.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // ==== Header ====
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          child: Row(
            children: [
              Container(
                width: 34, height: 34,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(icon, style: const TextStyle(fontSize: 18)),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.h3,
                ),
              ),
              if (onViewAll != null)
                TextButton(
                  onPressed: onViewAll,
                  style: TextButton.styleFrom(
                    foregroundColor: AppColors.primary,
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                  ),
                  child: const Row(
                    children: [
                      Text('عرض الكل',
                          style: TextStyle(
                              fontSize: 12, fontWeight: FontWeight.w600)),
                      SizedBox(width: 2),
                      Icon(Icons.arrow_forward_ios_rounded, size: 10),
                    ],
                  ),
                ),
            ],
          ),
        ),

        // ==== Horizontal List ====
        SizedBox(
          height: 265,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            itemCount: products.length,
            separatorBuilder: (_, __) => const SizedBox(width: 12),
            itemBuilder: (_, i) {
              final p = products[i];
              return StoreProductCard(
                product: p,
                onTap: () => onProductTap(p),
                onAddToCart: () => onAddToCart(p),
                onToggleFavorite: () => onToggleFavorite(p),
                adding: addingIds.contains(p.id),
                isFavorite: favoriteIds.contains(p.id),
              );
            },
          ),
        ),
      ],
    );
  }
}