import 'package:flutter/material.dart';
import '../core/app_strings.dart';
import '../core/app_locale.dart';
import '../models/product_filter_model.dart';
import '../services/product_filter_service.dart';
import '../theme/app_colors.dart';
import '../theme/app_radius.dart';
import '../widgets/common/app_button.dart';
import '../widgets/common/app_empty.dart';
import '../widgets/common/app_loader.dart';
import '../widgets/common/app_text_field.dart';

import 'package:test_flutter/widgets/common/safe_row.dart';
class AdminProductFiltersScreen extends StatefulWidget {
  const AdminProductFiltersScreen({super.key});

  @override
  State<AdminProductFiltersScreen> createState() =>
      _AdminProductFiltersScreenState();
}

class _AdminProductFiltersScreenState extends State<AdminProductFiltersScreen> {
  List<ProductFilterModel> _filters = [];
  bool _loading = true;

  // ============================================================
  ColorScheme get _cs => Theme.of(context).colorScheme;
  bool get _isDark => Theme.of(context).brightness == Brightness.dark;

  // ============================================================
  @override
  void initState() {
    super.initState();
    _load();
  }

  // ============================================================
  Future<void> _load() async {
    setState(() => _loading = true);
    final list = await ProductFilterService.fetchAll();
    if (!mounted) return;
    setState(() {
      _filters = list;
      _loading = false;
    });
  }

  // ============================================================
  Future<void> _toggle(ProductFilterModel f) async {
    final res = await ProductFilterService.toggle(f.id);
    if (!mounted) return;
    _snack(res['message']?.toString() ?? '');
    if (res['success'] == true) await _load();
  }

  Future<void> _delete(ProductFilterModel f) async {
    if (f.key == 'all') {
      _snack(
        AppStrings.t(
          'لا يمكن حذف فئة "الكل"',
          'Cannot delete the "All" filter',
          'Impossible de supprimer le filtre "Tous"',
        ),
      );
      return;
    }

    final ok = await _confirm(
      AppStrings.t('حذف الفئة', 'Delete filter', 'Supprimer le filtre'),
      AppStrings.t(
        'حذف "${f.label}"؟',
        'Delete "${f.label}"?',
        'Supprimer "${f.label}" ?',
      ),
      confirmText: AppStrings.t('حذف', 'Delete', 'Supprimer'),
      confirmColor: _cs.error,
    );
    if (!ok) return;

    final res = await ProductFilterService.delete(f.id);
    if (!mounted) return;
    _snack(res['message']?.toString() ?? '');
    if (res['success'] == true) await _load();
  }

