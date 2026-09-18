import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../../models/category_model.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_radius.dart';
import '../../theme/app_shadows.dart';
import '../../theme/app_text_styles.dart';

class ProductRowCard extends StatelessWidget {
  final Map<String, dynamic> product;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final VoidCallback onToggleFeatured;

  const ProductRowCard({
    super.key,
    required this.product,
    required this.onEdit,
    required this.onDelete,
    required this.onToggleFeatured,
  });

  @override
  Widget build(BuildContext context) {
    final name = product['name']?.toString() ?? '';
    final price = product['price'] ?? 0;
    final stock = product['stock'] ?? 0;
    final imageUrl = product['image_url']?.toString() ?? '';
    final category = product['category']?.toString() ?? '';
    final isFeatured =
        product['is_featured'] == true || product['is_featured'] == 1;

    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        boxShadow: AppShadows.soft,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // ==== Image ====
          Stack(
            children: [
              ClipRRect(
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(AppRadius.lg),
                ),
                child: SizedBox(
                  height: 110,
                  child: imageUrl.isNotEmpty
                      ? CachedNetworkImage(
                          imageUrl: imageUrl,
                          fit: BoxFit.cover,
                          placeholder: (_, __) =>
                              Container(color: AppColors.surfaceAlt),
                          errorWidget: (_, __, ___) => Container(
                            color: AppColors.surfaceAlt,
                            child: const Icon(Icons.image_not_supported,
                                color: AppColors.textHint),
                          ),
                        )
                      : Container(
                          color: AppColors.surfaceAlt,
                          child: const Icon(Icons.image_outlined,
                              color: AppColors.textHint),
                        ),
                ),
              ),
              // Category badge
              if (category.isNotEmpty)
                Positioned(
                  top: 6,
                  left: 6,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 6, vertical: 3),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.65),
                      borderRadius: BorderRadius.circular(AppRadius.pill),
                    ),
                    child: Text(
                      '${categoryIcon(category)} ${categoryLabel(category)}',
                      style: const TextStyle(
                        fontSize: 9,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
              // Featured badge
              if (isFeatured)
                Positioned(
                  top: 6,
                  right: 6,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(
                      color: Colors.amber,
                      borderRadius: BorderRadius.circular(AppRadius.pill),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.star_rounded,
                            size: 10, color: Colors.white),
                        SizedBox(width: 2),
                        Text('مميز',
                            style: TextStyle(
                              fontSize: 9,
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                            )),
                      ],
                    ),
                  ),
                ),
            ],
          ),

          // ==== Info ====
          Padding(
            padding: const EdgeInsets.all(10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.title.copyWith(fontSize: 13),
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        '${(price is num ? price : 0).toStringAsFixed(0)} DA',
                        style: AppTextStyles.price.copyWith(fontSize: 13),
                      ),
                    ),
                    Text(
                      '📦 ${stock is num ? stock : 0}',
                      style: AppTextStyles.caption.copyWith(fontSize: 11),
                    ),
                  ],
                ),
              ],
            ),
          ),

          // ==== Actions ====
          const Divider(height: 1),
          Row(
            children: [
              Expanded(
                child: _actionBtn(
                  icon: isFeatured
                      ? Icons.star_rounded
                      : Icons.star_outline_rounded,
                  color: isFeatured ? Colors.amber : AppColors.textHint,
                  onTap: onToggleFeatured,
                ),
              ),
              Container(width: 1, height: 32, color: AppColors.divider),
              Expanded(
                child: _actionBtn(
                  icon: Icons.edit_rounded,
                  color: AppColors.info,
                  onTap: onEdit,
                ),
              ),
              Container(width: 1, height: 32, color: AppColors.divider),
              Expanded(
                child: _actionBtn(
                  icon: Icons.delete_rounded,
                  color: AppColors.error,
                  onTap: onDelete,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _actionBtn({
    required IconData icon,
    required Color color,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        child: SizedBox(
          height: 36,
          child: Icon(icon, color: color, size: 18),
        ),
      ),
    );
  }
}