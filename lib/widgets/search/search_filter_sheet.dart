import 'package:flutter/material.dart';
import '../../models/category_model.dart';
import '../../services/search_service.dart';
import '../../core/app_strings.dart';
import '../../theme/app_radius.dart';

import 'package:test_flutter/widgets/common/safe_row.dart';
class SearchFilterSheet extends StatefulWidget {
  final SearchFilters initial;

  const SearchFilterSheet({super.key, required this.initial});

  @override
  State<SearchFilterSheet> createState() => _SearchFilterSheetState();
}

class _SearchFilterSheetState extends State<SearchFilterSheet> {
  late String? _category;
  late bool _featuredOnly;
  late bool _inStockOnly;
  final _minPrice = TextEditingController();
  final _maxPrice = TextEditingController();

  @override
  void initState() {
    super.initState();
    _category = widget.initial.category;
    _featuredOnly = widget.initial.featuredOnly;
    _inStockOnly = widget.initial.inStockOnly;
    if (widget.initial.minPrice != null) {
      _minPrice.text = widget.initial.minPrice!.toStringAsFixed(0);
    }
    if (widget.initial.maxPrice != null) {
      _maxPrice.text = widget.initial.maxPrice!.toStringAsFixed(0);
    }
  }

  @override
  void dispose() {
    _minPrice.dispose();
    _maxPrice.dispose();
    super.dispose();
  }

  // ============================================================
  void _reset() {
    setState(() {
      _category = null;
      _featuredOnly = false;
      _inStockOnly = false;
      _minPrice.clear();
      _maxPrice.clear();
    });
  }

  void _apply() {
    final filters = SearchFilters(
      category: _category,
      featuredOnly: _featuredOnly,
      inStockOnly: _inStockOnly,
      minPrice: double.tryParse(_minPrice.text.trim()),
      maxPrice: double.tryParse(_maxPrice.text.trim()),
    );
    Navigator.pop(context, filters);
  }

