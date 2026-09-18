import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../../models/cart_item_model.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_radius.dart';
import '../../theme/app_shadows.dart';
import '../../theme/app_text_styles.dart';

class CartItemCard extends StatelessWidget {
  final CartItemModel item;
  final bool updating;
  final VoidCallback onIncrement;
  final VoidCallback onDecrement;
  final VoidCallback onDelete;

  const CartItemCard({
    super.key,
    required this.item,
    required this.onIncrement,
    required this.onDecrement,
    required this.onDelete,
    this.updating = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        boxShadow: AppShadows.soft,
      ),
      child: Padding(
        padding: const EdgeInsets.all(10),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ==== Image ====
            _buildImage(),
            const SizedBox(width: 12),

            // ==== Info ====
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Name + Delete
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          item.name,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: AppTextStyles.title.copyWith(fontSize: 14),
                        ),
                      ),
                      _deleteBtn(),
                    ],
                  ),
                  const SizedBox(height: 4),

                  // Unit price
                  Text(
                    '${item.price.toStringAsFixed(0)} DA / وحدة',
                    style: AppTextStyles.caption,
                  ),
                  const SizedBox(height: 8),

                  // Quantity + Total
                  Row(
                    children: [
                      // Quantity controls
                      _qtyControls(),

                      const Spacer(),

                      // Line total
                      Text(
                        '${item.lineTotal.toStringAsFixed(0)} DA',
                        style: AppTextStyles.price.copyWith(fontSize: 15),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildImage() {
    return ClipRRect(
      borderRadius: BorderRadius.circular(AppRadius.md),
      child: SizedBox(
        width: 72,
        height: 72,
        child: item.imageUrl.isEmpty
            ? Container(
                color: AppColors.surfaceAlt,
                child: const Icon(Icons.image_outlined,
                    color: AppColors.textHint, size: 28),
              )
            : CachedNetworkImage(
                imageUrl: item.imageUrl,
                fit: BoxFit.cover,
                placeholder: (_, __) => Container(
                  color: AppColors.surfaceAlt,
                  child: const Center(
                    child: SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                  ),
                ),
                errorWidget: (_, __, ___) => Container(
                  color: AppColors.surfaceAlt,
                  child: const Icon(Icons.image_not_supported,
                      color: AppColors.textHint, size: 24),
                ),
              ),
      ),
    );
  }

  Widget _qtyControls() {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surfaceAlt,
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Minus
          _qtyBtn(
            icon: Icons.remove_rounded,
            onTap: item.quantity > 1 ? onDecrement : null,
          ),

          // Quantity
          Container(
            width: 36,
            alignment: Alignment.center,
            child: updating
                ? const SizedBox(
                    width: 14,
                    height: 14,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : Text(
                    '${item.quantity}',
                    style: AppTextStyles.title.copyWith(fontSize: 14),
                  ),
          ),

          // Plus
          _qtyBtn(
            icon: Icons.add_rounded,
            onTap: item.quantity < item.stock ? onIncrement : null,
          ),
        ],
      ),
    );
  }

  Widget _qtyBtn({
    required IconData icon,
    required VoidCallback? onTap,
  }) {
    final enabled = onTap != null;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.md),
        child: SizedBox(
          width: 34,
          height: 34,
          child: Icon(
            icon,
            size: 16,
            color: enabled ? AppColors.primary : AppColors.textHint,
          ),
        ),
      ),
    );
  }

  Widget _deleteBtn() {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onDelete,
        borderRadius: BorderRadius.circular(AppRadius.sm),
        child: const Padding(
          padding: EdgeInsets.all(4),
          child: Icon(
            Icons.delete_outline_rounded,
            size: 20,
            color: AppColors.error,
          ),
        ),
      ),
    );
  }
}