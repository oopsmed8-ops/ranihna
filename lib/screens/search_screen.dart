import 'dart:async';
import 'package:flutter/material.dart';

import '../core/app_strings.dart';
import '../core/app_locale.dart';
import '../core/tracking_manager.dart';
import '../core/wishlist_notifier.dart';
import '../models/product_model.dart';
import '../services/search_history_service.dart';
import '../services/search_service.dart';
import '../services/store_service.dart';
import '../services/wishlist_service.dart';
import '../theme/app_colors.dart';
import '../theme/app_radius.dart';
import '../widgets/common/app_empty.dart';
import '../widgets/store/store_product_card.dart';
import '../widgets/search/search_filter_sheet.dart';
import 'cart_screen.dart';
import 'product_details_screen.dart';

import 'package:test_flutter/widgets/common/safe_row.dart';
class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key});

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final _searchCtrl = TextEditingController();
  final _focusNode = FocusNode();

  Timer? _debounce;
  static const Duration _debounceDuration = Duration(milliseconds: 500);

  List<ProductModel> _results = [];
  List<String> _history = [];
  List<String> _suggestions = [];

  SearchFilters _filters = const SearchFilters();

  bool _loading = false;
  bool _hasSearched = false;
  bool _isFocused = false;

  final Set<int> _addingIds = {};
  int _cartCount = 0;

  @override
  void initState() {
    super.initState();
    _loadHistory();
    _loadCartCount();

    _focusNode.addListener(_onFocusChanged);

    WishlistNotifier.instance.addListener(_onWishlistChanged);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _focusNode.requestFocus();
    });
    TrackingManager.trackScreen('SearchScreen');
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _focusNode.removeListener(_onFocusChanged);
    _searchCtrl.dispose();
    _focusNode.dispose();
    WishlistNotifier.instance.removeListener(_onWishlistChanged);
    super.dispose();
  }

  // ============================================================
  // Theme
  // ============================================================
  ColorScheme get _cs => Theme.of(context).colorScheme;
  bool get _isDark => Theme.of(context).brightness == Brightness.dark;
  Color get _textPrimary => _cs.onSurface;
  Color get _textSecondary => _cs.onSurfaceVariant;
  Color get _textHint => _cs.onSurfaceVariant.withValues(alpha: .55);
  Color get _border => _cs.outlineVariant.withValues(alpha: .5);

  void _onWishlistChanged() {
    if (mounted) setState(() {});
  }

  void _onFocusChanged() {
    if (mounted) {
      setState(() => _isFocused = _focusNode.hasFocus);
    }
  }

  // ============================================================
  // Load
  // ============================================================
  Future<void> _loadHistory() async {
    final h = await SearchHistoryService.getHistory();
    if (mounted) setState(() => _history = h);
  }

  Future<void> _loadCartCount() async {
    final count = await StoreService.fetchCartCount();
    if (mounted) setState(() => _cartCount = count);
  }

  // ============================================================
  // Search
  // ============================================================
  void _onChanged(String v) {
    _debounce?.cancel();

    if (v.trim().isEmpty) {
      setState(() {
        _results = [];
        _suggestions = [];
        _hasSearched = false;
      });
      return;
    }

    _debounce = Timer(_debounceDuration, () async {
      final q = v.trim();
      if (q.isEmpty) return;

      final sug = await SearchService.suggestions(q);
      if (mounted) setState(() => _suggestions = sug);
    });
  }

  Future<void> _performSearch(String query) async {
    final q = query.trim();
    if (q.isEmpty) return;

    _focusNode.unfocus();
    setState(() {
      _loading = true;
      _suggestions = [];
    });

    final results = await SearchService.search(q, filters: _filters);

    if (!mounted) return;
    setState(() {
      _results = results;
      _loading = false;
      _hasSearched = true;
    });

    await SearchHistoryService.add(q);
    _loadHistory();
  }

  Future<void> _pickSuggestion(String q) async {
    _searchCtrl.text = q;
    _searchCtrl.selection = TextSelection.fromPosition(
      TextPosition(offset: q.length),
    );
    await _performSearch(q);
  }

  Future<void> _removeHistory(String q) async {
    await SearchHistoryService.remove(q);
    _loadHistory();
  }

  Future<void> _clearHistory() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.xl),
        ),
        title: Text(
          AppStrings.t('مسح السجل', 'Clear history', 'Effacer l\'historique'),
          style: const TextStyle(fontWeight: FontWeight.w900),
        ),
        content: Text(
          AppStrings.t(
            'هل تريد مسح كل سجل البحث؟',
            'Clear all search history?',
            'Effacer tout l\'historique ?',
          ),
          style: const TextStyle(height: 1.5),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(AppStrings.t('إلغاء', 'Cancel', 'Annuler')),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: _cs.error),
            child: Text(
              AppStrings.t('مسح', 'Clear', 'Effacer'),
              style: const TextStyle(fontWeight: FontWeight.w800),
            ),
          ),
        ],
      ),
    );
    if (ok != true) return;

    await SearchHistoryService.clear();
    _loadHistory();
  }

  void _clearField() {
    _searchCtrl.clear();
    _onChanged('');
    _focusNode.requestFocus();
  }

  // ============================================================
  // Filters
  // ============================================================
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

  // ============================================================
  // Actions
  // ============================================================
  Future<void> _addToCart(ProductModel p) async {
    if (_addingIds.contains(p.id)) return;
    setState(() => _addingIds.add(p.id));

    final res = await StoreService.addToCart(productId: p.id);

    if (!mounted) return;
    setState(() => _addingIds.remove(p.id));

    final ok = res['success'] == true;
    if (ok) setState(() => _cartCount++);

    _snack(
      ok
          ? AppStrings.t(
              'تمت الإضافة للسلة',
              'Added to cart',
              'Ajouté au panier',
            )
          : (res['message']?.toString() ??
                AppStrings.t('فشل', 'Failed', 'Échec')),
      isError: !ok,
    );
  }

  /// ✅ يستخدم WishlistNotifier
  Future<void> _toggleFavorite(ProductModel p) async {
    final res = await WishlistNotifier.instance.toggle(p.id);

    if (!mounted) return;

    if (res['success'] != true) {
      _snack(
        res['message']?.toString() ?? AppStrings.t('فشل', 'Failed', 'Échec'),
        isError: true,
      );
    }
  }

  void _openDetails(ProductModel p) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => ProductDetailsScreen(product: p)),
    );
  }

  void _openCart() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const CartScreen()),
    ).then((_) => _loadCartCount());
  }

  void _snack(String msg, {bool isError = false}) {
    if (!mounted || msg.isEmpty) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        behavior: SnackBarBehavior.floating,
        backgroundColor: isError ? _cs.error : _cs.primary,
        duration: const Duration(seconds: 2),
      ),
    );
  }

  // ============================================================
  // Build
  // ============================================================
  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: AppLocaleController.instance.direction,
      child: Scaffold(
        backgroundColor: _cs.surface,
        appBar: AppBar(
          backgroundColor: _cs.surface,
          foregroundColor: _cs.onSurface,
          elevation: 0,
          surfaceTintColor: Colors.transparent,
          titleSpacing: 0,
          title: _buildSearchField(),
          actions: [_buildCartButton(), const SizedBox(width: 4)],
        ),
        body: SafeArea(
          child: Column(
            children: [
              if (_hasSearched && _filters.hasActiveFilters) _filtersBar(),
              Expanded(child: _body()),
            ],
          ),
        ),
      ),
    );
  }

  // ============================================================
  // Search Field
  // ============================================================
  Widget _buildSearchField() {
    final hasText = _searchCtrl.text.isNotEmpty;

    return Container(
      height: 44,
      margin: const EdgeInsets.symmetric(vertical: 8),
      decoration: BoxDecoration(
        color: _cs.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: _isFocused
              ? _cs.primary.withValues(alpha: .5)
              : _cs.outlineVariant,
        ),
      ),
      child: Row(
        children: [
          const SizedBox(width: 14),
          Icon(Icons.search_rounded, color: _textHint, size: 20),
          const SizedBox(width: 8),

          Expanded(
            child: TextField(
              controller: _searchCtrl,
              focusNode: _focusNode,
              onChanged: (v) {
                setState(() {});
                _onChanged(v);
              },
              textInputAction: TextInputAction.search,
              onSubmitted: (v) {
                if (v.trim().isNotEmpty) _performSearch(v.trim());
              },
              style: TextStyle(
                fontSize: 14,
                color: _textPrimary,
                fontWeight: FontWeight.w500,
              ),
              decoration: InputDecoration(
                hintText: AppStrings.t(
                  'ابحث عن منتج...',
                  'Search for a product...',
                  'Rechercher un produit...',
                ),
                hintStyle: TextStyle(color: _textHint, fontSize: 14),
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                contentPadding: const EdgeInsets.symmetric(vertical: 10),
                isDense: true,
              ),
            ),
          ),

          if (hasText)
            GestureDetector(
              onTap: _clearField,
              child: Container(
                padding: const EdgeInsets.all(4),
                margin: const EdgeInsets.only(left: 4),
                decoration: BoxDecoration(
                  color: _textHint.withValues(alpha: .15),
                  shape: BoxShape.circle,
                ),
                child: Icon(Icons.close_rounded, color: _textPrimary, size: 16),
              ),
            ),

          GestureDetector(
            onTap: _openFilters,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              margin: const EdgeInsets.only(left: 6, right: 6),
              decoration: BoxDecoration(
                color: _filters.hasActiveFilters
                    ? _cs.primary.withValues(alpha: .12)
                    : Colors.transparent,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  Icon(
                    Icons.tune_rounded,
                    size: 20,
                    color: _filters.hasActiveFilters ? _cs.primary : _textHint,
                  ),
                  if (_filters.hasActiveFilters)
                    Positioned(
                      top: -4,
                      right: -4,
                      child: Container(
                        width: 14,
                        height: 14,
                        decoration: BoxDecoration(
                          color: _cs.error,
                          shape: BoxShape.circle,
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          '${_filters.activeCount}',
                          style: TextStyle(
                            color: _cs.onError,
                            fontSize: 9,
                            fontWeight: FontWeight.w800,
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

  Widget _buildCartButton() {
    return Padding(
      padding: const EdgeInsets.only(right: 6),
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
                Icon(
                  Icons.shopping_cart_rounded,
                  color: _cs.onSurface,
                  size: 24,
                ),
                if (_cartCount > 0)
                  Positioned(
                    top: -6,
                    right: -8,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 5,
                        vertical: 1,
                      ),
                      constraints: const BoxConstraints(minWidth: 18),
                      decoration: BoxDecoration(
                        color: _cs.error,
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(color: _cs.surface, width: 1.5),
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        _cartCount > 99 ? '99+' : '$_cartCount',
                        style: TextStyle(
                          color: _cs.onError,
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

  // ============================================================
  // Filters Bar
  // ============================================================
  Widget _filtersBar() {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 12),
      color: _cs.surfaceContainerHighest,
      child: SafeRow(
        children: [
          Icon(Icons.filter_alt_rounded, size: 14, color: _cs.primary),
          const SizedBox(width: 6),
          Text(
            AppStrings.t(
              '${_filters.activeCount} فلتر مفعّل',
              '${_filters.activeCount} active filter(s)',
              '${_filters.activeCount} filtre(s) actif(s)',
            ),
            style: TextStyle(
              fontSize: 12,
              color: _textSecondary,
              fontWeight: FontWeight.w600,
            ),
          ),
          const Spacer(),
          TextButton(
            onPressed: () {
              setState(() => _filters = const SearchFilters());
              final q = _searchCtrl.text.trim();
              if (q.isNotEmpty) _performSearch(q);
            },
            style: TextButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              minimumSize: Size.zero,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            child: Text(
              AppStrings.t('مسح الفلاتر', 'Clear filters', 'Effacer'),
              style: const TextStyle(fontSize: 12),
            ),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // Body
  // ============================================================
  Widget _body() {
    if (!_hasSearched && _searchCtrl.text.isEmpty) {
      return _buildInitialView();
    }

    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_hasSearched) {
      if (_results.isEmpty) {
        return ListView(
          children: [
            const SizedBox(height: 100),
            AppEmpty(
              message: AppStrings.t(
                'لا توجد نتائج مطابقة\nجرّب كلمات أخرى',
                'No matching results\nTry different keywords',
                'Aucun résultat\nEssayez d\'autres mots',
              ),
              icon: Icons.search_off_rounded,
            ),
          ],
        );
      }
      return _buildResultsGrid();
    }

    return _buildSuggestionsView();
  }

  // ============================================================
  // Initial View
  // ============================================================
  Widget _buildInitialView() {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        if (_history.isNotEmpty) ...[
          SafeRow(
            children: [
              Container(
                width: 4,
                height: 18,
                decoration: BoxDecoration(
                  color: _cs.primary,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(width: 8),
              Icon(Icons.history_rounded, size: 16, color: _textSecondary),
              const SizedBox(width: 6),
              Text(
                AppStrings.t(
                  'آخر عمليات البحث',
                  'Recent searches',
                  'Recherches récentes',
                ),
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                  color: _textPrimary,
                ),
              ),
              const Spacer(),
              TextButton.icon(
                onPressed: _clearHistory,
                icon: const Icon(Icons.delete_sweep_rounded, size: 16),
                label: Text(
                  AppStrings.t('مسح الكل', 'Clear all', 'Tout effacer'),
                  style: const TextStyle(fontSize: 11),
                ),
                style: TextButton.styleFrom(
                  foregroundColor: _cs.error,
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: _history.map((h) => _buildHistoryChip(h)).toList(),
          ),

          const SizedBox(height: 24),
          _buildPopularSuggestions(),
        ] else ...[
          const SizedBox(height: 60),
          AppEmpty(
            message: AppStrings.t(
              'ابحث عن أي منتج\nستظهر النتائج فوراً',
              'Search for any product\nResults appear instantly',
              'Recherchez un produit\nRésultats instantanés',
            ),
            icon: Icons.search_rounded,
          ),
        ],
      ],
    );
  }

  Widget _buildHistoryChip(String text) {
    return Material(
      color: _cs.surfaceContainerHighest,
      borderRadius: BorderRadius.circular(999),
      child: InkWell(
        borderRadius: BorderRadius.circular(999),
        onTap: () => _pickSuggestion(text),
        child: Container(
          padding: const EdgeInsets.only(left: 14, right: 6, top: 8, bottom: 8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: _border),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.history_rounded, size: 14, color: _textHint),
              const SizedBox(width: 6),
              Flexible(child: Text(
                text, maxLines: 1, overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: _textPrimary,
                ),
              )),
              const SizedBox(width: 8),
              GestureDetector(
                onTap: () => _removeHistory(text),
                child: Container(
                  padding: const EdgeInsets.all(3),
                  decoration: BoxDecoration(
                    color: _textHint.withValues(alpha: .12),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.close_rounded,
                    size: 12,
                    color: _textSecondary,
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
  // Suggestions View
  // ============================================================
  Widget _buildSuggestionsView() {
    final q = _searchCtrl.text.trim();

    final filteredHistory = SearchHistoryService.filterHistory(_history, q);

    final hasAny = filteredHistory.isNotEmpty || _suggestions.isNotEmpty;

    if (!hasAny) {
      return ListView(
        children: [
          const SizedBox(height: 60),
          AppEmpty(
            message: AppStrings.t(
              'لا توجد اقتراحات',
              'No suggestions',
              'Aucune suggestion',
            ),
            icon: Icons.search_off_rounded,
          ),
        ],
      );
    }

    return ListView(
      padding: const EdgeInsets.symmetric(vertical: 8),
      children: [
        if (filteredHistory.isNotEmpty) ...[
          _suggestionSectionHeader(
            AppStrings.t(
              'من سجل بحثك',
              'From your history',
              'De votre historique',
            ),
            Icons.history_rounded,
          ),
          ...filteredHistory
              .take(5)
              .map((h) => _buildSuggestionTile(h, q, Icons.history_rounded)),
        ],
        if (_suggestions.isNotEmpty) ...[
          if (filteredHistory.isNotEmpty) const SizedBox(height: 8),
          _suggestionSectionHeader(
            AppStrings.t('اقتراحات', 'Suggestions', 'Suggestions'),
            Icons.lightbulb_outline_rounded,
          ),
          ..._suggestions
              .take(8)
              .map((s) => _buildSuggestionTile(s, q, Icons.search_rounded)),
        ],
      ],
    );
  }

  Widget _suggestionSectionHeader(String title, IconData icon) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 6),
      child: SafeRow(
        children: [
          Icon(icon, size: 14, color: _textSecondary),
          const SizedBox(width: 6),
          Text(
            title,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: _textSecondary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSuggestionTile(String text, String query, IconData icon) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () => _pickSuggestion(text),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Row(
            children: [
              Icon(icon, size: 18, color: _textHint),
              const SizedBox(width: 12),
              Expanded(child: _buildHighlightedText(text, query)),
              Icon(
                Icons.north_west_rounded,
                size: 14,
                color: _textHint.withValues(alpha: .5),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHighlightedText(String text, String query) {
    if (query.trim().isEmpty) {
      return Text(
        text,
        style: TextStyle(
          fontSize: 14,
          color: _textPrimary,
          fontWeight: FontWeight.w500,
        ),
      );
    }

    final q = query.trim();
    final textLower = text.toLowerCase();
    final qLower = q.toLowerCase();
    final index = textLower.indexOf(qLower);

    if (index == -1) {
      return Text(
        text,
        style: TextStyle(
          fontSize: 14,
          color: _textPrimary,
          fontWeight: FontWeight.w500,
        ),
      );
    }

    final before = text.substring(0, index);
    final match = text.substring(index, index + q.length);
    final after = text.substring(index + q.length);

    return RichText(
      text: TextSpan(
        style: TextStyle(
          fontSize: 14,
          color: _textPrimary,
          fontWeight: FontWeight.w500,
        ),
        children: [
          if (before.isNotEmpty) TextSpan(text: before),
          TextSpan(
            text: match,
            style: TextStyle(
              fontWeight: FontWeight.w800,
              color: _cs.primary,
              backgroundColor: _cs.primary.withValues(alpha: .12),
            ),
          ),
          if (after.isNotEmpty) TextSpan(text: after),
        ],
      ),
    );
  }

  // ============================================================
  // Popular
  // ============================================================
  Widget _buildPopularSuggestions() {
    final popular = <String>[
      AppStrings.t('شاحن', 'Charger', 'Chargeur'),
      AppStrings.t('سماعة', 'Headphones', 'Écouteurs'),
      AppStrings.t('باور بانك', 'Power bank', 'Batterie externe'),
      AppStrings.t('كابل', 'Cable', 'Câble'),
      AppStrings.t('عطر', 'Perfume', 'Parfum'),
      AppStrings.t('كريم', 'Cream', 'Crème'),
      AppStrings.t('دفتر', 'Notebook', 'Cahier'),
      AppStrings.t('حقيبة', 'Bag', 'Sac'),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SafeRow(
          children: [
            Container(
              width: 4,
              height: 18,
              decoration: BoxDecoration(
                color: _cs.primary,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(width: 8),
            Icon(Icons.trending_up_rounded, size: 16, color: _textSecondary),
            const SizedBox(width: 6),
            Text(
              AppStrings.t(
                'الأكثر بحثاً',
                'Most searched',
                'Les plus recherchés',
              ),
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w800,
                color: _textPrimary,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: popular.map((p) {
            return Material(
              color: _cs.primary.withValues(alpha: .08),
              borderRadius: BorderRadius.circular(999),
              child: InkWell(
                borderRadius: BorderRadius.circular(999),
                onTap: () => _pickSuggestion(p),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(
                      color: _cs.primary.withValues(alpha: .2),
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.search_rounded, size: 13, color: _cs.primary),
                      const SizedBox(width: 5),
                      Flexible(child: Text(
                        p, maxLines: 1, overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: _cs.primary,
                        ),
                      )),
                    ],
                  ),
                ),
              ),
            );
          }).toList(),
        ),
      ],
    );
  }

  // ============================================================
  // Results Grid
  // ============================================================
  Widget _buildResultsGrid() {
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
          isFavorite: WishlistNotifier.instance.isFavorite(p.id),
        );
      },
    );
  }
}
