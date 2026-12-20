import 'dart:async';
import 'package:flutter/material.dart';
import '../core/app_strings.dart';
import '../core/localized_text.dart';
import '../core/session_manager.dart';
import '../core/tracking_manager.dart';
import '../services/store_service.dart';
import '../theme/app_colors.dart';
import '../theme/app_radius.dart';
import '../theme/app_shadows.dart';
import '../theme/app_text_styles.dart';
import '../widgets/common/app_empty.dart';
import '../widgets/common/store_card_skeleton.dart';
import '../widgets/store/store_details_sheet.dart';
import '../widgets/store/store_header_card.dart';
import 'admin_stores_screen.dart';
import 'cart_screen.dart';
import 'store_screen.dart';

import 'package:test_flutter/widgets/common/safe_row.dart';
class StoreHubScreen extends StatefulWidget {
  const StoreHubScreen({super.key});

  @override
  State<StoreHubScreen> createState() => _StoreHubScreenState();
}

class _StoreHubScreenState extends State<StoreHubScreen> {
  // ============================================================
  // State
  // ============================================================
  List<Map<String, dynamic>> _stores = [];
  Map<String, int> _counts = {};
  bool _loadingStores = true;
  bool _loadingCounts = false;
  bool _isOffline = false;
  String? _error;
  bool _isAdmin = false;
  int _cartCount = 0;

  Timer? _retryTimer;

  @override
  void initState() {
    super.initState();
    _init();
  }

  @override
  void dispose() {
    _retryTimer?.cancel();
    super.dispose();
  }

  // ============================================================
  // Init
  // ============================================================
  Future<void> _init() async {
    _loadSideData();
    await _loadStores();
  }

  Future<void> _loadSideData() async {
    try {
      final results = await Future.wait([
        SessionManager.isAdmin(),
        StoreService.fetchCartCount(),
      ]);
      if (!mounted) return;
      setState(() {
        _isAdmin = results[0] as bool;
        _cartCount = results[1] as int;
      });
    } catch (_) {}
  }

