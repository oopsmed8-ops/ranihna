import 'package:flutter/material.dart';
import '../../models/category_model.dart';
import '../../services/search_service.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_radius.dart';
import '../../theme/app_text_styles.dart';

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

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.only(
        left: 20,
        right: 20,
        top: 12,
        bottom: MediaQuery.of(context).viewInsets.bottom + 20,
      ),
      decoration: const BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 44, height: 4,
                decoration: BoxDecoration(
                  color: AppColors.border,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 16),

            Row(
              children: [
                Text('🔍 الفلاتر', style: AppTextStyles.h3),
                const Spacer(),
                TextButton(
                  onPressed: _reset,
                  child: const Text('إعادة تعيين'),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // Category
            Text('المتجر', style: AppTextStyles.title),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _chip(
                  label: '📦 الكل',
                  selected: _category == null,
                  onTap: () => setState(() => _category = null),
                ),
                ...kStoreCategories.map((c) => _chip(
                      label: '${c.icon} ${c.label}',
                      selected: _category == c.key,
                      onTap: () => setState(() => _category = c.key),
                    )),
              ],
            ),
            const SizedBox(height: 16),

            // Price range
            Text('نطاق السعر (DA)', style: AppTextStyles.title),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _minPrice,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      hintText: 'من',
                      prefixIcon: Icon(Icons.arrow_upward_rounded, size: 18),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: TextField(
                    controller: _maxPrice,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      hintText: 'إلى',
                      prefixIcon: Icon(Icons.arrow_downward_rounded, size: 18),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // Switches
            SwitchListTile(
              value: _featuredOnly,
              onChanged: (v) => setState(() => _featuredOnly = v),
              contentPadding: EdgeInsets.zero,
              activeColor: Colors.amber,
              title: const Row(
                children: [
                  Icon(Icons.star_rounded, color: Colors.amber),
                  SizedBox(width: 8),
                  Text('المميزة فقط ⭐'),
                ],
              ),
            ),
            SwitchListTile(
              value: _inStockOnly,
              onChanged: (v) => setState(() => _inStockOnly = v),
              contentPadding: EdgeInsets.zero,
              activeColor: AppColors.success,
              title: const Row(
                children: [
                  Icon(Icons.check_circle_rounded, color: AppColors.success),
                  SizedBox(width: 8),
                  Text('المتوفر فقط ✅'),
                ],
              ),
            ),
            const SizedBox(height: 16),

            SizedBox(
              height: 50,
              child: ElevatedButton.icon(
                onPressed: _apply,
                icon: const Icon(Icons.check_rounded),
                label: const Text('تطبيق الفلاتر',
                    style: TextStyle(fontWeight: FontWeight.w700)),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppRadius.md),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _chip({
    required String label,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return FilterChip(
      selected: selected,
      label: Text(label),
      onSelected: (_) => onTap(),
      selectedColor: AppColors.primary.withValues(alpha: 0.2),
      checkmarkColor: AppColors.primary,
      labelStyle: TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w600,
        color: selected ? AppColors.primary : AppColors.textPrimary,
      ),
    );
  }
}