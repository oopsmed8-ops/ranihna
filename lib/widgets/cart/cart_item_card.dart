import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../../core/app_strings.dart';
import '../../models/cart_item_model.dart';
import '../../theme/app_radius.dart';

import 'package:test_flutter/widgets/common/safe_row.dart';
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
    final cs = Theme.of(context).colorScheme;

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: cs.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: cs.outlineVariant.withValues(alpha: .5)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildImage(context),
            const SizedBox(width: 12),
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
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w800,
                            color: cs.onSurface,
                            height: 1.3,
                          ),
                        ),
                      ),
                      _deleteBtn(context),
                    ],
                  ),
                  const SizedBox(height: 4),

                  // Unit price
                  Text(
                    AppStrings.t(
                      '${item.price.toStringAsFixed(0)} DA / وحدة',
                      '${item.price.toStringAsFixed(0)} DA / unit',
                      '${item.price.toStringAsFixed(0)} DA / unité',
                    ),
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                      color: cs.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 10),

                  // Quantity + Total
                  SafeRow(
                    children: [
                      _qtyControls(context),
                      const Spacer(),
                      Text(
                        '${item.lineTotal.toStringAsFixed(0)} DA',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w900,
                          color: cs.primary,
                        ),
                      ),
                    ],
                  ),

                  // Stock warning
                  if (item.exceedsStock) ...[
                    const SizedBox(height: 6),
                    SafeRow(
                      children: [
                        Icon(
                          Icons.warning_amber_rounded,
                          size: 13,
                          color: cs.error,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          AppStrings.t(
                            'الكمية تتجاوز المخزون',
                            'Quantity exceeds stock',
                            'Quantité dépasse le stock',
                          ),
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: cs.error,
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ============================================================
  Widget _buildImage(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return ClipRRect(
      borderRadius: BorderRadius.circular(AppRadius.md),
      child: SizedBox(
        width: 76,
        height: 76,
        child: item.imageUrl.isEmpty
            ? Container(
                color: cs.surfaceContainerHighest,
                child: Icon(
                  Icons.image_outlined,
                  color: cs.onSurfaceVariant.withValues(alpha: .5),
                  size: 28,
                ),
              )
            : CachedNetworkImage(
                imageUrl: item.imageUrl,
                fit: BoxFit.cover,
                placeholder: (_, __) => Container(
                  color: cs.surfaceContainerHighest,
                  child: const Center(
                    child: SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                  ),
                ),
                errorWidget: (_, __, ___) => Container(
                  color: cs.surfaceContainerHighest,
                  child: Icon(
                    Icons.image_not_supported_rounded,
                    color: cs.onSurfaceVariant.withValues(alpha: .5),
                    size: 24,
                  ),
                ),
              ),
      ),
    );
  }

  // ============================================================
  Widget _qtyControls(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Container(
      decoration: BoxDecoration(
        color: cs.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: cs.outlineVariant.withValues(alpha: .5)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _qtyBtn(
            context,
            icon: Icons.remove_rounded,
            onTap: item.quantity > 1 ? onDecrement : null,
          ),
          Container(
            width: 38,
            alignment: Alignment.center,
            child: updating
                ? const SizedBox(
                    width: 14,
                    height: 14,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : Text(
                    '${item.quantity}',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w900,
                      color: cs.onSurface,
                    ),
                  ),
          ),
          _qtyBtn(
            context,
            icon: Icons.add_rounded,
            onTap: item.quantity < item.stock ? onIncrement : null,
          ),
        ],
      ),
    );
  }

  Widget _qtyBtn(
    BuildContext context, {
    required IconData icon,
    required VoidCallback? onTap,
  }) {
    final cs = Theme.of(context).colorScheme;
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
            color: enabled
                ? cs.primary
                : cs.onSurfaceVariant.withValues(alpha: .4),
          ),
        ),
      ),
    );
  }

  // ============================================================
  Widget _deleteBtn(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Material(
      color: cs.error.withValues(alpha: .08),
      borderRadius: BorderRadius.circular(8),
      child: InkWell(
        onTap: onDelete,
        borderRadius: BorderRadius.circular(8),
        child: Padding(
          padding: const EdgeInsets.all(6),
          child: Icon(Icons.delete_outline_rounded, size: 18, color: cs.error),
        ),
      ),
    );
  }
}
