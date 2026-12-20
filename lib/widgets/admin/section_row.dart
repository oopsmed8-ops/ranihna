import 'package:flutter/material.dart';
import '../../core/app_strings.dart';
import '../../theme/app_radius.dart';
import 'product_row_card.dart';

class SectionRow extends StatelessWidget {
  final Map<String, dynamic> section;
  final List<Map<String, dynamic>> products;
  final VoidCallback onEditSection;
  final VoidCallback onDeleteSection;
  final VoidCallback onToggleSection;
  final VoidCallback onAddProduct;
  final void Function(Map<String, dynamic>) onEditProduct;
  final void Function(Map<String, dynamic>) onDeleteProduct;
  final void Function(Map<String, dynamic>) onToggleFeatured;

  const SectionRow({
    super.key,
    required this.section,
    required this.products,
    required this.onEditSection,
    required this.onDeleteSection,
    required this.onToggleSection,
    required this.onAddProduct,
    required this.onEditProduct,
    required this.onDeleteProduct,
    required this.onToggleFeatured,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final isActive = section['is_active'] == true || section['is_active'] == 1;
    final icon = section['icon']?.toString() ?? '📂';
    final title = section['title']?.toString() ?? '';

    final accent = isActive ? cs.primary : cs.onSurfaceVariant;

    return Container(
      margin: const EdgeInsets.only(bottom: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ═══ Header ═══
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                // Icon
                Container(
                  width: 42,
                  height: 42,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: accent.withValues(alpha: .12),
                    borderRadius: BorderRadius.circular(AppRadius.md),
                    border: Border.all(color: accent.withValues(alpha: .25)),
                  ),
                  child: Text(icon, style: const TextStyle(fontSize: 20)),
                ),
                const SizedBox(width: 10),

                // Title + Count
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Row(
                        children: [
                          Flexible(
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
                          const SizedBox(width: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 7,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: isActive
                                  ? cs.primary.withValues(alpha: .15)
                                  : cs.onSurfaceVariant.withValues(alpha: .15),
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              isActive
                                  ? AppStrings.t('نشط', 'Active', 'Actif')
                                  : AppStrings.t('مخفي', 'Hidden', 'Masqué'),
                              style: TextStyle(
                                fontSize: 9.5,
                                fontWeight: FontWeight.w800,
                                color: isActive
                                    ? cs.primary
                                    : cs.onSurfaceVariant,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 2),
                      Text(
                        AppStrings.t(
                          '${products.length} منتج',
                          '${products.length} products',
                          '${products.length} produits',
                        ),
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                          color: cs.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),

                // Actions
                _iconBtn(
                  context,
                  icon: isActive
                      ? Icons.visibility_rounded
                      : Icons.visibility_off_rounded,
                  color: isActive
                      ? (isDark ? const Color(0xFF81C784) : cs.primary)
                      : cs.onSurfaceVariant,
                  tooltip: isActive
                      ? AppStrings.t('إخفاء', 'Hide', 'Masquer')
                      : AppStrings.t('إظهار', 'Show', 'Afficher'),
                  onTap: onToggleSection,
                ),
                _iconBtn(
                  context,
                  icon: Icons.edit_rounded,
                  color: cs.primary,
                  tooltip: AppStrings.t('تعديل', 'Edit', 'Modifier'),
                  onTap: onEditSection,
                ),
                _iconBtn(
                  context,
                  icon: Icons.delete_rounded,
                  color: cs.error,
                  tooltip: AppStrings.t('حذف', 'Delete', 'Supprimer'),
                  onTap: onDeleteSection,
                ),
                _iconBtn(
                  context,
                  icon: Icons.add_rounded,
                  color: cs.primary,
                  tooltip: AppStrings.t('إضافة منتج', 'Add product', 'Ajouter'),
                  onTap: onAddProduct,
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),

          // ═══ Products Row ═══
          if (products.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: cs.surfaceContainerHighest,
                  borderRadius: BorderRadius.circular(AppRadius.lg),
                  border: Border.all(
                    color: cs.outlineVariant.withValues(alpha: .5),
                  ),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.inventory_2_outlined,
                      color: cs.onSurfaceVariant.withValues(alpha: .6),
                      size: 22,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        AppStrings.t(
                          'لا توجد منتجات في هذا القسم',
                          'No products in this section',
                          'Aucun produit dans cette section',
                        ),
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                          color: cs.onSurfaceVariant,
                        ),
                      ),
                    ),
                    TextButton.icon(
                      onPressed: onAddProduct,
                      icon: const Icon(Icons.add_rounded, size: 16),
                      label: Text(AppStrings.t('إضافة', 'Add', 'Ajouter')),
                    ),
                  ],
                ),
              ),
            )
          else
            SizedBox(
              height: 220,
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.only(left: 16, right: 16),
                itemCount: products.length,
                itemBuilder: (_, i) => Padding(
                  padding: EdgeInsets.only(
                    right: i == products.length - 1 ? 0 : 10,
                  ),
                  child: ProductRowCard(
                    product: products[i],
                    onEdit: () => onEditProduct(products[i]),
                    onDelete: () => onDeleteProduct(products[i]),
                    onToggleFeatured: () => onToggleFeatured(products[i]),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  // ============================================================
  Widget _iconBtn(
    BuildContext context, {
    required IconData icon,
    required Color color,
    required VoidCallback onTap,
    String? tooltip,
  }) {
    final cs = Theme.of(context).colorScheme;

    final button = Material(
      color: color.withValues(alpha: .08),
      borderRadius: BorderRadius.circular(AppRadius.sm),
      child: InkWell(
        borderRadius: BorderRadius.circular(AppRadius.sm),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(8),
          child: Icon(icon, color: color, size: 18),
        ),
      ),
    );

    return Padding(
      padding: const EdgeInsets.only(left: 6),
      child: tooltip != null
          ? Tooltip(
              message: tooltip,
              waitDuration: const Duration(milliseconds: 400),
              decoration: BoxDecoration(
                color: cs.inverseSurface,
                borderRadius: BorderRadius.circular(8),
              ),
              textStyle: TextStyle(
                color: cs.onInverseSurface,
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
              ),
              child: button,
            )
          : button,
    );
  }
}
