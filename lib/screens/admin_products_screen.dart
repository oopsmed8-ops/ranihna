import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../models/category_model.dart';
import '../services/admin_service.dart';
import '../services/upload_service.dart';
import '../theme/app_colors.dart';
import '../theme/app_radius.dart';
import '../theme/app_text_styles.dart';
import '../widgets/admin/image_picker_field.dart';
import '../widgets/common/app_button.dart';
import '../widgets/common/app_empty.dart';
import '../widgets/common/app_error.dart';
import '../widgets/common/app_text_field.dart';
import '../widgets/common/shimmer_loader.dart';

class AdminProductsScreen extends StatefulWidget {
  const AdminProductsScreen({super.key});

  @override
  State<AdminProductsScreen> createState() => _AdminProductsScreenState();
}

class _AdminProductsScreenState extends State<AdminProductsScreen> {
  // ============================================================
  // Config
  // ============================================================
  static const int _pageSize = 20;
  static const double _loadMoreThreshold = 600;

  // ============================================================
  // State
  // ============================================================
  final _scrollCtrl = ScrollController();
  final _searchCtrl = TextEditingController();
  Timer? _searchDebounce;

  List<Map<String, dynamic>> _items = [];
  Map<String, int> _counts = {};

  String _filterCategory = 'all';
  String _searchQuery = '';

  bool _firstLoad = true;
  bool _loadingMore = false;
  bool _hasMore = true;
  int _offset = 0;
  String? _error;

  @override
  void initState() {
    super.initState();
    _scrollCtrl.addListener(_onScroll);
    _loadCounts();
    _loadFirst();
  }

  @override
  void dispose() {
    _searchDebounce?.cancel();
    _scrollCtrl.dispose();
    _searchCtrl.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (!_scrollCtrl.hasClients) return;
    final threshold =
        _scrollCtrl.position.maxScrollExtent - _loadMoreThreshold;
    if (_scrollCtrl.position.pixels >= threshold) {
      _loadMore();
    }
  }

  // ============================================================
  // Load
  // ============================================================
  Future<void> _loadCounts() async {
    final counts = await AdminService.fetchProductsCount();
    if (!mounted) return;
    setState(() => _counts = counts);
  }

  Future<void> _loadFirst() async {
    setState(() {
      _firstLoad = true;
      _error = null;
      _offset = 0;
      _hasMore = true;
      _items = [];
    });

    final result = await AdminService.fetchProductsPaged(
      category: _filterCategory == 'all' ? null : _filterCategory,
      search: _searchQuery.isEmpty ? null : _searchQuery,
      limit: _pageSize,
      offset: 0,
    );

    if (!mounted) return;

    setState(() {
      _items = result.items;
      _hasMore = result.hasMore;
      _offset = result.items.length;
      _firstLoad = false;
    });
  }

  Future<void> _loadMore() async {
    if (_loadingMore || !_hasMore || _firstLoad) return;

    setState(() => _loadingMore = true);

    final result = await AdminService.fetchProductsPaged(
      category: _filterCategory == 'all' ? null : _filterCategory,
      search: _searchQuery.isEmpty ? null : _searchQuery,
      limit: _pageSize,
      offset: _offset,
    );

    if (!mounted) return;

    setState(() {
      final existingIds = _items.map((p) => p['id']).toSet();
      final newItems = result.items
          .where((p) => !existingIds.contains(p['id']))
          .toList();

      _items = [..._items, ...newItems];
      _offset += result.items.length;
      _hasMore = result.hasMore;
      _loadingMore = false;
    });
  }

  Future<void> _refresh() async {
    await Future.wait([_loadCounts(), _loadFirst()]);
  }

  void _onSearchChanged(String q) {
    _searchDebounce?.cancel();
    _searchDebounce = Timer(const Duration(milliseconds: 400), () {
      if (!mounted) return;
      setState(() => _searchQuery = q.trim());
      _loadFirst();
    });
  }

  void _onCategoryChanged(String key) {
    if (_filterCategory == key) return;
    setState(() => _filterCategory = key);
    _loadFirst();
  }

