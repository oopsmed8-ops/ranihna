import 'package:flutter/material.dart';
import '../../core/app_strings.dart';
import '../../theme/app_radius.dart';

class CartBottomBar extends StatelessWidget {
  final int itemCount;
  final double total;
  final bool loading;
  final VoidCallback onCheckout;

  const CartBottomBar({
    super.key,
    required this.itemCount,
    required this.total,
    required this.onCheckout,
    this.loading = false,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final successColor = isDark
        ? const Color(0xFF81C784)
        : const Color(0xFF43A047);

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
      decoration: BoxDecoration(
        color: cs.surface,
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(AppRadius.xl),
        ),
        border: Border(
          top: BorderSide(color: cs.outlineVariant.withValues(alpha: .4)),
        ),
        boxShadow: isDark
            ? null
            : [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.06),
                  blurRadius: 16,
                  offset: const Offset(0, -4),
                ),
              ],
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // ═══ Summary Row ═══
            Row(
              children: [
                // Item count chip
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: cs.primary.withValues(alpha: .12),
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(
                      color: cs.primary.withValues(alpha: .25),
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.shopping_basket_rounded,
                        size: 14,
                        color: cs.primary,
                      ),
                      const SizedBox(width: 5),
                      Flexible(child: Text(
                        AppStrings.t(
                          '$itemCount منتج',
                          '$itemCount items',
                          '$itemCount articles',
                        ), maxLines: 1, overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                          color: cs.primary,
                        ),
                      )),
                    ],
                  ),
                ),
                const Spacer(),

                // Total
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      AppStrings.t('المجموع', 'Total', 'Total'),
                      style: TextStyle(
                        fontSize: 11,
                        color: cs.onSurfaceVariant,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${total.toStringAsFixed(0)} DA',
                      style: TextStyle(
                        color: successColor,
                        fontSize: 20,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ],
                ),
              ],
            ),

            const SizedBox(height: 12),

            // ═══ Checkout Button ═══
            SizedBox(
              width: double.infinity,
              height: 52,
              child: ElevatedButton.icon(
                onPressed: loading ? null : onCheckout,
                icon: loading
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          color: Colors.white,
                          strokeWidth: 2.4,
                        ),
                      )
                    : const Icon(Icons.check_circle_rounded, size: 20),
                label: Text(
                  AppStrings.checkout,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: successColor,
                  foregroundColor: Colors.white,
                  disabledBackgroundColor: successColor.withValues(alpha: .45),
                  disabledForegroundColor: Colors.white.withValues(alpha: .8),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppRadius.md),
                  ),
                  elevation: isDark ? 0 : 3,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
