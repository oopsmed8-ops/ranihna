// lib/widgets/admin/store_drawer.dart

import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../../models/home_section_model.dart';
import '../../core/app_strings.dart';
import '../../theme/app_radius.dart';

import 'package:test_flutter/widgets/common/safe_row.dart';
class StoreDrawer extends StatelessWidget {
  final List<HomeSectionModel> stores;
  final int? selectedStoreId; // null = "كل المتاجر"
  final ValueChanged<int?> onSelect;

  const StoreDrawer({
    super.key,
    required this.stores,
    required this.selectedStoreId,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Drawer(
      backgroundColor: cs.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.horizontal(
          left: Radius.circular(AppRadius.xxl),
        ),
      ),
      child: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // ═══════ Header ═══════
            Container(
              margin: const EdgeInsets.all(12),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: isDark
                      ? [const Color(0xFF1A2332), const Color(0xFF0F1620)]
                      : [const Color(0xFF0D47A1), const Color(0xFF1E88E5)],
                ),
                borderRadius: BorderRadius.circular(AppRadius.xl),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.storefront_rounded,
                    color: Colors.white.withValues(alpha: .95),
                    size: 24,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      AppStrings.t(
                        'اختر المتجر',
                        'Choose a store',
                        'Choisir une boutique',
                      ),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // ═══════ كل المتاجر ═══════
            _buildTile(
              context: context,
              title: AppStrings.t(
                'كل المتاجر',
                'All stores',
                'Toutes les boutiques',
              ),
              subtitle: AppStrings.t(
                'عرض جميع المنتجات',
                'Show all products',
                'Afficher tous les produits',
              ),
              icon: Icons.grid_view_rounded,
              color: cs.primary,
              logoUrl: null,
              isSelected: selectedStoreId == null,
              onTap: () {
                Navigator.pop(context);
                onSelect(null);
              },
            ),

            Divider(height: 1, color: cs.outlineVariant.withValues(alpha: .5)),

            // ═══════ قائمة المتاجر ═══════
            Expanded(
              child: stores.isEmpty
                  ? Center(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.storefront_outlined,
                              size: 48,
                              color: cs.onSurfaceVariant.withValues(alpha: .4),
                            ),
                            const SizedBox(height: 12),
                            Text(
                              AppStrings.t(
                                'لا توجد متاجر',
                                'No stores',
                                'Aucune boutique',
                              ),
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: cs.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.symmetric(
                        vertical: 8,
                        horizontal: 8,
                      ),
                      itemCount: stores.length,
                      itemBuilder: (_, i) {
                        final s = stores[i];
                        return _buildTile(
                          context: context,
                          title: s.title,
                          subtitle: '#${s.displayOrder + 1}',
                          icon: Icons.storefront_rounded,
                          color: cs.tertiary,
                          logoUrl: s.logoUrl,
                          emojiFallback: s.icon,
                          isSelected: selectedStoreId == s.id,
                          onTap: () {
                            Navigator.pop(context);
                            onSelect(s.id);
                          },
                        );
                      },
                    ),
            ),

            // ═══════ Footer ═══════
            Padding(
              padding: const EdgeInsets.all(12),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  vertical: 8,
                  horizontal: 12,
                ),
                decoration: BoxDecoration(
                  color: cs.surfaceContainerHighest,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: SafeRow(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.store_rounded,
                      size: 14,
                      color: cs.onSurfaceVariant,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      AppStrings.t(
                        '${stores.length} متجر',
                        '${stores.length} stores',
                        '${stores.length} boutiques',
                      ),
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        color: cs.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTile({
    required BuildContext context,
    required String title,
    required String subtitle,
    required IconData icon,
    required Color color,
    required String? logoUrl,
    required bool isSelected,
    required VoidCallback onTap,
    String? emojiFallback,
  }) {
    final cs = Theme.of(context).colorScheme;
    final hasLogo = logoUrl != null && logoUrl!.isNotEmpty;

    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Material(
        color: isSelected ? color.withValues(alpha: 0.12) : Colors.transparent,
        borderRadius: BorderRadius.circular(AppRadius.md),
        child: InkWell(
          borderRadius: BorderRadius.circular(AppRadius.md),
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(AppRadius.md),
              border: Border.all(
                color: isSelected ? color : Colors.transparent,
                width: 1.5,
              ),
            ),
            child: Row(
              children: [
                // Avatar (Logo/Icon/Emoji)
                Container(
                  width: 46,
                  height: 46,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: color.withValues(alpha: 0.15),
                    border: Border.all(
                      color: color.withValues(alpha: 0.4),
                      width: 1.5,
                    ),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: hasLogo
                      ? CachedNetworkImage(
                          imageUrl: logoUrl!,
                          fit: BoxFit.cover,
                          placeholder: (_, __) =>
                              Container(color: color.withValues(alpha: 0.1)),
                          errorWidget: (_, __, ___) => _fallback(
                            icon: icon,
                            emoji: emojiFallback,
                            color: color,
                          ),
                        )
                      : _fallback(
                          icon: icon,
                          emoji: emojiFallback,
                          color: color,
                        ),
                ),
                const SizedBox(width: 12),

                // Title + Subtitle
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: isSelected
                              ? FontWeight.w800
                              : FontWeight.w600,
                          color: isSelected ? color : cs.onSurface,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        subtitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w500,
                          color: cs.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),

                if (isSelected)
                  Icon(Icons.check_circle_rounded, color: color, size: 20),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _fallback({
    required IconData icon,
    required Color color,
    String? emoji,
  }) {
    if (emoji != null && emoji.isNotEmpty) {
      return Center(child: Text(emoji, style: const TextStyle(fontSize: 22)));
    }
    return Icon(icon, color: color, size: 22);
  }
}
