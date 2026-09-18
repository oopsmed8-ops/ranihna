import 'package:flutter/material.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_radius.dart';
import '../../theme/app_text_styles.dart';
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
    final isActive = section['is_active'] == true || section['is_active'] == 1;
    final icon = section['icon']?.toString() ?? '📂';
    final title = section['title']?.toString() ?? '';

    return Container(
      margin: const EdgeInsets.only(bottom: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // === Header ===
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: (isActive ? AppColors.primary : AppColors.textHint)
                        .withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(AppRadius.md),
                  ),
                  child: Text(icon, style: const TextStyle(fontSize: 20)),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title, style: AppTextStyles.title),
                      Text(
                        '${products.length} منتج',
                        style: AppTextStyles.caption,
                      ),
                    ],
                  ),
                ),
                _iconBtn(
                  icon: isActive
                      ? Icons.visibility_rounded
                      : Icons.visibility_off_rounded,
                  color: isActive
                      ? AppColors.success
                      : AppColors.textHint,
                  onTap: onToggleSection,
                ),
                _iconBtn(
                  icon: Icons.edit_rounded,
                  color: AppColors.info,
                  onTap: onEditSection,
                ),
                _iconBtn(
                  icon: Icons.delete_rounded,
                  color: AppColors.error,
                  onTap: onDeleteSection,
                ),
                _iconBtn(
                  icon: Icons.add_rounded,
                  color: AppColors.primary,
                  onTap: onAddProduct,
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),

          // === Products Horizontal ===
          if (products.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(AppRadius.lg),
                  border: Border.all(color: AppColors.border),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.inbox_outlined,
                        color: AppColors.textHint),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'لا توجد منتجات في هذا القسم',
                        style: AppTextStyles.caption,
                      ),
                    ),
                    TextButton.icon(
                      onPressed: onAddProduct,
                      icon: const Icon(Icons.add, size: 16),
                      label: const Text('إضافة'),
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
                padding: const EdgeInsets.only(left: 16, right: 4),
                itemCount: products.length,
                itemBuilder: (_, i) => ProductRowCard(
                  product: products[i],
                  onEdit: () => onEditProduct(products[i]),
                  onDelete: () => onDeleteProduct(products[i]),
                  onToggleFeatured: () => onToggleFeatured(products[i]),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _iconBtn({
    required IconData icon,
    required Color color,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(AppRadius.sm),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(8),
          child: Icon(icon, color: color, size: 20),
        ),
      ),
    );
  }
}