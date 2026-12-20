import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../../models/category_model.dart';
import '../../core/app_strings.dart';
import '../../core/app_locale.dart';
import '../../theme/app_radius.dart';

class ProductRowCard extends StatelessWidget {
  final Map<String, dynamic> product;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final VoidCallback onToggleFeatured;
  final VoidCallback? onTap;

  const ProductRowCard({
    super.key,
    required this.product,
    required this.onEdit,
    required this.onDelete,
    required this.onToggleFeatured,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final name = product['name']?.toString() ?? '';
    final price = product['price'] ?? 0;
    final stock = product['stock'] ?? 0;
    final imageUrl = product['image_url']?.toString() ?? '';
    final category = product['category']?.toString() ?? '';
    final isFeatured =
        product['is_featured'] == true || product['is_featured'] == 1;

    final stockNum = stock is num ? stock.toInt() : 0;
    final outOfStock = stockNum <= 0;
    final priceNum = price is num ? price.toDouble() : 0.0;

    return Material(
      color: cs.surface,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onTap,
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: isFeatured
                  ? (isDark ? const Color(0xFFFFB74D) : const Color(0xFFF57C00))
                        .withValues(alpha: .35)
                  : cs.outlineVariant.withValues(alpha: .5),
              width: isFeatured ? 1.4 : 1,
            ),
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // ═══ Image Section ═══
              _buildImage(context, imageUrl, isFeatured, category, outOfStock),

              // ═══ Info Section ═══
              Padding(
                padding: const EdgeInsets.fromLTRB(10, 10, 10, 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Name
                    Text(
                      name.isEmpty ? '—' : name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                        color: cs.onSurface,
                        height: 1.3,
                      ),
                    ),
                    const SizedBox(height: 8),

                    // Price + Stock
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            '${priceNum.toStringAsFixed(0)} DA',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w900,
                              color: isDark
                                  ? const Color(0xFF81C784)
                                  : const Color(0xFF2E7D32),
                            ),
                          ),
                        ),
                        _stockBadge(context, stockNum, outOfStock),
                      ],
                    ),
                  ],
                ),
              ),

              // ═══ Actions ═══
              Divider(
                height: 1,
                color: cs.outlineVariant.withValues(alpha: .5),
              ),
              Row(
                children: [
                  Expanded(
                    child: _actionBtn(
                      context: context,
                      icon: isFeatured
                          ? Icons.star_rounded
                          : Icons.star_outline_rounded,
                      color: isFeatured
                          ? (isDark
                                ? const Color(0xFFFFB74D)
                                : const Color(0xFFF57C00))
                          : cs.onSurfaceVariant,
                      onTap: onToggleFeatured,
                    ),
                  ),
                  _divider(cs),
                  Expanded(
                    child: _actionBtn(
                      context: context,
                      icon: Icons.edit_rounded,
                      color: cs.primary,
                      onTap: onEdit,
                    ),
                  ),
                  _divider(cs),
                  Expanded(
                    child: _actionBtn(
                      context: context,
                      icon: Icons.delete_rounded,
                      color: cs.error,
                      onTap: onDelete,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ============================================================
  // Image Section
  // ============================================================
  Widget _buildImage(
    BuildContext context,
    String imageUrl,
    bool isFeatured,
    String category,
    bool outOfStock,
  ) {
    final cs = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return SizedBox(
      height: 120,
      child: Stack(
        children: [
          Positioned.fill(
            child: imageUrl.isNotEmpty
                ? CachedNetworkImage(
                    imageUrl: imageUrl,
                    fit: BoxFit.cover,
                    placeholder: (_, __) => Container(
                      color: cs.surfaceContainerHighest,
                      child: const Center(
                        child: SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        ),
                      ),
                    ),
                    errorWidget: (_, __, ___) => Container(
                      color: cs.surfaceContainerHighest,
                      alignment: Alignment.center,
                      child: Icon(
                        Icons.image_not_supported_outlined,
                        color: cs.onSurfaceVariant,
                        size: 28,
                      ),
                    ),
                  )
                : Container(
                    color: cs.surfaceContainerHighest,
                    alignment: Alignment.center,
                    child: Icon(
                      Icons.image_outlined,
                      color: cs.onSurfaceVariant,
                      size: 32,
                    ),
                  ),
          ),

          // ─── Bottom gradient for readability ───
          Positioned(
            bottom: 0,
            left: 0,
            right: 0,
            height: 40,
            child: Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.transparent,
                    Colors.black.withValues(alpha: .30),
                  ],
                ),
              ),
            ),
          ),

          // ─── Category badge ───
          if (category.isNotEmpty)
            Positioned(
              top: 8,
              left: 8,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: .65),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Flexible(child: Text(
                      categoryIcon(category), maxLines: 1, overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 11),
                    )),
                    const SizedBox(width: 3),
                    Flexible(child: Text(
                      categoryLabel(category), maxLines: 1, overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 9.5,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                      ),
                    )),
                  ],
                ),
              ),
            ),

          // ─── Featured badge ───
          if (isFeatured)
            Positioned(
              top: 8,
              right: 8,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [Colors.amber.shade500, Colors.orange.shade600],
                  ),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.star_rounded,
                      size: 11,
                      color: Colors.white,
                    ),
                    const SizedBox(width: 3),
                    Flexible(child: Text(
                      AppStrings.t('مميز', 'Featured', 'À la une'), maxLines: 1, overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 9,
                        fontWeight: FontWeight.w900,
                        color: Colors.white,
                      ),
                    )),
                  ],
                ),
              ),
            ),

          // ─── Out of stock overlay ───
          if (outOfStock)
            Positioned(
              bottom: 8,
              right: 8,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: cs.error.withValues(alpha: .9),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.block_rounded,
                      size: 10,
                      color: Colors.white,
                    ),
                    const SizedBox(width: 3),
                    Flexible(child: Text(
                      AppStrings.t('نفذ', 'Out', 'Épuisé'), maxLines: 1, overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 9.5,
                        fontWeight: FontWeight.w900,
                        color: Colors.white,
                      ),
                    )),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  // ============================================================
  // Stock Badge
  // ============================================================
  Widget _stockBadge(BuildContext context, int stock, bool outOfStock) {
    final cs = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    Color color;
    IconData icon;

    if (outOfStock) {
      color = cs.error;
      icon = Icons.block_rounded;
    } else if (stock < 5) {
      color = isDark ? const Color(0xFFFFB74D) : const Color(0xFFF57C00);
      icon = Icons.warning_amber_rounded;
    } else {
      color = isDark ? const Color(0xFF81C784) : const Color(0xFF2E7D32);
      icon = Icons.inventory_2_rounded;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: .12),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: color.withValues(alpha: .25)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 11, color: color),
          const SizedBox(width: 3),
          Flexible(child: Text(
            '$stock', maxLines: 1, overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 10.5,
              fontWeight: FontWeight.w800,
              color: color,
            ),
          )),
        ],
      ),
    );
  }

  // ============================================================
  // Action Button
  // ============================================================
  Widget _actionBtn({
    required BuildContext context,
    required IconData icon,
    required Color color,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        child: SizedBox(
          height: 38,
          child: Center(child: Icon(icon, color: color, size: 18)),
        ),
      ),
    );
  }

  Widget _divider(ColorScheme cs) => Container(
    width: 1,
    height: 32,
    color: cs.outlineVariant.withValues(alpha: .5),
  );
}
