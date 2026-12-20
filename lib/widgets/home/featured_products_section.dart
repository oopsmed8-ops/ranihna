import 'package:flutter/material.dart';
import '../../models/product_model.dart';
import '../../core/app_strings.dart';
import '../../core/app_locale.dart';
import 'product_card.dart';

import 'package:test_flutter/widgets/common/safe_row.dart';
class FeaturedProductsSection extends StatelessWidget {
  final List<ProductModel> products;
  const FeaturedProductsSection({super.key, required this.products});

  @override
  Widget build(BuildContext context) {
    if (products.isEmpty) return const SizedBox.shrink();

    final cs = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: SafeRow(
            children: [
              Container(
                width: 4,
                height: 20,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: isDark
                        ? [const Color(0xFFFFB74D), const Color(0xFFFF8A65)]
                        : [const Color(0xFFFFB300), const Color(0xFFF57C00)],
                  ),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(width: 10),
              Icon(
                Icons.star_rounded,
                size: 18,
                color: isDark
                    ? const Color(0xFFFFB74D)
                    : const Color(0xFFFFB300),
              ),
              const SizedBox(width: 6),
              Text(
                AppStrings.t(
                  'العروض المميزة',
                  'Featured offers',
                  'Offres en vedette',
                ),
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w900,
                  color: cs.onSurface,
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color:
                      (isDark
                              ? const Color(0xFFFFB74D)
                              : const Color(0xFFFFB300))
                          .withValues(alpha: .15),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  '${products.length}',
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w800,
                    color: isDark
                        ? const Color(0xFFFFB74D)
                        : const Color(0xFFFFB300),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        SizedBox(
          height: 244,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            itemCount: products.length,
            separatorBuilder: (_, __) => const SizedBox(width: 10),
            itemBuilder: (_, i) => ProductCard(product: products[i]),
          ),
        ),
      ],
    );
  }
}
