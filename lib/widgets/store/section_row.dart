import 'package:flutter/material.dart';
import '../../models/product_model.dart';
import '../../core/app_strings.dart';
import '../../theme/app_radius.dart';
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

    final cs = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // ═══ Header ═══
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
          child: Row(
            children: [
              // Icon box (emoji)
              Container(
                width: 36,
                height: 36,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: cs.primary.withValues(alpha: .12),
                  borderRadius: BorderRadius.circular(11),
                ),
                child: Text(icon, style: const TextStyle(fontSize: 18)),
              ),
              const SizedBox(width: 10),

              // Title
              Expanded(
                child: Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w900,
                    color: cs.onSurface,
                  ),
                ),
              ),

              // Counter badge
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: cs.surfaceContainerHighest,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  '${products.length}',
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w800,
                    color: cs.onSurfaceVariant,
                  ),
                ),
              ),

              // View All
              if (onViewAll != null) ...[
                const SizedBox(width: 6),
                Material(
                  color: Colors.transparent,
                  borderRadius: BorderRadius.circular(999),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(999),
                    onTap: onViewAll,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 5,
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Flexible(child: Text(
                            AppStrings.t('عرض الكل', 'View all', 'Voir tout'), maxLines: 1, overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w800,
                              color: cs.primary,
                            ),
                          )),
                          const SizedBox(width: 3),
                          Icon(
                            Icons.arrow_forward_ios_rounded,
                            size: 11,
                            color: cs.primary,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),

        // ═══ Horizontal List ═══
        SizedBox(
          height: 276,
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
