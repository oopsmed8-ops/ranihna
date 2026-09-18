import 'dart:async';
import 'package:flutter/material.dart';
import '../core/tracking_manager.dart';
import '../models/product_model.dart';
import '../services/search_history_service.dart';
import '../services/search_service.dart';
import '../services/store_service.dart';
import '../services/wishlist_service.dart';
import '../theme/app_colors.dart';
import '../theme/app_radius.dart';
import '../theme/app_text_styles.dart';
import '../widgets/common/app_empty.dart';
import '../widgets/store/store_product_card.dart';
import '../widgets/search/search_filter_sheet.dart';
import 'cart_screen.dart';
import 'product_details_screen.dart';

class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key});

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final _searchCtrl = TextEditingController();
  final _focusNode = FocusNode();

  Timer? _debounce;

  List<ProductModel> _results = [];
  List<String> _history = [];
  List<String> _suggestions = [];

  SearchFilters _filters = const SearchFilters();

  bool _loading = false;
  bool _hasSearched = false;

  final Set<int> _addingIds = {};
  final Set<int> _favoriteIds = {};
  int _cartCount = 0;

  @override
  void initState() {
    super.initState();
    _loadHistory();
    _loadFavoriteIds();
    _loadCartCount();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _focusNode.requestFocus();
    });
    TrackingManager.trackScreen('SearchScreen');
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchCtrl.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  Future<void> _loadHistory() async {
    final h = await SearchHistoryService.getHistory();
    if (mounted) setState(() => _history = h);
  }

  Future<void> _loadFavoriteIds() async {
    final ids = await WishlistService.fetchWishlistIds();
    if (mounted) {
      setState(() {
        _favoriteIds
          ..clear()
          ..addAll(ids);
      });
    }
  }

  Future<void> _loadCartCount() async {
    final count = await StoreService.fetchCartCount();
    if (mounted) setState(() => _cartCount = count);
  }

  void _onChanged(String v) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 300), () async {
      final q = v.trim();

      if (q.isEmpty) {
        setState(() {
          _results = [];
          _suggestions = [];
          _hasSearched = false;
        });
        return;
      }

      final sug = await SearchService.suggestions(q);
      if (mounted) setState(() => _suggestions = sug);

      await _performSearch(q);
    });
  }

  Future<void> _performSearch(String query) async {
    setState(() => _loading = true);

    final results = await SearchService.search(query, filters: _filters);

    if (!mounted) return;
    setState(() {
      _results = results;
      _loading = false;
      _hasSearched = true;
    });

    if (query.isNotEmpty) {
      await SearchHistoryService.add(query);
      _loadHistory();
    }
  }

  Future<void> _pickHistory(String q) async {
    _searchCtrl.text = q;
    _searchCtrl.selection = TextSelection.fromPosition(
      TextPosition(offset: q.length),
    );
    await _performSearch(q);
  }

  Future<void> _clearHistory() async {
    await SearchHistoryService.clear();
    _loadHistory();
  }

  Future<void> _openFilters() async {
    final result = await showModalBottomSheet<SearchFilters>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => SearchFilterSheet(initial: _filters),
    );

    if (result != null) {
      setState(() => _filters = result);
      final q = _searchCtrl.text.trim();
      if (q.isNotEmpty) await _performSearch(q);
    }
  }

  Future<void> _addToCart(ProductModel p) async {
    if (_addingIds.contains(p.id)) return;
    setState(() => _addingIds.add(p.id));

    final res = await StoreService.addToCart(productId: p.id);

    if (!mounted) return;
    setState(() => _addingIds.remove(p.id));

    final ok = res['success'] == true;
    if (ok) setState(() => _cartCount++);

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(ok ? '✅ تمت الإضافة للسلة' : '❌ ${res['message'] ?? 'فشل'}'),
        duration: const Duration(seconds: 2),
        behavior: SnackBarBehavior.floating,
        backgroundColor: ok ? AppColors.success : AppColors.error,
      ),
    );
  }

  Future<void> _toggleFavorite(ProductModel p) async {
    final isFav = _favoriteIds.contains(p.id);
    setState(() {
      if (isFav) {
        _favoriteIds.remove(p.id);
      } else {
        _favoriteIds.add(p.id);
      }
    });

    final res = isFav
        ? await WishlistService.remove(p.id)
        : await WishlistService.add(p.id);

    if (!mounted) return;

    if (res['success'] != true) {
      setState(() {
        if (isFav) {
          _favoriteIds.add(p.id);
        } else {
          _favoriteIds.remove(p.id);
        }
      });
    }
  }

  void _openDetails(ProductModel p) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => ProductDetailsScreen(product: p)),
    ).then((_) => _loadFavoriteIds());
  }

  void _openCart() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const CartScreen()),
    ).then((_) => _loadCartCount());
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: AppBar(
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        title: const Text('🔍 البحث'),
        actions: [
          IconButton(
            icon: Stack(
              children: [
                const Icon(Icons.shopping_cart_rounded),
                if (_cartCount > 0)
                  Positioned(
                    top: -4,
                    right: -6,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 5, vertical: 1),
                      decoration: BoxDecoration(
                        color: AppColors.error,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        '$_cartCount',
                        style: const TextStyle(
                            fontSize: 9,
                            color: Colors.white,
                            fontWeight: FontWeight.bold),
                      ),
                    ),
                  ),
              ],
            ),
            onPressed: _openCart,
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            // ==== Search Bar ====
            _searchBar(),

            // ==== Filters Bar ====
            if (_hasSearched) _filtersBar(),

            // ==== Body ====
            Expanded(child: _body()),
          ],
        ),
      ),
    );
  }

  Widget _searchBar() {
    return Container(
      color: AppColors.primary,
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      child: Row(
        children: [
          Expanded(
            child: Container(
              height: 48,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(AppRadius.md),
              ),
              child: TextField(
                controller: _searchCtrl,
                focusNode: _focusNode,
                onChanged: _onChanged,
                textInputAction: TextInputAction.search,
                onSubmitted: (v) {
                  if (v.trim().isNotEmpty) _performSearch(v.trim());
                },
                decoration: InputDecoration(
                  hintText: 'ابحث عن منتج...',
                  prefixIcon: const Icon(Icons.search_rounded),
                  suffixIcon: _searchCtrl.text.isNotEmpty
                      ? IconButton(
                          icon: const Icon(Icons.close_rounded),
                          onPressed: () {
                            _searchCtrl.clear();
                            _onChanged('');
                          },
                        )
                      : null,
                  border: InputBorder.none,
                  enabledBorder: InputBorder.none,
                  focusedBorder: InputBorder.none,
                  contentPadding: const EdgeInsets.symmetric(vertical: 14),
                ),
              ),
            ),
          ),
          const SizedBox(width: 10),
          Material(
            color: Colors.white.withValues(alpha: 0.2),
            borderRadius: BorderRadius.circular(AppRadius.md),
            child: InkWell(
              borderRadius: BorderRadius.circular(AppRadius.md),
              onTap: _openFilters,
              child: Stack(
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    alignment: Alignment.center,
                    child: const Icon(Icons.tune_rounded, color: Colors.white),
                  ),
                  if (_filters.hasActiveFilters)
                    Positioned(
                      top: 8,
                      right: 8,
                      child: Container(
                        width: 18,
                        height: 18,
                        decoration: const BoxDecoration(
                          color: AppColors.error,
                          shape: BoxShape.circle,
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          '${_filters.activeCount}',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _filtersBar() {
    if (!_filters.hasActiveFilters) return const SizedBox.shrink();
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 8),
      color: AppColors.surface,
      child: Row(
        children: [
          const SizedBox(width: 16),
          Icon(Icons.filter_alt_rounded,
              size: 16, color: AppColors.primary),
          const SizedBox(width: 6),
          Text('${_filters.activeCount} فلتر مفعل',
              style: AppTextStyles.caption.copyWith(fontSize: 12)),
          const Spacer(),
          TextButton(
            onPressed: () {
              setState(() => _filters = const SearchFilters());
              final q = _searchCtrl.text.trim();
              if (q.isNotEmpty) _performSearch(q);
            },
            child: const Text('مسح', style: TextStyle(fontSize: 12)),
          ),
        ],
      ),
    );
  }

  Widget _body() {
    // Empty state
    if (!_hasSearched && _searchCtrl.text.isEmpty) {
      return _buildInitial();
    }

    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_results.isEmpty) {
      return ListView(
        children: const [
          SizedBox(height: 100),
          AppEmpty(
            message: '🔍 لا توجد نتائج مطابقة\nجرّب كلمات أخرى',
            icon: Icons.search_off_rounded,
          ),
        ],
      );
    }

    return GridView.builder(
      padding: const EdgeInsets.all(12),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: 12,
        mainAxisSpacing: 12,
        mainAxisExtent: 300,
      ),
      itemCount: _results.length,
      itemBuilder: (_, i) {
        final p = _results[i];
        return StoreProductCard(
          product: p,
          onTap: () => _openDetails(p),
          onAddToCart: () => _addToCart(p),
          onToggleFavorite: () => _toggleFavorite(p),
          adding: _addingIds.contains(p.id),
          isFavorite: _favoriteIds.contains(p.id),
        );
      },
    );
  }

  Widget _buildInitial() {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // History
        if (_history.isNotEmpty) ...[
          Row(
            children: [
              const Icon(Icons.history_rounded, size: 18),
              const SizedBox(width: 8),
              Text('آخر عمليات البحث', style: AppTextStyles.title),
              const Spacer(),
              TextButton(
                onPressed: _clearHistory,
                child: const Text('مسح', style: TextStyle(fontSize: 12)),
              ),
            ],
          ),
          const SizedBox(height: 8),
          ..._history.map((h) => ListTile(
                leading: const Icon(Icons.search_rounded,
                    color: AppColors.textSecondary, size: 20),
                title: Text(h, style: AppTextStyles.body),
                trailing: IconButton(
                  icon: const Icon(Icons.close_rounded, size: 18),
                  onPressed: () async {
                    await SearchHistoryService.remove(h);
                    _loadHistory();
                  },
                ),
                onTap: () => _pickHistory(h),
              )),
        ],

        if (_history.isEmpty) ...[
          const SizedBox(height: 60),
          const AppEmpty(
            message: '🔍 ابحث عن أي منتج\nستظهر النتائج فوراً',
            icon: Icons.search_rounded,
          ),
        ],
      ],
    );
  }
}