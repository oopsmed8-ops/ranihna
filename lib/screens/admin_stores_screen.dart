import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../core/app_strings.dart';
import '../core/app_locale.dart';
import '../models/home_section_model.dart';
import '../services/admin_service.dart';
import '../services/upload_service.dart';
import '../theme/app_colors.dart';
import '../theme/app_radius.dart';
import '../widgets/admin/draggable_store_button.dart';
import '../widgets/admin/image_picker_field.dart';
import '../widgets/common/app_button.dart';
import '../widgets/common/app_empty.dart';
import '../widgets/common/app_loader.dart';
import '../widgets/common/app_text_field.dart';
import '../widgets/store/store_header_card.dart';

import 'package:test_flutter/widgets/common/safe_row.dart';
class AdminStoresScreen extends StatefulWidget {
  const AdminStoresScreen({super.key});

  @override
  State<AdminStoresScreen> createState() => _AdminStoresScreenState();
}

class _AdminStoresScreenState extends State<AdminStoresScreen> {
  List<HomeSectionModel> _stores = [];
  bool _loading = true;

  // ============================================================
  // Theme
  // ============================================================
  ColorScheme get _cs => Theme.of(context).colorScheme;
  bool get _isDark => Theme.of(context).brightness == Brightness.dark;
  Color get _surface => _cs.surface;
  Color get _surfaceAlt => _cs.surfaceContainerHighest;
  Color get _textPrimary => _cs.onSurface;
  Color get _textSecondary => _cs.onSurfaceVariant;
  Color get _textHint => _cs.onSurfaceVariant.withValues(alpha: .55);
  Color get _border => _cs.outlineVariant.withValues(alpha: .5);
  Color get _dashboardColor =>
      _isDark ? const Color(0xFFFFC97A) : AppColors.dashboard;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final list = await AdminService.fetchSections();
    list.sort((a, b) => a.displayOrder.compareTo(b.displayOrder));
    if (!mounted) return;
    setState(() {
      _stores = list;
      _loading = false;
    });
  }

  Future<void> _delete(HomeSectionModel s) async {
    final ok = await _confirm(
      AppStrings.t('حذف المتجر', 'Delete store', 'Supprimer'),
      AppStrings.t(
        'حذف "${s.title}" نهائياً؟',
        'Delete "${s.title}" permanently?',
        'Supprimer "${s.title}" définitivement ?',
      ),
      confirmText: AppStrings.t('حذف', 'Delete', 'Supprimer'),
      confirmColor: _cs.error,
    );
    if (!ok) return;
    final res = await AdminService.deleteSection(s.id);
    if (!mounted) return;
    _snack(res['message']?.toString() ?? '');
    _load();
  }

  Future<void> _toggle(HomeSectionModel s) async {
    await AdminService.updateSection(id: s.id, isActive: !s.isActive);
    _load();
  }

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
    if (msg.isEmpty || !mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg), behavior: SnackBarBehavior.floating),
    );
  }

  void _openEditor([HomeSectionModel? store]) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) =>
          _StoreEditor(store: store, allStores: _stores, onSaved: _load),
    );
  }

  // ============================================================
  // Reorder
  // ============================================================
  Future<void> _onReorder(int oldIndex, int newIndex) async {
    if (newIndex > oldIndex) newIndex -= 1;

    setState(() {
      final item = _stores.removeAt(oldIndex);
      _stores.insert(newIndex, item);
    });

    final ids = _stores.map((s) => s.id).toList();
    final res = await AdminService.reorderSections(ids);

    if (!mounted) return;

    if (res['success'] == true) {
      _snack(AppStrings.t('تم حفظ الترتيب', 'Order saved', 'Ordre enregistré'));
    } else {
      _snack(AppStrings.t('فشل حفظ الترتيب', 'Failed to save', 'Échec'));
      await _load();
    }
  }

  // ============================================================
  // Build
  // ============================================================
  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: AppLocaleController.instance.direction,
      child: Scaffold(
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        appBar: AppBar(
          leading: const BackButton(),
          title: Text(
            AppStrings.t(
              'إدارة المتاجر',
              'Manage stores',
              'Gérer les boutiques',
            ),
          ),
          backgroundColor: _surface,
          foregroundColor: _textPrimary,
          surfaceTintColor: Colors.transparent,
          elevation: 0,
          iconTheme: IconThemeData(color: _textPrimary),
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
              icon: const Icon(Icons.refresh_rounded),
              onPressed: _load,
            ),
          ],
        ),
        body: SafeArea(
          child: Stack(
            children: [
              _buildBody(),
              if (!_loading) DraggableStoreButton(onTap: () => _openEditor()),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBody() {
    if (_loading) return const AppLoader();

    if (_stores.isEmpty) {
      return RefreshIndicator(
        color: _dashboardColor,
        onRefresh: _load,
        child: ListView(
          children: [
            const SizedBox(height: 100),
            AppEmpty(
              message: AppStrings.t(
                'لا توجد متاجر بعد\nاضغط الزر العائم لإضافة متجر',
                'No stores yet\nTap the button to add one',
                'Aucune boutique\nAppuyez pour en ajouter',
              ),
              icon: Icons.storefront_outlined,
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      color: _dashboardColor,
      onRefresh: _load,
      child: ReorderableListView.builder(
        padding: const EdgeInsets.fromLTRB(12, 12, 12, 100),
        buildDefaultDragHandles: false,
        itemCount: _stores.length,
        onReorder: _onReorder,
        proxyDecorator: (child, index, animation) {
          return Material(
            color: Colors.transparent,
            elevation: 8,
            shadowColor: _dashboardColor.withValues(alpha: 0.4),
            borderRadius: BorderRadius.circular(AppRadius.xl),
            child: child,
          );
        },
        itemBuilder: (_, i) => _buildReorderableItem(_stores[i], i),
      ),
    );
  }

  Widget _buildReorderableItem(HomeSectionModel s, int index) {
    return Container(
      key: ValueKey('store_${s.id}'),
      margin: const EdgeInsets.only(bottom: 14),
      child: ReorderableDelayedDragStartListener(
        index: index,
        child: _storeCard(s),
      ),
    );
  }

  // ============================================================
  // Store Card
  // ============================================================
  Widget _storeCard(HomeSectionModel s) {
    final keywords = s.keywordsList;

    return Container(
      margin: EdgeInsets.zero,
      decoration: BoxDecoration(
        color: _surface,
        borderRadius: BorderRadius.circular(AppRadius.xl),
        border: Border.all(color: _border),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          StoreHeaderCard(
            title: s.title,
            icon: s.icon,
            logoUrl: s.logoUrl,
            backgrounds: s.backgroundList,
            subtitle: s.displayDescription,
            statusLabel: s.isActive
                ? AppStrings.t('نشط', 'Active', 'Actif')
                : AppStrings.t('معطل', 'Disabled', 'Désactivé'),
            statusColor: s.isActive
                ? (_isDark ? const Color(0xFF81C784) : AppColors.success)
                : _cs.error,
            showCounter: true,
          ),

          // Keywords
          if (keywords.isNotEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 10, 12, 0),
              child: Wrap(
                spacing: 6,
                runSpacing: 6,
                children: keywords.map((k) {
                  return Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: _cs.primary.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(
                        color: _cs.primary.withValues(alpha: 0.2),
                      ),
                    ),
                    child: Text(
                      k,
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w600,
                        color: _cs.primary,
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),

          // Meta
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 10, 12, 8),
            child: SafeRow(
              children: [
                Icon(
                  Icons.inventory_2_outlined,
                  size: 14,
                  color: _textSecondary,
                ),
                const SizedBox(width: 4),
                Text(
                  AppStrings.t('منتجات المتجر', 'Store products', 'Produits'),
                  style: TextStyle(
                    fontSize: 11,
                    color: _textSecondary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const Spacer(),
                Text(
                  AppStrings.t(
                    'الترتيب: ${s.displayOrder + 1}',
                    'Order: ${s.displayOrder + 1}',
                    'Ordre : ${s.displayOrder + 1}',
                  ),
                  style: TextStyle(fontSize: 10, color: _textHint),
                ),
              ],
            ),
          ),

          // Actions
          Divider(height: 1, color: _cs.outlineVariant),
          Row(
            children: [
              Expanded(
                child: _actionBtn(
                  icon: s.isActive
                      ? Icons.visibility_rounded
                      : Icons.visibility_off_rounded,
                  label: s.isActive
                      ? AppStrings.t('إخفاء', 'Hide', 'Masquer')
                      : AppStrings.t('إظهار', 'Show', 'Afficher'),
                  color: s.isActive
                      ? (_isDark ? const Color(0xFF81C784) : AppColors.success)
                      : _textHint,
                  onTap: () => _toggle(s),
                ),
              ),
              Container(width: 1, height: 36, color: _cs.outlineVariant),
              Expanded(
                child: _actionBtn(
                  icon: Icons.edit_rounded,
                  label: AppStrings.t('تعديل', 'Edit', 'Modifier'),
                  color: _isDark ? const Color(0xFF64B5F6) : AppColors.info,
                  onTap: () => _openEditor(s),
                ),
              ),
              Container(width: 1, height: 36, color: _cs.outlineVariant),
              Expanded(
                child: _actionBtn(
                  icon: Icons.delete_rounded,
                  label: AppStrings.t('حذف', 'Delete', 'Supprimer'),
                  color: _cs.error,
                  onTap: () => _delete(s),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _actionBtn({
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
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ============================================================
// Store Editor
// ============================================================
class _StoreEditor extends StatefulWidget {
  final HomeSectionModel? store;
  final List<HomeSectionModel> allStores;
  final VoidCallback onSaved;

  const _StoreEditor({
    this.store,
    required this.allStores,
    required this.onSaved,
  });

  @override
  State<_StoreEditor> createState() => _StoreEditorState();
}

class _StoreEditorState extends State<_StoreEditor> {
  final _formKey = GlobalKey<FormState>();
  final _title = TextEditingController();
  final _icon = TextEditingController(text: '🏪');
  final _order = TextEditingController();
  final _keywords = TextEditingController();
  final _description = TextEditingController();

  File? _logoFile;
  String? _existingLogoUrl;

  List<String> _existingBackgrounds = [];
  List<File> _newBackgroundFiles = [];

  bool _saving = false;

  ColorScheme get _cs => Theme.of(context).colorScheme;
  bool get _isDark => Theme.of(context).brightness == Brightness.dark;
  Color get _surface => _cs.surface;
  Color get _textPrimary => _cs.onSurface;
  Color get _textSecondary => _cs.onSurfaceVariant;
  Color get _textHint => _cs.onSurfaceVariant.withValues(alpha: .55);
  Color get _border => _cs.outlineVariant.withValues(alpha: .5);
  Color get _dashboardColor =>
      _isDark ? const Color(0xFFFFC97A) : AppColors.dashboard;

  bool get _isEdit => widget.store != null;
  int get _maxOrder => widget.allStores.isEmpty
      ? 0
      : widget.allStores
            .map((s) => s.displayOrder)
            .reduce((a, b) => a > b ? a : b);

  @override
  void initState() {
    super.initState();
    if (_isEdit) {
      final s = widget.store!;
      _title.text = s.title;
      _icon.text = s.icon;
      _order.text = (s.displayOrder + 1).toString();
      _keywords.text = s.keywords ?? '';
      _description.text = s.description ?? '';
      _existingLogoUrl = s.logoUrl;
      _existingBackgrounds = List.from(s.backgroundList);
    } else {
      _order.text = (_maxOrder + 1).toString();
    }
  }

  @override
  void dispose() {
    _title.dispose();
    _icon.dispose();
    _order.dispose();
    _keywords.dispose();
    _description.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);

    // رفع الشعار
    String? logoUrl = _existingLogoUrl;
    if (_logoFile != null) {
      final uploaded = await UploadService.uploadImage(
        file: _logoFile!,
        type: 'ad',
      );
      if (uploaded == null) {
        if (!mounted) return;
        setState(() => _saving = false);
        _snack(AppStrings.t('فشل رفع الشعار', 'Upload failed', 'Échec'));
        return;
      }
      logoUrl = uploaded;
    }

    // رفع الخلفيات
    final List<String> finalBackgrounds = List.from(_existingBackgrounds);
    for (final f in _newBackgroundFiles) {
      final uploaded = await UploadService.uploadImage(file: f, type: 'ad');
      if (uploaded == null) {
        if (!mounted) return;
        setState(() => _saving = false);
        _snack(AppStrings.t('فشل رفع إحدى الخلفيات', 'Upload failed', 'Échec'));
        return;
      }
      finalBackgrounds.add(uploaded);
    }

    final backgroundStr = finalBackgrounds.isEmpty
        ? null
        : finalBackgrounds.join(',');

    final int desiredOrder = int.tryParse(_order.text.trim()) ?? 1;
    final int desiredIndex = (desiredOrder - 1).clamp(0, 999);

    final res = _isEdit
        ? await AdminService.updateSection(
            id: widget.store!.id,
            title: _title.text.trim(),
            icon: _icon.text.trim(),
            logoUrl: logoUrl,
            backgroundUrl: backgroundStr,
            keywords: _keywords.text.trim(),
            description: _description.text.trim(),
          )
        : await AdminService.addSection(
            title: _title.text.trim(),
            icon: _icon.text.trim(),
            logoUrl: logoUrl,
            backgroundUrl: backgroundStr,
            keywords: _keywords.text.trim(),
            description: _description.text.trim(),
          );

    if (!mounted) return;

    if (res['success'] != true) {
      setState(() => _saving = false);
      _snack(
        res['message']?.toString() ?? AppStrings.t('فشل', 'Failed', 'Échec'),
      );
      return;
    }

    final int newId = _isEdit
        ? widget.store!.id
        : (res['section_id'] is int ? res['section_id'] : 0);

    if (newId > 0) {
      final fresh = await AdminService.fetchSections();
      fresh.sort((a, b) => a.displayOrder.compareTo(b.displayOrder));

      await AdminService.insertAtOrder(
        sectionId: newId,
        newOrder: desiredIndex + 1,
        allStores: fresh,
      );
    }

    if (!mounted) return;
    setState(() => _saving = false);
    Navigator.pop(context);
    widget.onSaved();
    _snack(AppStrings.t('تم الحفظ', 'Saved', 'Enregistré'));
  }

  void _snack(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg), behavior: SnackBarBehavior.floating),
    );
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
      decoration: BoxDecoration(
        color: _surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
      ),
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.92,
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
                    color: _cs.outlineVariant,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                _isEdit
                    ? AppStrings.t('تعديل المتجر', 'Edit store', 'Modifier')
                    : AppStrings.t(
                        'متجر جديد',
                        'New store',
                        'Nouvelle boutique',
                      ),
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w900,
                  color: _textPrimary,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 6),
              Text(
                _isEdit
                    ? AppStrings.t(
                        'حدّث بيانات المتجر',
                        'Update store details',
                        'Mettre à jour',
                      )
                    : AppStrings.t(
                        'أضف متجراً جديداً مع شعار وخلفيات',
                        'Add a store with logo and backgrounds',
                        'Ajouter une boutique',
                      ),
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 12, color: _textHint),
              ),
              const SizedBox(height: 20),

              _sectionLabel(AppStrings.t('شعار المتجر', 'Store logo', 'Logo')),
              const SizedBox(height: 8),
              Center(
                child: ImagePickerField(
                  initialUrl: _existingLogoUrl,
                  circular: true,
                  size: 120,
                  fallbackText: _icon.text.isNotEmpty ? _icon.text : '🏪',
                  onPicked: (file) => setState(() => _logoFile = file),
                ),
              ),

              const SizedBox(height: 20),

              _sectionLabel(
                AppStrings.t(
                  'خلفيات المتجر',
                  'Store backgrounds',
                  'Arrière-plans',
                ),
              ),
              const SizedBox(height: 4),
              Text(
                AppStrings.t(
                  'يمكنك إضافة صورة أو أكثر — ستتغير تلقائياً',
                  'You can add multiple images — they will rotate',
                  'Vous pouvez ajouter plusieurs images',
                ),
                style: TextStyle(fontSize: 11, color: _textHint),
              ),
              const SizedBox(height: 10),
              MultiImagePickerField(
                initialUrls: _existingBackgrounds,
                initialFiles: _newBackgroundFiles,
                maxImages: 10,
                onChanged: (urls, files) {
                  _existingBackgrounds = urls;
                  _newBackgroundFiles = files;
                },
              ),

              const SizedBox(height: 20),

              _sectionLabel(
                AppStrings.t(
                  'المعلومات الأساسية',
                  'Basic info',
                  'Informations',
                ),
              ),
              const SizedBox(height: 8),

              AppTextField(
                controller: _title,
                label: AppStrings.t('اسم المتجر', 'Store name', 'Nom'),
                icon: Icons.storefront_rounded,
                validator: (v) => (v == null || v.trim().isEmpty)
                    ? AppStrings.t('مطلوب', 'Required', 'Requis')
                    : null,
              ),
              const SizedBox(height: 12),

              Row(
                children: [
                  Expanded(
                    child: AppTextField(
                      controller: _icon,
                      label: AppStrings.t('الرمز', 'Icon', 'Icône'),
                      icon: Icons.emoji_emotions_outlined,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: AppTextField(
                      controller: _order,
                      label: AppStrings.t('الترتيب', 'Order', 'Ordre'),
                      icon: Icons.format_list_numbered_rounded,
                      keyboardType: TextInputType.number,
                      validator: (v) {
                        final n = int.tryParse(v ?? '');
                        if (n == null || n < 1) {
                          return AppStrings.t(
                            'رقم صحيح',
                            'Invalid',
                            'Invalide',
                          );
                        }
                        return null;
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                AppStrings.t(
                  'عند اختيار رقم، تُزاح المتاجر الأخرى تلقائياً',
                  'Others will be shifted automatically',
                  'Les autres seront décalées automatiquement',
                ),
                style: TextStyle(fontSize: 10.5, color: _textHint),
              ),

              const SizedBox(height: 12),

              AppTextField(
                controller: _description,
                label: AppStrings.t('وصف المتجر', 'Description', 'Description'),
                icon: Icons.description_outlined,
                maxLines: 2,
              ),
              const SizedBox(height: 12),

              AppTextField(
                controller: _keywords,
                label: AppStrings.t(
                  'كلمات مفتاحية (مفصولة بفاصلة)',
                  'Keywords (comma separated)',
                  'Mots-clés (séparés par virgule)',
                ),
                icon: Icons.tag_rounded,
              ),

              const SizedBox(height: 24),

              AppButton(
                label: _isEdit
                    ? AppStrings.t(
                        'تحديث المتجر',
                        'Update store',
                        'Mettre à jour',
                      )
                    : AppStrings.t('إضافة المتجر', 'Add store', 'Ajouter'),
                color: _dashboardColor,
                loading: _saving,
                onPressed: _save,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _sectionLabel(String text) {
    return SafeRow(
      children: [
        Container(
          width: 4,
          height: 16,
          decoration: BoxDecoration(
            color: _dashboardColor,
            borderRadius: BorderRadius.circular(2),
          ),
        ),
        const SizedBox(width: 8),
        Text(
          text,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w900,
            color: _textPrimary,
          ),
        ),
      ],
    );
  }
}