  // ============================================================
  // Actions
  // ============================================================
  Future<void> _delete(Map<String, dynamic> p) async {
    final ok = await _confirm('حذف المنتج', 'حذف "${p['name']}"؟');
    if (!ok) return;

    setState(() => _items.removeWhere((x) => x['id'] == p['id']));

    final res = await AdminService.deleteProduct(p['id']);
    if (!mounted) return;

    _snack(res['message']?.toString() ?? 'تم');
    if (res['success'] != true) {
      await _refresh();
    } else {
      await _loadCounts();
    }
  }

  Future<void> _toggleFeatured(Map<String, dynamic> p) async {
    final res = await AdminService.toggleProductFeatured(p['id']);
    if (!mounted) return;
    _snack(res['message']?.toString() ?? 'تم');

    final newStatus = res['is_featured'] == 1;
    setState(() {
      final idx = _items.indexWhere((x) => x['id'] == p['id']);
      if (idx != -1) {
        _items[idx]['is_featured'] = newStatus ? 1 : 0;
      }
    });
  }

  Future<bool> _confirm(String title, String msg) async {
    return (await showDialog<bool>(
          context: context,
          builder: (_) => AlertDialog(
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppRadius.xl)),
            title: Text(title),
            content: Text(msg),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('إلغاء'),
              ),
              TextButton(
                onPressed: () => Navigator.pop(context, true),
                style: TextButton.styleFrom(foregroundColor: AppColors.error),
                child: const Text('تأكيد'),
              ),
            ],
          ),
        )) ??
        false;
  }

  void _snack(String msg) {
    if (msg.isEmpty || !mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(msg),
      behavior: SnackBarBehavior.floating,
    ));
  }

  void _openEditor([Map<String, dynamic>? product]) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _ProductEditor(product: product, onSaved: _refresh),
    );
  }

  // ============================================================
  // Build
  // ============================================================
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: AppBar(
        title: const Text('📦 إدارة المنتجات'),
        backgroundColor: AppColors.store,
        foregroundColor: Colors.white,
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openEditor(),
        backgroundColor: AppColors.store,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add),
        label: const Text('منتج جديد'),
      ),
      body: SafeArea(
        child: Column(
          children: [
            _buildSearchBar(),
            _buildFilterBar(),
            Expanded(child: _buildBody()),
          ],
        ),
      ),
    );
  }

  // ============================================================
  // Search Bar
  // ============================================================
  Widget _buildSearchBar() {
    return Container(
      color: AppColors.surface,
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 6),
      child: TextField(
        controller: _searchCtrl,
        onChanged: _onSearchChanged,
        decoration: InputDecoration(
          hintText: 'ابحث في المنتجات...',
          prefixIcon:
              const Icon(Icons.search_rounded, color: AppColors.store),
          suffixIcon: _searchCtrl.text.isNotEmpty
              ? IconButton(
                  icon: const Icon(Icons.close_rounded),
                  onPressed: () {
                    _searchCtrl.clear();
                    _onSearchChanged('');
                  },
                )
              : null,
          filled: true,
          fillColor: AppColors.surfaceAlt,
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(AppRadius.md),
            borderSide: BorderSide.none,
          ),
        ),
      ),
    );
  }

  // ============================================================
  // Filter Bar (Chips)
  // ============================================================
  Widget _buildFilterBar() {
    return Container(
      color: AppColors.surface,
      padding: const EdgeInsets.fromLTRB(12, 4, 12, 10),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: [
            _chip(
              key: 'all',
              label: '📦 الكل',
              count: _counts['all'] ?? 0,
            ),
            ...kStoreCategories.map(
              (c) => _chip(
                key: c.key,
                label: '${c.icon} ${c.label}',
                count: _counts[c.key] ?? 0,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _chip({
    required String key,
    required String label,
    required int count,
  }) {
    final selected = _filterCategory == key;
    return Padding(
      padding: const EdgeInsets.only(left: 6),
      child: FilterChip(
        selected: selected,
        label: Text('$label ($count)'),
        onSelected: (_) => _onCategoryChanged(key),
        selectedColor: AppColors.store.withValues(alpha: 0.2),
        checkmarkColor: AppColors.store,
        labelStyle: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w700,
          color: selected ? AppColors.store : AppColors.textPrimary,
        ),
      ),
    );
  }

  // ============================================================
  // Body
  // ============================================================
  Widget _buildBody() {
    if (_firstLoad) return _buildSkeleton();

    if (_error != null) {
      return ListView(children: [
        const SizedBox(height: 80),
        AppError(message: _error!, onRetry: _loadFirst),
      ]);
    }

    return RefreshIndicator(
      color: AppColors.store,
      onRefresh: _refresh,
      child: _items.isEmpty ? _buildEmpty() : _buildGrid(),
    );
  }

  Widget _buildSkeleton() {
    return ShimmerLoader(
      child: GridView.builder(
        padding: const EdgeInsets.all(12),
        physics: const NeverScrollableScrollPhysics(),
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          crossAxisSpacing: 12,
          mainAxisSpacing: 12,
          mainAxisExtent: 260,
        ),
        itemCount: 6,
        itemBuilder: (_, __) => Container(
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(AppRadius.lg),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const ClipRRect(
                borderRadius: BorderRadius.vertical(
                  top: Radius.circular(AppRadius.lg),
                ),
                child: AspectRatio(
                  aspectRatio: 1.1,
                  child: ColoredBox(color: Color(0xFFE9EEF5)),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: const [
                    ShimmerBox(width: 120, height: 12, radius: 4),
                    SizedBox(height: 6),
                    ShimmerBox(width: 80, height: 12, radius: 4),
                    SizedBox(height: 10),
                    ShimmerBox(width: 60, height: 16, radius: 4),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildEmpty() {
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      children: [
        const SizedBox(height: 100),
        AppEmpty(
          message: _searchQuery.isNotEmpty
              ? '🔍 لا توجد نتائج'
              : _filterCategory == 'all'
                  ? 'لا توجد منتجات'
                  : 'لا توجد منتجات في هذا المتجر',
          icon: Icons.inventory_2_outlined,
        ),
      ],
    );
  }

  Widget _buildGrid() {
    return GridView.builder(
      controller: _scrollCtrl,
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(12),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: 12,
        mainAxisSpacing: 12,
        mainAxisExtent: 260,
      ),
      itemCount: _items.length + (_hasMore ? 1 : 0),
      itemBuilder: (_, i) {
        if (i >= _items.length) return _buildLoaderTile();
        return _productCard(_items[i]);
      },
    );
  }

  Widget _buildLoaderTile() {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.lg),
      ),
      alignment: Alignment.center,
      child: _loadingMore
          ? const SizedBox(
              width: 28,
              height: 28,
              child: CircularProgressIndicator(strokeWidth: 2.5),
            )
          : Text('↓ اسحب للمزيد', style: AppTextStyles.caption),
    );
  }

  // ============================================================
  // Product Card
  // ============================================================
  Widget _productCard(Map<String, dynamic> p) {
    final name = p['name']?.toString() ?? '';
    final imageUrl = p['image_url']?.toString() ?? '';
    final price = p['price'] is num ? (p['price'] as num).toDouble() : 0.0;
    final stock = p['stock'] is int ? p['stock'] as int : 0;
    final isFeatured = p['is_featured'] == 1 || p['is_featured'] == true;
    final category = p['category']?.toString() ?? '';

    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Stack(
            children: [
              ClipRRect(
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(AppRadius.lg),
                ),
                child: AspectRatio(
                  aspectRatio: 1.1,
                  child: imageUrl.isEmpty
                      ? Container(
                          color: AppColors.surfaceAlt,
                          child: const Icon(
                            Icons.image_outlined,
                            size: 40,
                            color: AppColors.textHint,
                          ),
                        )
                      : CachedNetworkImage(
                          imageUrl: imageUrl,
                          fit: BoxFit.cover,
                          placeholder: (_, __) => Container(
                            color: AppColors.surfaceAlt,
                            alignment: Alignment.center,
                            child: const SizedBox(
                              width: 22,
                              height: 22,
                              child:
                                  CircularProgressIndicator(strokeWidth: 2),
                            ),
                          ),
                          errorWidget: (_, __, ___) => Container(
                            color: AppColors.surfaceAlt,
                            child: const Icon(
                              Icons.image_not_supported,
                              color: AppColors.textHint,
                            ),
                          ),
                        ),
                ),
              ),
              if (isFeatured)
                Positioned(
                  top: 6,
                  right: 6,
                  child: Container(
                    padding: const EdgeInsets.all(5),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          Colors.amber.shade400,
                          Colors.orange.shade600,
                        ],
                      ),
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: Colors.amber.withValues(alpha: 0.5),
                          blurRadius: 6,
                        ),
                      ],
                    ),
                    child: const Icon(Icons.star_rounded,
                        color: Colors.white, size: 14),
                  ),
                ),
              if (category.isNotEmpty)
                Positioned(
                  top: 6,
                  left: 6,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.6),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      categoryIcon(category),
                      style: const TextStyle(fontSize: 12),
                    ),
                  ),
                ),
              if (stock <= 0)
                Positioned(
                  bottom: 6,
                  left: 6,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(
                      color: AppColors.error,
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: const Text(
                      'نفذ',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 9,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ),
            ],
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(10, 8, 10, 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(
                    height: 32,
                    child: Text(
                      name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                        height: 1.3,
                      ),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          '${price.toStringAsFixed(0)} DA',
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w800,
                            color: AppColors.success,
                          ),
                        ),
                      ),
                      Text(
                        '📦 $stock',
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                  const Spacer(),
                  Row(
                    children: [
                      Expanded(
                        child: _actionBtn(
                          icon: Icons.edit_rounded,
                          color: AppColors.info,
                          onTap: () => _openEditor(p),
                        ),
                      ),
                      const SizedBox(width: 4),
                      Expanded(
                        child: _actionBtn(
                          icon: isFeatured
                              ? Icons.star_rounded
                              : Icons.star_outline_rounded,
                          color: Colors.amber.shade700,
                          onTap: () => _toggleFeatured(p),
                        ),
                      ),
                      const SizedBox(width: 4),
                      Expanded(
                        child: _actionBtn(
                          icon: Icons.delete_outline_rounded,
                          color: AppColors.error,
                          onTap: () => _delete(p),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _actionBtn({
    required IconData icon,
    required Color color,
    required VoidCallback onTap,
  }) {
    return Material(
      color: color.withValues(alpha: 0.1),
      borderRadius: BorderRadius.circular(8),
      child: InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Icon(icon, color: color, size: 18),
        ),
      ),
    );
  }
}

// ============================================================
// Product Editor
// ============================================================
class _ProductEditor extends StatefulWidget {
  final Map<String, dynamic>? product;
  final VoidCallback onSaved;

  const _ProductEditor({this.product, required this.onSaved});

  @override
  State<_ProductEditor> createState() => _ProductEditorState();
}

class _ProductEditorState extends State<_ProductEditor> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _desc = TextEditingController();
  final _price = TextEditingController();
  final _stock = TextEditingController();

  File? _pickedFile;
  String? _existingImageUrl;
  String _category = 'electronics';
  bool _featured = false;
  bool _saving = false;

  bool get _isEdit => widget.product != null;

  @override
  void initState() {
    super.initState();
    if (_isEdit) {
      final p = widget.product!;
      _name.text = p['name']?.toString() ?? '';
      _desc.text = p['description']?.toString() ?? '';
      _price.text = p['price']?.toString() ?? '';
      _stock.text = p['stock']?.toString() ?? '';
      _existingImageUrl = p['image_url']?.toString();
      _featured = p['is_featured'] == true || p['is_featured'] == 1;

      final cat = p['category']?.toString() ?? '';
      if (cat.isNotEmpty && kStoreCategories.any((c) => c.key == cat)) {
        _category = cat;
      }
    }
  }

  @override
  void dispose() {
    _name.dispose();
    _desc.dispose();
    _price.dispose();
    _stock.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);

    String? imageUrl = _existingImageUrl;
    if (_pickedFile != null) {
      final uploaded = await UploadService.uploadImage(
        file: _pickedFile!,
        type: 'product',
      );
      if (uploaded == null) {
        if (!mounted) return;
        setState(() => _saving = false);
        _snack('❌ فشل رفع الصورة');
        return;
      }
      imageUrl = uploaded;
    }

    final price = double.tryParse(_price.text.trim()) ?? 0;
    final stock = int.tryParse(_stock.text.trim()) ?? 0;

    final res = _isEdit
        ? await AdminService.updateProduct(
            id: widget.product!['id'],
            name: _name.text.trim(),
            description: _desc.text.trim(),
            price: price,
            stock: stock,
            imageUrl: imageUrl,
            isFeatured: _featured,
            category: _category,
          )
        : await AdminService.addProduct(
            name: _name.text.trim(),
            description: _desc.text.trim(),
            price: price,
            stock: stock,
            imageUrl: imageUrl,
            isFeatured: _featured,
            category: _category,
          );

    if (!mounted) return;
    setState(() => _saving = false);

    if (res['success'] == true) {
      Navigator.pop(context);
      widget.onSaved();
      _snack(res['message']?.toString() ?? 'تم');
    } else {
      _snack(res['message']?.toString() ?? 'فشل');
    }
  }

  void _snack(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.only(
        left: 20,
        right: 20,
        top: 16,
        bottom: MediaQuery.of(context).viewInsets.bottom + 20,
      ),
      decoration: const BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 44,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.border,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text(_isEdit ? '✏️ تعديل منتج' : '➕ منتج جديد',
                  style: AppTextStyles.h3, textAlign: TextAlign.center),
              const SizedBox(height: 20),
              ImagePickerField(
                initialUrl: _existingImageUrl,
                onPicked: (file) => _pickedFile = file,
              ),
              const SizedBox(height: 16),
              AppTextField(
                controller: _name,
                label: 'اسم المنتج',
                icon: Icons.label_outline,
                validator: (v) =>
                    (v == null || v.trim().isEmpty) ? 'مطلوب' : null,
              ),
              const SizedBox(height: 12),
              AppTextField(
                controller: _desc,
                label: 'الوصف',
                icon: Icons.description_outlined,
                maxLines: 2,
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: AppTextField(
                      controller: _price,
                      label: 'السعر (DA)',
                      icon: Icons.attach_money_rounded,
                      keyboardType: TextInputType.number,
                      validator: (v) =>
                          double.tryParse(v ?? '') == null ? 'رقم' : null,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: AppTextField(
                      controller: _stock,
                      label: 'المخزون',
                      icon: Icons.inventory_2_outlined,
                      keyboardType: TextInputType.number,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              const Text('🏪 المتجر', style: AppTextStyles.title),
              const SizedBox(height: 8),
              _buildCategoryDropdown(),
              const SizedBox(height: 12),
              SwitchListTile(
                value: _featured,
                onChanged: (v) => setState(() => _featured = v),
                contentPadding: EdgeInsets.zero,
                activeColor: Colors.amber,
                title: const Row(
                  children: [
                    Icon(Icons.star_rounded, color: Colors.amber),
                    SizedBox(width: 8),
                    Text('منتج مميز ⭐'),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              AppButton(
                label: _isEdit ? 'تحديث' : 'إضافة',
                icon: _isEdit ? Icons.save_rounded : Icons.add_rounded,
                color: AppColors.store,
                loading: _saving,
                onPressed: _save,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCategoryDropdown() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      decoration: BoxDecoration(
        color: AppColors.surfaceAlt,
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: AppColors.border),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: _category,
          isExpanded: true,
          icon: const Icon(Icons.arrow_drop_down),
          items: kStoreCategories.map((c) {
            return DropdownMenuItem<String>(
              value: c.key,
              child: Row(
                children: [
                  Text(c.icon, style: const TextStyle(fontSize: 20)),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(c.label,
                            style: AppTextStyles.title
                                .copyWith(fontSize: 14)),
                        Text(c.description,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTextStyles.caption
                                .copyWith(fontSize: 10)),
                      ],
                    ),
                  ),
                ],
              ),
            );
          }).toList(),
          onChanged: (v) {
            if (v != null) setState(() => _category = v);
          },
        ),
      ),
    );
  }
}