  // ============================================================
  // Load Stores
  // ============================================================
  Future<void> _loadStores() async {
    setState(() {
      _loadingStores = true;
      _error = null;
      _isOffline = false;
    });

    try {
      final sections = await StoreService.fetchFullSections();

      if (!mounted) return;

      sections.sort((a, b) {
        final oa = (a['display_order'] ?? 0) as int;
        final ob = (b['display_order'] ?? 0) as int;
        return oa.compareTo(ob);
      });

      setState(() {
        _stores = sections;
        _loadingStores = false;
        _error = sections.isEmpty ? AppStrings.noStoresYet : null;
      });

      if (sections.isNotEmpty) {
        _loadCounts(sections);
      }

      TrackingManager.trackScreen('StoreHubScreen');
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loadingStores = false;
        _isOffline = true;
        _error = AppStrings.storeUnavailableConnection;
      });
    }
  }

  // ============================================================
  // Load Counts (Background)
  // ============================================================
  Future<void> _loadCounts(List<Map<String, dynamic>> sections) async {
    if (_loadingCounts) return;

    setState(() => _loadingCounts = true);

    final counts = <String, int>{};

    await Future.wait(
      sections.map((s) async {
        final id = s['id'];
        if (id is! int) return;
        try {
          final products = await StoreService.fetchSectionProducts(id);
          counts[id.toString()] = products.length;
        } catch (_) {
          counts[id.toString()] = 0;
        }
      }),
    );

    if (!mounted) return;

    setState(() {
      _counts = counts;
      _loadingCounts = false;
    });
  }

  // ============================================================
  // Refresh
  // ============================================================
  Future<void> _refresh() async {
    await Future.wait([
      _loadStores(),
      _loadSideData(),
    ]);
  }

  // ============================================================
  // Navigation
  // ============================================================
  void _openStore(int id, String title, String icon) {
    TrackingManager.trackClick('storehub_$id', title, 'StoreHubScreen');
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => StoreScreen(
          sectionId: id,
          sectionTitle: title,
          sectionIcon: icon,
        ),
      ),
    ).then((_) {
      if (mounted) _loadCounts(_stores);
    });
  }

  void _openAllProducts() {
    TrackingManager.trackClick(
        'storehub_all', AppStrings.allProducts, 'StoreHubScreen');
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => StoreScreen(
          sectionTitle: AppStrings.allProducts,
          sectionIcon: '🛍️',
        ),
      ),
    );
  }

  Future<void> _openCart() async {
    TrackingManager.trackClick('storehub_cart', AppStrings.t('السلة', 'Cart', 'Panier'), 'StoreHubScreen');
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const CartScreen()),
    );
    if (!mounted) return;
    final count = await StoreService.fetchCartCount();
    if (mounted) setState(() => _cartCount = count);
  }

  Future<void> _openStoresManager() async {
    TrackingManager.trackClick(
        'storehub_manage', AppStrings.t('إدارة المتاجر', 'Manage stores', 'Gérer les boutiques'), 'StoreHubScreen');
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const AdminStoresScreen()),
    );
    if (mounted) await _refresh();
  }

  void _openStoreDetails(Map<String, dynamic> s) {
    TrackingManager.trackClick(
      'storehub_details_${s['id']}',
      s['title']?.toString() ?? 'متجر',
      'StoreHubScreen',
    );

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => StoreDetailsSheet(
        store: s,
        onEnter: () => _openStore(
          s['id'] ?? 0,
          s['title']?.toString() ?? '',
          s['icon']?.toString() ?? '📦',
        ),
      ),
    );
  }

  // ============================================================
  // Build
  // ============================================================
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        title: Text(
          '🛍️ ${AppStrings.store}',
          style: TextStyle(
            color: Theme.of(context).colorScheme.onSurface,
            fontSize: 18,
            fontWeight: FontWeight.w800,
          ),
        ),
        backgroundColor: Theme.of(context).colorScheme.surface,
        foregroundColor: Theme.of(context).colorScheme.onSurface,
        titleTextStyle: TextStyle(
          color: Theme.of(context).colorScheme.onSurface,
          fontSize: 17,
          fontWeight: FontWeight.w800,
        ),
        iconTheme: IconThemeData(
          color: Theme.of(context).colorScheme.onSurface,
        ),
        actionsIconTheme: IconThemeData(
          color: Theme.of(context).colorScheme.onSurface,
        ),
        surfaceTintColor: Colors.transparent,
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(
            height: 1,
            color: AppColors.store.withValues(alpha: Theme.of(context).brightness == Brightness.dark ? 0.55 : 0.28),
          ),
        ),
        actions: [
          // ✅ زر السلة — في الأعلى (مع Badge)
          _buildCartButton(),
          // زر إدارة المتاجر — للأدمن
          if (_isAdmin)
            IconButton(
              icon: const Icon(Icons.tune_rounded),
              tooltip: AppStrings.t('إدارة المتاجر', 'Manage stores', 'Gérer les boutiques'),
              onPressed: _openStoresManager,
            ),
        ],
      ),
      body: SafeArea(child: _buildBody()),
    );
  }

  // ============================================================
  // ✅ زر السلة — في AppBar
  // ============================================================
  Widget _buildCartButton() {
    return Padding(
      padding: const EdgeInsets.only(right: 4),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: _openCart,
          child: Padding(
            padding: const EdgeInsets.all(8),
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                const Icon(
                  Icons.shopping_cart_rounded,
                  color: Colors.white,
                  size: 24,
                ),
                if (_cartCount > 0)
                  Positioned(
                    top: -6,
                    right: -8,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 5, vertical: 1),
                      constraints: const BoxConstraints(minWidth: 18),
                      decoration: BoxDecoration(
                        color: AppColors.error,
                        borderRadius: BorderRadius.circular(999),
                        border:
                            Border.all(color: Colors.white, width: 1.5),
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        _cartCount > 99 ? '99+' : '$_cartCount',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 9.5,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildBody() {
    if (_loadingStores) {
      return _buildSkeletons();
    }

    if (_isOffline) {
      return _buildOffline();
    }

    if (_stores.isEmpty) {
      return RefreshIndicator(
        color: AppColors.store,
        onRefresh: _refresh,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          children: [
            const SizedBox(height: 100),
            AppEmpty(
              message: '📭 ${AppStrings.noStoresYet}',
              icon: Icons.storefront_outlined,
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      color: AppColors.store,
      onRefresh: _refresh,
      child: CustomScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: [
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
              child: _allProductsCard(),
            ),
          ),

          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 24, 16, 12),
              child: _sectionTitle(
                AppStrings.storesAvailable,
                subtitle: AppStrings.storeCount(_stores.length),
              ),
            ),
          ),

          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 100),
            sliver: SliverList(
              delegate: SliverChildBuilderDelegate(
                (_, i) {
                  final s = _stores[i];
                  final id = s['id'] ?? 0;
                  final count = _counts[id.toString()];
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 14),
                    child: _storeCard(s, count),
                  );
                },
                childCount: _stores.length,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // Skeletons
  // ============================================================
  Widget _buildSkeletons() {
    return ListView(
      physics: const NeverScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
      children: const [
        SizedBox(height: 84),
        SizedBox(height: 24),
        StoreCardSkeleton(),
        StoreCardSkeleton(),
        StoreCardSkeleton(),
      ],
    );
  }

  // ============================================================
  // Offline
  // ============================================================
  Widget _buildOffline() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 100,
              height: 100,
              decoration: BoxDecoration(
                color: AppColors.error.withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.wifi_off_rounded,
                size: 48,
                color: AppColors.error,
              ),
            ),
            const SizedBox(height: 20),
            Text(
              AppStrings.noConnection,
              style: AppTextStyles.h3,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              AppStrings.checkInternetAndRetry,
              style: AppTextStyles.bodyMuted,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            ElevatedButton.icon(
              onPressed: _refresh,
              icon: const Icon(Icons.refresh_rounded, size: 18),
              label: Text(AppStrings.retry),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.store,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(
                    horizontal: 24, vertical: 12),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppRadius.md),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ============================================================
  // All Products Card
  // ============================================================
  Widget _allProductsCard() {
    return Material(
      color: Theme.of(context).colorScheme.surface,
      borderRadius: BorderRadius.circular(AppRadius.xl),
      child: InkWell(
        borderRadius: BorderRadius.circular(AppRadius.xl),
        onTap: _openAllProducts,
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppRadius.xl),
            boxShadow: AppShadows.soft,
            border: Border.all(
              color: AppColors.primary.withValues(alpha: 0.15),
              width: 1.5,
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 52,
                height: 52,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      Theme.of(context).colorScheme.primary,
                      Theme.of(context).colorScheme.primaryContainer,
                    ],
                  ),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Icon(Icons.grid_view_rounded,
                    color: Colors.white, size: 24),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(AppStrings.allProducts,
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          color: Theme.of(context).colorScheme.onSurface,
                        )),
                    SizedBox(height: 2),
                    Text(AppStrings.browseAllProducts,
                        style: TextStyle(
                          fontSize: 11,
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        )),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.12),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.arrow_forward_rounded,
                    color: AppColors.primary, size: 16),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ============================================================
  // Section Title
  // ============================================================
  Widget _sectionTitle(String text, {String? subtitle}) {
    return SafeRow(
      children: [
        Container(
          width: 4,
          height: 20,
          decoration: BoxDecoration(
            color: AppColors.store,
            borderRadius: BorderRadius.circular(2),
          ),
        ),
        const SizedBox(width: 8),
        Text(text, style: AppTextStyles.h3.copyWith(fontSize: 16)),
        if (subtitle != null) ...[
          const Spacer(),
          Container(
            padding:
                const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: AppColors.store.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(999),
            ),
            child: Text(
              subtitle,
              style: const TextStyle(
                fontSize: 10.5,
                fontWeight: FontWeight.w800,
                color: AppColors.store,
              ),
            ),
          ),
        ],
      ],
    );
  }

  // ============================================================
  // Store Card
  // ============================================================
  Widget _storeCard(Map<String, dynamic> s, int? count) {
    final id = s['id'] ?? 0;
    final title = s['title']?.toString() ?? '';
    final icon = s['icon']?.toString() ?? '📦';
    final logoUrl = s['logo_url']?.toString();
    final keywords = _parseKeywords(s['keywords']?.toString());
    final backgrounds = _parseBackgrounds(s['background_url']?.toString());

    final description =
        (s['description']?.toString().trim().isNotEmpty ?? false)
            ? s['description'].toString()
            : AppStrings.auto('تصفّح منتجات هذا المتجر');

    return Material(
      color: Theme.of(context).colorScheme.surface,
      borderRadius: BorderRadius.circular(AppRadius.xl),
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(AppRadius.xl),
          boxShadow: AppShadows.soft,
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            GestureDetector(
              onTap: () => _openStoreDetails(s),
              child: StoreHeaderCard(
                title: title,
                icon: icon,
                logoUrl: logoUrl,
                backgrounds: backgrounds,
                subtitle: description,
                showCounter: false,
              ),
            ),

            if (keywords.isNotEmpty)
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 10, 12, 0),
                child: Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: keywords.map((k) {
                    return Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: AppColors.primary.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(
                          color: AppColors.primary.withValues(alpha: 0.2),
                        ),
                      ),
                      child: Text(
                        AppStrings.auto(k),
                        style: const TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w600,
                          color: AppColors.primary,
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ),

            Padding(
              padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
              child: Row(
                children: [
                  // ✅ حالة المتجر — بدون أرقام
                  _buildStatusBadge(count),

                  const Spacer(),

                  GestureDetector(
                    onTap: () => _openStore(id, title, icon),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 6),
                      decoration: BoxDecoration(
                        color: AppColors.store,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          LText(
                            'ادخل',
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w800,
                              color: Colors.white,
                            ),
                          ),
                          SizedBox(width: 3),
                          Icon(Icons.arrow_forward_rounded,
                              size: 12, color: Colors.white),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ============================================================
  // ✅ Badge الحالة — بدون أرقام
  // ============================================================
  Widget _buildStatusBadge(int? count) {
    // لا يزال يُحمَّل
    if (count == null) {
      return Container(
        padding:
            const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: AppColors.surfaceAlt,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: AppColors.border),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              width: 10,
              height: 10,
              child: CircularProgressIndicator(
                strokeWidth: 1.5,
                color: AppColors.textHint,
              ),
            ),
            const SizedBox(width: 6),
            Container(
              width: 50,
              height: 8,
              decoration: BoxDecoration(
                color: AppColors.border,
                borderRadius: BorderRadius.circular(4),
              ),
            ),
          ],
        ),
      );
    }

    // ✅ متوفر / قريباً
    final hasProducts = count > 0;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: hasProducts
            ? AppColors.success.withValues(alpha: 0.12)
            : AppColors.warning.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            hasProducts
                ? Icons.check_circle_rounded
                : Icons.access_time_rounded,
            size: 12,
            color: hasProducts ? AppColors.success : AppColors.warning,
          ),
          const SizedBox(width: 4),
          Flexible(child: Text(
            hasProducts ? AppStrings.available : AppStrings.soon, maxLines: 1, overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 10.5,
              fontWeight: FontWeight.w800,
              color: hasProducts ? AppColors.success : AppColors.warning,
            ),
          )),
        ],
      ),
    );
  }

  // ============================================================
  // Parsers
  // ============================================================
  List<String> _parseKeywords(String? raw) {
    if (raw == null || raw.trim().isEmpty) return const [];
    return raw
        .split(RegExp(r'[,|،]'))
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();
  }

  List<String> _parseBackgrounds(String? raw) {
    if (raw == null || raw.trim().isEmpty) return const [];
    return raw
        .split(RegExp(r'[,|]'))
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();
  }
}