  // ============================================================
  void _openEditor([ProductFilterModel? f]) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _FilterEditor(filter: f, onSaved: _load),
    );
  }

  // ============================================================
  Future<void> _onReorder(int oldIndex, int newIndex) async {
    if (newIndex > oldIndex) newIndex -= 1;

    setState(() {
      final item = _filters.removeAt(oldIndex);
      _filters.insert(newIndex, item);
    });

    final ids = _filters.map((f) => f.id).toList();
    final res = await ProductFilterService.reorder(ids);

    if (!mounted) return;
    if (res['success'] == true) {
      _snack(AppStrings.t('تم حفظ الترتيب', 'Order saved', 'Ordre enregistré'));
    } else {
      _snack(
        AppStrings.t(
          'فشل حفظ الترتيب',
          'Failed to save order',
          'Échec de l\'enregistrement',
        ),
      );
      await _load();
    }
  }

  // ============================================================
  Future<bool> _confirm(
    String title,
    String message, {
    String confirmText = '',
    Color confirmColor = AppColors.primary,
  }) async {
    final res = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.xl),
        ),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.w900)),
        content: Text(message, style: const TextStyle(height: 1.5)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(AppStrings.t('تراجع', 'Cancel', 'Annuler')),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: confirmColor),
            child: Text(
              confirmText.isEmpty
                  ? AppStrings.t('تأكيد', 'Confirm', 'Confirmer')
                  : confirmText,
              style: const TextStyle(fontWeight: FontWeight.w800),
            ),
          ),
        ],
      ),
    );
    return res ?? false;
  }

  void _snack(String msg) {
    if (!mounted || msg.isEmpty) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg), behavior: SnackBarBehavior.floating),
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
          leading: const BackButton(),
          title: Text(
            AppStrings.t(
              'فئات المنتجات',
              'Product filters',
              'Filtres produits',
            ),
          ),
          backgroundColor: _cs.surface,
          foregroundColor: _cs.onSurface,
          surfaceTintColor: Colors.transparent,
          elevation: 0,
          iconTheme: IconThemeData(color: _cs.onSurface),
          bottom: PreferredSize(
            preferredSize: const Size.fromHeight(1),
            child: Container(
              height: 1,
              color: _cs.outlineVariant.withValues(alpha: .4),
            ),
          ),
          actions: [
            IconButton(
              tooltip: AppStrings.t('تحديث', 'Refresh', 'Actualiser'),
              onPressed: _load,
              icon: const Icon(Icons.refresh_rounded),
            ),
          ],
        ),
        body: SafeArea(
          child: Stack(
            children: [
              _buildBody(),
              if (!_loading)
                Positioned(
                  bottom: 20,
                  right: 20,
                  child: FloatingActionButton.extended(
                    onPressed: () => _openEditor(),
                    backgroundColor: _cs.primary,
                    foregroundColor: _cs.onPrimary,
                    icon: const Icon(Icons.add_rounded),
                    label: Text(
                      AppStrings.t('فئة جديدة', 'New filter', 'Nouveau filtre'),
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
  Widget _buildBody() {
    if (_loading) return const AppLoader();

    if (_filters.isEmpty) {
      return RefreshIndicator(
        color: _cs.primary,
        onRefresh: _load,
        child: ListView(
          children: [
            const SizedBox(height: 100),
            AppEmpty(
              message: AppStrings.t(
                'لا توجد فئات\nأضف فئات لترتيب منتجاتك',
                'No filters\nAdd filters to sort your products',
                'Aucun filtre\nAjoutez des filtres pour trier vos produits',
              ),
              icon: Icons.tune_rounded,
            ),
          ],
        ),
      );
    }

    return Column(
      children: [
        _buildHint(),
        Expanded(child: _buildList()),
      ],
    );
  }

  // ============================================================
  // Hint Banner
  // ============================================================
  Widget _buildHint() {
    return Container(
      margin: const EdgeInsets.fromLTRB(14, 12, 14, 4),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: _cs.primary.withValues(alpha: .06),
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: _cs.primary.withValues(alpha: .20)),
      ),
      child: Row(
        children: [
          Icon(Icons.info_outline_rounded, color: _cs.primary, size: 18),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              AppStrings.t(
                'اسحب الفئة لإعادة ترتيبها في صفحة المتجر',
                'Drag a filter to reorder it in the store',
                'Faites glisser un filtre pour le réorganiser',
              ),
              style: TextStyle(
                fontSize: 11.5,
                color: _cs.onSurfaceVariant,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // List
  // ============================================================
  Widget _buildList() {
    return RefreshIndicator(
      color: _cs.primary,
      onRefresh: _load,
      child: ReorderableListView.builder(
        padding: const EdgeInsets.fromLTRB(12, 8, 12, 100),
        buildDefaultDragHandles: false,
        itemCount: _filters.length,
        onReorder: _onReorder,
        proxyDecorator: (child, _, __) => Material(
          color: Colors.transparent,
          elevation: 8,
          shadowColor: _cs.primary.withValues(alpha: .4),
          borderRadius: BorderRadius.circular(AppRadius.lg),
          child: child,
        ),
        itemBuilder: (_, i) => _buildItem(_filters[i], i),
      ),
    );
  }

  Widget _buildItem(ProductFilterModel f, int index) {
    final isAll = f.key == 'all';
    final accent = f.isActive ? _cs.primary : _cs.onSurfaceVariant;

    return Container(
      key: ValueKey('filter_${f.id}'),
      margin: const EdgeInsets.only(bottom: 10),
      child: ReorderableDelayedDragStartListener(
        index: index,
        child: Container(
          decoration: BoxDecoration(
            color: _cs.surface,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: f.isActive
                  ? accent.withValues(alpha: .25)
                  : _cs.outlineVariant.withValues(alpha: .5),
              width: f.isActive ? 1.2 : 1,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.all(14),
                child: Row(
                  children: [
                    // Icon + Drag Handle
                    Stack(
                      children: [
                        Container(
                          width: 48,
                          height: 48,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: accent.withValues(alpha: .12),
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Text(
                            f.icon,
                            style: const TextStyle(fontSize: 22),
                          ),
                        ),
                        Positioned(
                          bottom: -2,
                          right: -2,
                          child: Container(
                            padding: const EdgeInsets.all(3),
                            decoration: BoxDecoration(
                              color: _cs.surface,
                              shape: BoxShape.circle,
                              border: Border.all(color: _cs.outlineVariant),
                            ),
                            child: Icon(
                              Icons.drag_indicator_rounded,
                              size: 12,
                              color: _cs.onSurfaceVariant,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(width: 12),

                    // Info
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Row(
                            children: [
                              Flexible(
                                child: Text(
                                  f.label,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w800,
                                    color: _cs.onSurface,
                                  ),
                                ),
                              ),
                              if (isAll) ...[
                                const SizedBox(width: 6),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 6,
                                    vertical: 2,
                                  ),
                                  decoration: BoxDecoration(
                                    color: _cs.tertiary.withValues(alpha: .15),
                                    borderRadius: BorderRadius.circular(999),
                                  ),
                                  child: Text(
                                    AppStrings.t(
                                      'أساسية',
                                      'Default',
                                      'Par défaut',
                                    ),
                                    style: TextStyle(
                                      fontSize: 9,
                                      fontWeight: FontWeight.w800,
                                      color: _cs.tertiary,
                                    ),
                                  ),
                                ),
                              ],
                            ],
                          ),
                          const SizedBox(height: 4),
                          SafeRow(
                            children: [
                              Icon(
                                Icons.sort_rounded,
                                size: 12,
                                color: _cs.onSurfaceVariant,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                _sortTypeLabel(f.sortType),
                                style: TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w600,
                                  color: _cs.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),

                    // Status
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: f.isActive
                            ? _cs.primary.withValues(alpha: .15)
                            : _cs.onSurfaceVariant.withValues(alpha: .15),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        f.isActive
                            ? AppStrings.t('مفعّلة', 'Active', 'Active')
                            : AppStrings.t('معطّلة', 'Disabled', 'Désactivée'),
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                          color: f.isActive
                              ? _cs.primary
                              : _cs.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              Divider(
                height: 1,
                color: _cs.outlineVariant.withValues(alpha: .5),
              ),

              Row(
                children: [
                  Expanded(
                    child: _action(
                      icon: f.isActive
                          ? Icons.visibility_off_rounded
                          : Icons.visibility_rounded,
                      label: f.isActive
                          ? AppStrings.t('تعطيل', 'Disable', 'Désactiver')
                          : AppStrings.t('تفعيل', 'Enable', 'Activer'),
                      color: f.isActive ? _cs.onSurfaceVariant : _cs.primary,
                      onTap: () => _toggle(f),
                    ),
                  ),
                  _divider(),
                  Expanded(
                    child: _action(
                      icon: Icons.edit_rounded,
                      label: AppStrings.t('تعديل', 'Edit', 'Modifier'),
                      color: _cs.primary,
                      onTap: () => _openEditor(f),
                    ),
                  ),
                  if (!isAll) ...[
                    _divider(),
                    Expanded(
                      child: _action(
                        icon: Icons.delete_rounded,
                        label: AppStrings.t('حذف', 'Delete', 'Supprimer'),
                        color: _cs.error,
                        onTap: () => _delete(f),
                      ),
                    ),
                  ],
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _action({
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 10),
          child: SafeRow(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, color: color, size: 16),
              const SizedBox(width: 5),
              Text(
                label,
                style: TextStyle(
                  color: color,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _divider() => Container(
    width: 1,
    height: 32,
    color: _cs.outlineVariant.withValues(alpha: .5),
  );

  // ============================================================
  String _sortTypeLabel(String key) {
    switch (key) {
      case 'featured':
        return AppStrings.t('المميزة أولاً', 'Featured first', 'En vedette');
      case 'cheapest':
        return AppStrings.t('الأرخص', 'Cheapest', 'Moins cher');
      case 'expensive':
        return AppStrings.t('الأغلى', 'Most expensive', 'Plus cher');
      case 'newest':
        return AppStrings.t('الأحدث', 'Newest', 'Plus récent');
      case 'oldest':
        return AppStrings.t('الأقدم', 'Oldest', 'Plus ancien');
      case 'name_asc':
        return AppStrings.t('أبجدي (أ-ي)', 'A-Z', 'A-Z');
      case 'name_desc':
        return AppStrings.t('أبجدي (ي-أ)', 'Z-A', 'Z-A');
      case 'stock_desc':
        return AppStrings.t(
          'الأكثر مخزوناً',
          'Stock high-low',
          'Stock décroissant',
        );
      case 'stock_asc':
        return AppStrings.t(
          'الأقل مخزوناً',
          'Stock low-high',
          'Stock croissant',
        );
      case 'default':
      default:
        return AppStrings.t('الافتراضي', 'Default', 'Par défaut');
    }
  }
}

// ============================================================
// ==================== Filter Editor ========================
// ============================================================

class _FilterEditor extends StatefulWidget {
  final ProductFilterModel? filter;
  final VoidCallback onSaved;

  const _FilterEditor({this.filter, required this.onSaved});

  @override
  State<_FilterEditor> createState() => _FilterEditorState();
}

class _FilterEditorState extends State<_FilterEditor> {
  final _formKey = GlobalKey<FormState>();
  final _keyCtrl = TextEditingController();
  final _labelCtrl = TextEditingController();
  final _iconCtrl = TextEditingController(text: '📦');
  final _orderCtrl = TextEditingController();

  String _sortType = 'newest';
  bool _isActive = true;
  bool _saving = false;

  bool get _isEdit => widget.filter != null;
  bool get _isAll => widget.filter?.key == 'all';

  ColorScheme get _cs => Theme.of(context).colorScheme;

  @override
  void initState() {
    super.initState();
    if (_isEdit) {
      final f = widget.filter!;
      _keyCtrl.text = f.key;
      _labelCtrl.text = f.label;
      _iconCtrl.text = f.icon;
      _orderCtrl.text = (f.displayOrder + 1).toString();
      _sortType = f.sortType;
      _isActive = f.isActive;
    } else {
      _orderCtrl.text = '1';
    }
  }

  @override
  void dispose() {
    _keyCtrl.dispose();
    _labelCtrl.dispose();
    _iconCtrl.dispose();
    _orderCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);

    final order = int.tryParse(_orderCtrl.text.trim()) ?? 1;

    final res = _isEdit
        ? await ProductFilterService.update(
            id: widget.filter!.id,
            key: _isAll ? null : _keyCtrl.text.trim(),
            label: _labelCtrl.text.trim(),
            icon: _iconCtrl.text.trim(),
            sortType: _sortType,
            isActive: _isActive,
            displayOrder: order - 1,
          )
        : await ProductFilterService.add(
            key: _keyCtrl.text.trim(),
            label: _labelCtrl.text.trim(),
            icon: _iconCtrl.text.trim(),
            sortType: _sortType,
            isActive: _isActive,
            displayOrder: order - 1,
          );

    if (!mounted) return;
    setState(() => _saving = false);

    if (res['success'] == true) {
      Navigator.pop(context);
      widget.onSaved();
      _snack(res['message']?.toString() ?? '');
    } else {
      _snack(res['message']?.toString() ?? '');
    }
  }

  void _snack(String msg) {
    if (!mounted || msg.isEmpty) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg), behavior: SnackBarBehavior.floating),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: AppLocaleController.instance.direction,
      child: Container(
        padding: EdgeInsets.only(
          left: 20,
          right: 20,
          top: 16,
          bottom: MediaQuery.of(context).viewInsets.bottom + 20,
        ),
        decoration: BoxDecoration(
          color: _cs.surface,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        ),
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.92,
        ),
        child: SafeArea(
          top: false,
          child: SingleChildScrollView(
            child: Form(
              key: _formKey,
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
                        color: _cs.outlineVariant,
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Header
                  Row(
                    children: [
                      Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          color: _cs.primary.withValues(alpha: .12),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Icon(
                          _isEdit ? Icons.edit_rounded : Icons.add_rounded,
                          color: _cs.primary,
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
                              _isEdit
                                  ? AppStrings.t(
                                      'تعديل الفئة',
                                      'Edit filter',
                                      'Modifier le filtre',
                                    )
                                  : AppStrings.t(
                                      'فئة جديدة',
                                      'New filter',
                                      'Nouveau filtre',
                                    ),
                              style: TextStyle(
                                fontSize: 17,
                                fontWeight: FontWeight.w900,
                                color: _cs.onSurface,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              AppStrings.t(
                                'تظهر كأزرار ترتيب في المتجر',
                                'Shows as sort buttons in store',
                                'Apparaît comme boutons de tri',
                              ),
                              style: TextStyle(
                                color: _cs.onSurfaceVariant,
                                fontSize: 11.5,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 20),

                  // Label
                  AppTextField(
                    controller: _labelCtrl,
                    label: AppStrings.t(
                      'الاسم الظاهر (مثال: الأرخص)',
                      'Display name (e.g. Cheapest)',
                      'Nom affiché (ex: Moins cher)',
                    ),
                    icon: Icons.label_outline_rounded,
                    validator: (v) => (v == null || v.trim().isEmpty)
                        ? AppStrings.t('مطلوب', 'Required', 'Requis')
                        : null,
                  ),
                  const SizedBox(height: 12),

                  // Key (only if not "all")
                  if (!_isAll) ...[
                    AppTextField(
                      controller: _keyCtrl,
                      label: AppStrings.t(
                        'المفتاح (إنجليزي بدون مسافات)',
                        'Key (English, no spaces)',
                        'Clé (anglais, sans espaces)',
                      ),
                      icon: Icons.vpn_key_outlined,
                      validator: (v) {
                        if (_isEdit && _isAll) return null;
                        if (v == null || v.trim().isEmpty) {
                          return AppStrings.t('مطلوب', 'Required', 'Requis');
                        }
                        if (!RegExp(r'^[a-z0-9_]+$').hasMatch(v.trim())) {
                          return AppStrings.t(
                            'أحرف إنجليزية صغيرة وأرقام و _ فقط',
                            'Only lowercase letters, digits and _',
                            'Lettres minuscules, chiffres et _',
                          );
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 12),
                  ],

                  // Icon
                  AppTextField(
                    controller: _iconCtrl,
                    label: AppStrings.t(
                      'الأيقونة (Emoji)',
                      'Icon (Emoji)',
                      'Icône (Emoji)',
                    ),
                    icon: Icons.emoji_emotions_outlined,
                  ),
                  const SizedBox(height: 16),

                  // Sort Type
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 4,
                      vertical: 6,
                    ),
                    child: SafeRow(
                      children: [
                        Icon(
                          Icons.sort_rounded,
                          size: 15,
                          color: _cs.onSurfaceVariant,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          AppStrings.t(
                            'نوع الترتيب',
                            'Sort type',
                            'Type de tri',
                          ),
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                            color: _cs.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  _buildSortTypePicker(),
                  const SizedBox(height: 12),

                  // Order
                  AppTextField(
                    controller: _orderCtrl,
                    label: AppStrings.t('الترتيب', 'Order', 'Ordre'),
                    icon: Icons.format_list_numbered_rounded,
                    keyboardType: TextInputType.number,
                    validator: (v) {
                      final n = int.tryParse(v ?? '');
                      if (n == null || n < 1) {
                        return AppStrings.t(
                          'رقم ≥ 1',
                          'Number ≥ 1',
                          'Nombre ≥ 1',
                        );
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 12),

                  // Active
                  Container(
                    decoration: BoxDecoration(
                      color: _cs.surfaceContainerHighest,
                      borderRadius: BorderRadius.circular(AppRadius.md),
                      border: Border.all(color: _cs.outlineVariant),
                    ),
                    child: SwitchListTile(
                      value: _isActive,
                      onChanged: (v) => setState(() => _isActive = v),
                      activeColor: _cs.primary,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 4,
                      ),
                      title: Text(
                        AppStrings.t('مفعّلة', 'Active', 'Active'),
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      subtitle: Text(
                        AppStrings.t(
                          'تظهر للمستخدمين',
                          'Shown to users',
                          'Affiché aux utilisateurs',
                        ),
                        style: TextStyle(
                          fontSize: 11.5,
                          color: _cs.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(height: 20),

                  AppButton(
                    label: _isEdit
                        ? AppStrings.t('تحديث', 'Update', 'Mettre à jour')
                        : AppStrings.t('إضافة', 'Add', 'Ajouter'),
                    icon: _isEdit ? Icons.save_rounded : Icons.add_rounded,
                    color: _cs.primary,
                    loading: _saving,
                    onPressed: _save,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSortTypePicker() {
    final cs = _cs;
    final options = {
      'featured': AppStrings.t('المميزة أولاً', 'Featured first', 'En vedette'),
      'cheapest': AppStrings.t('الأرخص', 'Cheapest', 'Moins cher'),
      'expensive': AppStrings.t('الأغلى', 'Most expensive', 'Plus cher'),
      'newest': AppStrings.t('الأحدث', 'Newest', 'Plus récent'),
      'oldest': AppStrings.t('الأقدم', 'Oldest', 'Plus ancien'),
      'name_asc': AppStrings.t('أبجدي (أ-ي)', 'A-Z', 'A-Z'),
      'name_desc': AppStrings.t('أبجدي (ي-أ)', 'Z-A', 'Z-A'),
      'stock_desc': AppStrings.t(
        'الأكثر مخزوناً',
        'Stock high-low',
        'Stock décroissant',
      ),
      'stock_asc': AppStrings.t(
        'الأقل مخزوناً',
        'Stock low-high',
        'Stock croissant',
      ),
      'default': AppStrings.t('الافتراضي', 'Default', 'Par défaut'),
    };

    return Container(
      decoration: BoxDecoration(
        color: cs.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: cs.outlineVariant),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: _sortType,
          isExpanded: true,
          padding: const EdgeInsets.symmetric(horizontal: 14),
          borderRadius: BorderRadius.circular(AppRadius.md),
          dropdownColor: cs.surface,
          items: options.entries
              .map(
                (e) => DropdownMenuItem(
                  value: e.key,
                  child: Text(
                    e.value,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              )
              .toList(),
          onChanged: (v) {
            if (v != null) setState(() => _sortType = v);
          },
        ),
      ),
    );
  }
}
