import 'package:flutter/material.dart';
import '../core/tracking_manager.dart';
import '../models/category_model.dart';
import '../services/store_service.dart';
import '../theme/app_colors.dart';
import '../theme/app_radius.dart';
import '../theme/app_shadows.dart';
import '../theme/app_text_styles.dart';
import 'store_screen.dart';

class StoreHubScreen extends StatefulWidget {
  const StoreHubScreen({super.key});

  @override
  State<StoreHubScreen> createState() => _StoreHubScreenState();
}

class _StoreHubScreenState extends State<StoreHubScreen> {
  Map<String, int> _counts = {};
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);

    final counts = <String, int>{};
    for (final c in kStoreCategories) {
      final list = await StoreService.fetchProductsByCategory(c.key);
      counts[c.key] = list.length;
    }

    if (!mounted) return;
    setState(() {
      _counts = counts;
      _loading = false;
    });

    TrackingManager.trackScreen('StoreHubScreen');
  }

  void _openStore(StoreCategory c) {
    TrackingManager.trackClick(
        'storehub_${c.key}', c.label, 'StoreHubScreen');
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => StoreScreen(category: c.key),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: AppBar(
        title: const Text('🛍️ المتاجر'),
        backgroundColor: AppColors.store,
        foregroundColor: Colors.white,
      ),
      body: SafeArea(
        child: RefreshIndicator(
          color: AppColors.store,
          onRefresh: _load,
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              // Hero
              _hero(),
              const SizedBox(height: 20),

              // Section title
              Row(
                children: [
                  Container(
                    width: 4, height: 20,
                    decoration: BoxDecoration(
                      color: AppColors.store,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text('اختر متجرك',
                      style: AppTextStyles.h3.copyWith(fontSize: 16)),
                ],
              ),
              const SizedBox(height: 14),

              // Store cards
              ...kStoreCategories.map((c) {
                final count = _counts[c.key] ?? 0;
                return Padding(
                  padding: const EdgeInsets.only(bottom: 14),
                  child: _storeCard(c, count),
                );
              }),

              const SizedBox(height: 8),
            ],
          ),
        ),
      ),
    );
  }

  Widget _hero() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFFF6B6B), Color(0xFFE53935)],
        ),
        borderRadius: BorderRadius.circular(AppRadius.xl),
        boxShadow: AppShadows.colored(const Color(0xFFFF6B6B)),
      ),
      child: Row(
        children: [
          Container(
            width: 60, height: 60,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(16),
            ),
            alignment: Alignment.center,
            child: const Icon(Icons.shopping_bag_rounded,
                color: Colors.white, size: 32),
          ),
          const SizedBox(width: 14),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('مرحباً بك 🎉',
                    style: TextStyle(
                      color: Colors.white70,
                      fontSize: 13,
                    )),
                SizedBox(height: 2),
                Text('اكتشف متاجرنا',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                    )),
                SizedBox(height: 2),
                // ✅ 4 متاجر
                Text('4 متاجر متنوعة — آلاف المنتجات',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: Colors.white70,
                      fontSize: 11,
                    )),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _storeCard(StoreCategory c, int count) {
    final theme = _themeFor(c.key);
    final isEmpty = count == 0;

    return Material(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(AppRadius.xl),
      child: InkWell(
        borderRadius: BorderRadius.circular(AppRadius.xl),
        onTap: () => _openStore(c),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppRadius.xl),
            boxShadow: AppShadows.soft,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Header
              ClipRRect(
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(AppRadius.xl),
                ),
                child: Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: theme.gradient,
                    ),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 56, height: 56,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.2),
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Text(c.icon,
                            style: const TextStyle(fontSize: 28)),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              c.label,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 18,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Row(
                              children: [
                                Icon(theme.tagIcon,
                                    color: Colors.white70, size: 12),
                                const SizedBox(width: 4),
                                Flexible(
                                  child: Text(
                                    isEmpty
                                        ? 'قريباً'
                                        : '$count منتج متوفر',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      color: Colors.white70,
                                      fontSize: 12,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.2),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.arrow_forward_rounded,
                          color: Colors.white,
                          size: 16,
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              // Body
              Padding(
                padding: const EdgeInsets.all(14),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        c.description,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyles.caption.copyWith(fontSize: 12),
                      ),
                    ),
                    if (!isEmpty)
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 5),
                        decoration: BoxDecoration(
                          color: theme.color.withValues(alpha: 0.12),
                          borderRadius:
                              BorderRadius.circular(AppRadius.pill),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text('ادخل',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  color: theme.color,
                                )),
                            const SizedBox(width: 3),
                            Icon(Icons.arrow_forward_ios_rounded,
                                size: 9, color: theme.color),
                          ],
                        ),
                      )
                    else
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 5),
                        decoration: BoxDecoration(
                          color: AppColors.warning.withValues(alpha: 0.15),
                          borderRadius:
                              BorderRadius.circular(AppRadius.pill),
                        ),
                        child: const Text('🚧 قريباً',
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                              color: AppColors.warning,
                            )),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  _StoreTheme _themeFor(String key) {
    switch (key) {
      case 'electronics':
        return const _StoreTheme(
          color: Color(0xFF1E88E5),
          gradient: [Color(0xFF1E88E5), Color(0xFF0D47A1)],
          tagIcon: Icons.memory_rounded,
        );
      case 'school':
        return const _StoreTheme(
          color: Color(0xFF43A047),
          gradient: [Color(0xFF43A047), Color(0xFF1B5E20)],
          tagIcon: Icons.school_rounded,
        );
      case 'cosmetic':
        return const _StoreTheme(
          color: Color(0xFFEC407A),
          gradient: [Color(0xFFEC407A), Color(0xFF880E4F)],
          tagIcon: Icons.spa_rounded,
        );
      // ✅ السوق المختلط — بني ذهبي
      case 'mixed':
        return const _StoreTheme(
          color: Color(0xFFD4A017),
          gradient: [Color(0xFFD4A017), Color(0xFF8B6914)],
          tagIcon: Icons.storefront_rounded,
        );
      default:
        return const _StoreTheme(
          color: Color(0xFF7E57C2),
          gradient: [Color(0xFF7E57C2), Color(0xFF4527A0)],
          tagIcon: Icons.storefront_rounded,
        );
    }
  }
}

class _StoreTheme {
  final Color color;
  final List<Color> gradient;
  final IconData tagIcon;
  const _StoreTheme({
    required this.color,
    required this.gradient,
    required this.tagIcon,
  });
}