  // ============================================================
  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.9,
      ),
      decoration: BoxDecoration(
        color: cs.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: EdgeInsets.only(
            left: 20,
            right: 20,
            top: 12,
            bottom: MediaQuery.of(context).viewInsets.bottom + 20,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Handle
              Center(
                child: Container(
                  width: 44,
                  height: 4,
                  decoration: BoxDecoration(
                    color: cs.outlineVariant,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 18),

              // Header
              Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: cs.primary.withValues(alpha: .12),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Icon(
                      Icons.filter_alt_rounded,
                      color: cs.primary,
                      size: 22,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          AppStrings.t('الفلاتر', 'Filters', 'Filtres'),
                          style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w900,
                            color: cs.onSurface,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          AppStrings.t(
                            'خصّص بحثك',
                            'Customize your search',
                            'Personnalisez votre recherche',
                          ),
                          style: TextStyle(
                            color: cs.onSurfaceVariant,
                            fontSize: 11.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                  TextButton.icon(
                    onPressed: _reset,
                    icon: const Icon(Icons.refresh_rounded, size: 16),
                    label: Text(
                      AppStrings.t('إعادة تعيين', 'Reset', 'Réinitialiser'),
                      style: const TextStyle(fontSize: 12),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 22),

              // ═══ Category ═══
              _sectionLabel(
                AppStrings.t('المتجر', 'Category', 'Catégorie'),
                Icons.category_rounded,
                cs,
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  _chip(
                    icon: Icons.apps_rounded,
                    label: AppStrings.t('الكل', 'All', 'Tous'),
                    selected: _category == null,
                    onTap: () => setState(() => _category = null),
                    cs: cs,
                    isDark: isDark,
                  ),
                  ...kStoreCategories.map(
                    (c) => _chip(
                      icon: _categoryIcon(c.key),
                      label: c.label,
                      selected: _category == c.key,
                      onTap: () => setState(() => _category = c.key),
                      cs: cs,
                      isDark: isDark,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 22),

              // ═══ Price Range ═══
              _sectionLabel(
                AppStrings.t(
                  'نطاق السعر (DA)',
                  'Price range (DA)',
                  'Fourchette de prix (DA)',
                ),
                Icons.attach_money_rounded,
                cs,
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: _priceField(
                      controller: _minPrice,
                      label: AppStrings.t('من', 'From', 'De'),
                      icon: Icons.arrow_upward_rounded,
                      cs: cs,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _priceField(
                      controller: _maxPrice,
                      label: AppStrings.t('إلى', 'To', 'À'),
                      icon: Icons.arrow_downward_rounded,
                      cs: cs,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 22),

              // ═══ Toggles ═══
              _toggleTile(
                icon: Icons.star_rounded,
                color: isDark
                    ? const Color(0xFFFFB74D)
                    : const Color(0xFFF57C00),
                title: AppStrings.t(
                  'المميزة فقط',
                  'Featured only',
                  'En vedette seulement',
                ),
                subtitle: AppStrings.t(
                  'عرض المنتجات المميزة',
                  'Show featured products',
                  'Afficher les produits en vedette',
                ),
                value: _featuredOnly,
                onChanged: (v) => setState(() => _featuredOnly = v),
                cs: cs,
              ),
              const SizedBox(height: 8),
              _toggleTile(
                icon: Icons.check_circle_rounded,
                color: isDark
                    ? const Color(0xFF81C784)
                    : const Color(0xFF43A047),
                title: AppStrings.t(
                  'المتوفر فقط',
                  'Available only',
                  'Disponible seulement',
                ),
                subtitle: AppStrings.t(
                  'استثناء المنتجات النافذة',
                  'Exclude out-of-stock items',
                  'Exclure les articles épuisés',
                ),
                value: _inStockOnly,
                onChanged: (v) => setState(() => _inStockOnly = v),
                cs: cs,
              ),
              const SizedBox(height: 24),

              // ═══ Apply Button ═══
              SizedBox(
                height: 52,
                child: ElevatedButton.icon(
                  onPressed: _apply,
                  icon: const Icon(Icons.check_rounded, size: 20),
                  label: Text(
                    AppStrings.t(
                      'تطبيق الفلاتر',
                      'Apply filters',
                      'Appliquer les filtres',
                    ),
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 15,
                    ),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: cs.primary,
                    foregroundColor: cs.onPrimary,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(AppRadius.md),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ============================================================
  // Section Label
  // ============================================================
  Widget _sectionLabel(String title, IconData icon, ColorScheme cs) {
    return SafeRow(
      children: [
        Container(
          width: 4,
          height: 16,
          decoration: BoxDecoration(
            color: cs.primary,
            borderRadius: BorderRadius.circular(2),
          ),
        ),
        const SizedBox(width: 8),
        Icon(icon, size: 15, color: cs.primary),
        const SizedBox(width: 6),
        Text(
          title,
          style: TextStyle(
            fontSize: 13.5,
            fontWeight: FontWeight.w800,
            color: cs.onSurface,
          ),
        ),
      ],
    );
  }

  // ============================================================
  // Chip
  // ============================================================
  Widget _chip({
    required IconData icon,
    required String label,
    required bool selected,
    required VoidCallback onTap,
    required ColorScheme cs,
    required bool isDark,
  }) {
    return Material(
      color: selected
          ? cs.primary.withValues(alpha: isDark ? .18 : .12)
          : cs.surfaceContainerHighest,
      borderRadius: BorderRadius.circular(999),
      child: InkWell(
        borderRadius: BorderRadius.circular(999),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(999),
            border: Border.all(
              color: selected
                  ? cs.primary.withValues(alpha: .4)
                  : cs.outlineVariant.withValues(alpha: .5),
              width: selected ? 1.5 : 1,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                icon,
                size: 14,
                color: selected ? cs.primary : cs.onSurfaceVariant,
              ),
              const SizedBox(width: 6),
              Flexible(child: Text(
                label, maxLines: 1, overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                  color: selected ? cs.primary : cs.onSurface,
                ),
              )),
            ],
          ),
        ),
      ),
    );
  }

  IconData _categoryIcon(String key) {
    switch (key) {
      case 'electronics':
        return Icons.devices_rounded;
      case 'school':
        return Icons.school_rounded;
      case 'cosmetic':
        return Icons.spa_rounded;
      case 'mixed':
        return Icons.storefront_rounded;
      default:
        return Icons.category_rounded;
    }
  }

  // ============================================================
  // Price Field
  // ============================================================
  Widget _priceField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    required ColorScheme cs,
  }) {
    return TextField(
      controller: controller,
      keyboardType: TextInputType.number,
      style: TextStyle(
        fontSize: 14,
        fontWeight: FontWeight.w700,
        color: cs.onSurface,
      ),
      decoration: InputDecoration(
        hintText: label,
        prefixIcon: Icon(icon, size: 18, color: cs.onSurfaceVariant),
        filled: true,
        fillColor: cs.surfaceContainerHighest,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 14,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
          borderSide: BorderSide(color: cs.primary, width: 1.5),
        ),
      ),
    );
  }

  // ============================================================
  // Toggle Tile
  // ============================================================
  Widget _toggleTile({
    required IconData icon,
    required Color color,
    required String title,
    required String subtitle,
    required bool value,
    required ValueChanged<bool> onChanged,
    required ColorScheme cs,
  }) {
    return Material(
      color: value ? color.withValues(alpha: .08) : cs.surfaceContainerHighest,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: () => onChanged(!value),
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: value
                  ? color.withValues(alpha: .35)
                  : cs.outlineVariant.withValues(alpha: .5),
              width: value ? 1.5 : 1,
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: .15),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: color, size: 20),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                        color: cs.onSurface,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: TextStyle(
                        fontSize: 11,
                        color: cs.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              Switch.adaptive(
                value: value,
                onChanged: onChanged,
                activeColor: color,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
