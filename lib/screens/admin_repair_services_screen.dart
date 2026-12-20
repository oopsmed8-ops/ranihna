import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../core/app_strings.dart';
import '../core/app_locale.dart';
import '../models/repair_service_model.dart';
import '../services/admin_service.dart';
import '../theme/app_colors.dart';
import '../theme/app_radius.dart';
import '../widgets/repair/repair_service_editor.dart';

import 'package:test_flutter/widgets/common/safe_row.dart';
class AdminRepairServicesScreen extends StatefulWidget {
  const AdminRepairServicesScreen({super.key});

  @override
  State<AdminRepairServicesScreen> createState() =>
      _AdminRepairServicesScreenState();
}

class _AdminRepairServicesScreenState extends State<AdminRepairServicesScreen> {
  List<RepairServiceModel> _services = [];
  List<RepairServiceModel> _filtered = [];
  bool _loading = true;
  final _searchCtrl = TextEditingController();
  String _search = '';

  // ============================================================
  ColorScheme get _cs => Theme.of(context).colorScheme;
  bool get _isDark => Theme.of(context).brightness == Brightness.dark;

  Color get _repairColor =>
      _isDark ? const Color(0xFF72DED4) : AppColors.repair;

  // ============================================================
  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  // ============================================================
  // Load
  // ============================================================
  Future<void> _load() async {
    setState(() => _loading = true);
    final list = await AdminService.fetchAllRepairServices();
    if (!mounted) return;
    list.sort((a, b) => a.displayOrder.compareTo(b.displayOrder));
    setState(() {
      _services = list;
      _loading = false;
      _applyFilters();
    });
  }

  void _applyFilters() {
    if (_search.isEmpty) {
      _filtered = List.from(_services);
    } else {
      final q = _search.toLowerCase();
      _filtered = _services.where((s) {
        return s.name.toLowerCase().contains(q) ||
            s.description.toLowerCase().contains(q) ||
            s.category.toLowerCase().contains(q);
      }).toList();
    }
  }

  // ============================================================
  // Actions
  // ============================================================
  Future<void> _delete(RepairServiceModel s) async {
    final ok = await _confirm(
      AppStrings.t('حذف الخدمة', 'Delete service', 'Supprimer le service'),
      AppStrings.t(
        'حذف "${s.name}" نهائياً؟\n\nسيتم حذف كل الوسائط والخدمات الفرعية.',
        'Delete "${s.name}" permanently?\n\nAll media and sub-services will be deleted.',
        'Supprimer "${s.name}" définitivement ?\n\nTous les médias seront supprimés.',
      ),
      confirmText: AppStrings.t('حذف نهائي', 'Delete permanently', 'Supprimer'),
      confirmColor: _cs.error,
    );
    if (!ok) return;

    final res = await AdminService.deleteRepairService(s.id);
    if (!mounted) return;
    _snack(res['message']?.toString() ?? '');
    if (res['success'] == true) await _load();
  }

  Future<void> _toggle(RepairServiceModel s) async {
    final res = await AdminService.updateRepairService(
      id: s.id,
      isActive: !s.isActive,
    );
    if (!mounted) return;
    _snack(res['message']?.toString() ?? '');
    if (res['success'] == true) await _load();
  }

  // ============================================================
  // Reorder
  // ============================================================
  Future<void> _onReorder(int oldIndex, int newIndex) async {
    if (newIndex > oldIndex) newIndex -= 1;

    setState(() {
      final item = _services.removeAt(oldIndex);
      _services.insert(newIndex, item);
      _applyFilters();
    });

    for (int i = 0; i < _services.length; i++) {
      final s = _services[i];
      if (s.displayOrder != i) {
        await AdminService.updateRepairService(id: s.id, displayOrder: i);
      }
    }

    if (!mounted) return;
    _snack(AppStrings.t('تم حفظ الترتيب', 'Order saved', 'Ordre enregistré'));
  }

  // ============================================================
  // Editor
  // ============================================================
  void _openEditor([RepairServiceModel? service]) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => RepairServiceEditor(service: service, onSaved: _load),
    );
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
              'خدمات التصليح',
              'Repair services',
              'Services de réparation',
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
                    backgroundColor: _repairColor,
                    foregroundColor: Colors.white,
                    icon: const Icon(Icons.add_rounded),
                    label: Text(
                      AppStrings.t(
                        'خدمة جديدة',
                        'New service',
                        'Nouveau service',
                      ),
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
  // Body
  // ============================================================
  Widget _buildBody() {
    if (_loading) return const Center(child: CircularProgressIndicator());

    if (_services.isEmpty) {
      return RefreshIndicator(
        color: _repairColor,
        onRefresh: _load,
        child: ListView(
          children: [
            const SizedBox(height: 120),
            Icon(
              Icons.build_outlined,
              size: 64,
              color: _cs.onSurfaceVariant.withValues(alpha: .4),
            ),
            const SizedBox(height: 16),
            Center(
              child: Text(
                AppStrings.t(
                  'لا توجد خدمات تصليح بعد',
                  'No repair services yet',
                  'Aucun service de réparation',
                ),
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                  color: _cs.onSurfaceVariant,
                ),
              ),
            ),
            const SizedBox(height: 8),
            Center(
              child: Text(
                AppStrings.t(
                  'اضغط زر الإضافة لإنشاء خدمة',
                  'Tap add button to create a service',
                  'Appuyez sur + pour créer un service',
                ),
                style: TextStyle(
                  fontSize: 12.5,
                  color: _cs.onSurfaceVariant.withValues(alpha: .7),
                ),
              ),
            ),
          ],
        ),
      );
    }

    return Column(
      children: [
        _buildSearchBar(),
        _buildStats(),
        Expanded(child: _buildList()),
      ],
    );
  }

  // ============================================================
  // Search Bar
  // ============================================================
  Widget _buildSearchBar() {
    return Container(
      color: _cs.surface,
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
      child: TextField(
        controller: _searchCtrl,
        onChanged: (v) {
          _search = v.trim();
          setState(() => _applyFilters());
        },
        decoration: InputDecoration(
          hintText: AppStrings.t(
            'ابحث بالاسم أو التصنيف',
            'Search by name or category',
            'Rechercher par nom ou catégorie',
          ),
          prefixIcon: const Icon(Icons.search_rounded),
          suffixIcon: _searchCtrl.text.isNotEmpty
              ? IconButton(
                  onPressed: () {
                    _searchCtrl.clear();
                    _search = '';
                    setState(() => _applyFilters());
                  },
                  icon: const Icon(Icons.clear_rounded),
                )
              : null,
          filled: true,
          fillColor: _cs.surfaceContainerHighest,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 14,
            vertical: 12,
          ),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: BorderSide.none,
          ),
        ),
      ),
    );
  }

  // ============================================================
  // Stats
  // ============================================================
  Widget _buildStats() {
    final active = _services.where((s) => s.isActive).length;
    final inactive = _services.length - active;

    return Container(
      color: _cs.surface,
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
      child: Row(
        children: [
          _statChip(
            icon: Icons.build_rounded,
            label: AppStrings.t('الكل', 'Total', 'Total'),
            value: '${_services.length}',
            color: _repairColor,
          ),
          const SizedBox(width: 8),
          _statChip(
            icon: Icons.check_circle_rounded,
            label: AppStrings.t('نشطة', 'Active', 'Actives'),
            value: '$active',
            color: _cs.primary,
          ),
          const SizedBox(width: 8),
          _statChip(
            icon: Icons.visibility_off_rounded,
            label: AppStrings.t('مخفية', 'Hidden', 'Masquées'),
            value: '$inactive',
            color: _cs.onSurfaceVariant,
          ),
        ],
      ),
    );
  }

  Widget _statChip({
    required IconData icon,
    required String label,
    required String value,
    required Color color,
  }) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        decoration: BoxDecoration(
          color: color.withValues(alpha: .08),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: color.withValues(alpha: .2)),
        ),
        child: Row(
          children: [
            Icon(icon, size: 16, color: color),
            const SizedBox(width: 6),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    value,
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w900,
                      color: color,
                      height: 1.1,
                    ),
                  ),
                  Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w600,
                      color: _cs.onSurfaceVariant,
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
  // List
  // ============================================================
  Widget _buildList() {
    if (_filtered.isEmpty && _search.isNotEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.search_off_rounded,
              size: 48,
              color: _cs.onSurfaceVariant.withValues(alpha: .4),
            ),
            const SizedBox(height: 10),
            Text(
              AppStrings.t(
                'لا توجد نتائج مطابقة',
                'No matching results',
                'Aucun résultat',
              ),
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: _cs.onSurfaceVariant,
              ),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      color: _repairColor,
      onRefresh: _load,
      child: ReorderableListView.builder(
        padding: const EdgeInsets.fromLTRB(12, 8, 12, 100),
        buildDefaultDragHandles: false,
        itemCount: _filtered.length,
        onReorder: _onReorder,
        proxyDecorator: (child, index, animation) {
          return Material(
            color: Colors.transparent,
            elevation: 8,
            shadowColor: _repairColor.withValues(alpha: 0.4),
            borderRadius: BorderRadius.circular(AppRadius.xl),
            child: child,
          );
        },
        itemBuilder: (_, i) => _buildReorderableItem(_filtered[i], i),
      ),
    );
  }

  Widget _buildReorderableItem(RepairServiceModel s, int index) {
    return Container(
      key: ValueKey('repair_service_${s.id}'),
      margin: const EdgeInsets.only(bottom: 12),
      child: ReorderableDelayedDragStartListener(
        index: index,
        child: _serviceCard(s),
      ),
    );
  }

  // ============================================================
  // Service Card
  // ============================================================
  Widget _serviceCard(RepairServiceModel s) {
    final images = _extractImages(s);
    final hasImages = images.isNotEmpty;
    final firstImage = hasImages ? images.first : '';

    return Container(
      decoration: BoxDecoration(
        color: _cs.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _cs.outlineVariant.withValues(alpha: .5)),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // ─── Header: Image + Info ───
          Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Avatar/Image
                Container(
                  width: 60,
                  height: 60,
                  decoration: BoxDecoration(
                    color: _repairColor.withValues(alpha: .12),
                    borderRadius: BorderRadius.circular(16),
                    image: firstImage.isNotEmpty
                        ? DecorationImage(
                            image: CachedNetworkImageProvider(firstImage),
                            fit: BoxFit.cover,
                            onError: (_, __) {},
                          )
                        : null,
                  ),
                  alignment: Alignment.center,
                  child: firstImage.isEmpty
                      ? Text(s.icon, style: const TextStyle(fontSize: 28))
                      : null,
                ),
                const SizedBox(width: 12),

                // Info
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // Name + Status
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              s.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w900,
                                color: _cs.onSurface,
                              ),
                            ),
                          ),
                          const SizedBox(width: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 7,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: s.isActive
                                  ? _cs.primary.withValues(alpha: .15)
                                  : _cs.onSurfaceVariant.withValues(alpha: .15),
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              s.isActive
                                  ? AppStrings.t('نشطة', 'Active', 'Active')
                                  : AppStrings.t('مخفية', 'Hidden', 'Masquée'),
                              style: TextStyle(
                                fontSize: 9.5,
                                fontWeight: FontWeight.w800,
                                color: s.isActive
                                    ? _cs.primary
                                    : _cs.onSurfaceVariant,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),

                      // Description
                      if (s.description.isNotEmpty)
                        Text(
                          s.description,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 12,
                            height: 1.4,
                            color: _cs.onSurfaceVariant,
                          ),
                        ),

                      const SizedBox(height: 8),

                      // Meta chips
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: [
                          if (s.shouldShowPrice)
                            _metaChip(
                              icon: Icons.attach_money_rounded,
                              label: s.price > 0
                                  ? '${s.price.toStringAsFixed(0)} DA'
                                  : AppStrings.t(
                                      'حسب التقييم',
                                      'On estimate',
                                      'Sur devis',
                                    ),
                              color: _repairColor,
                            ),
                          if (s.shouldShowDuration)
                            _metaChip(
                              icon: Icons.schedule_rounded,
                              label: s.duration,
                              color: _cs.tertiary,
                            ),
                          if (s.items.isNotEmpty)
                            _metaChip(
                              icon: Icons.list_alt_rounded,
                              label: AppStrings.t(
                                '${s.items.length} خدمة فرعية',
                                '${s.items.length} sub-services',
                                '${s.items.length} sous-services',
                              ),
                              color: _cs.primary,
                            ),
                          if (images.length > 1)
                            _metaChip(
                              icon: Icons.photo_library_rounded,
                              label: '${images.length}',
                              color: _cs.onSurfaceVariant,
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // ─── Actions ───
          Divider(height: 1, color: _cs.outlineVariant.withValues(alpha: .5)),
          Row(
            children: [
              Expanded(
                child: _action(
                  icon: s.isActive
                      ? Icons.visibility_off_rounded
                      : Icons.visibility_rounded,
                  label: s.isActive
                      ? AppStrings.t('إخفاء', 'Hide', 'Masquer')
                      : AppStrings.t('إظهار', 'Show', 'Afficher'),
                  color: s.isActive ? _cs.onSurfaceVariant : _cs.primary,
                  onTap: () => _toggle(s),
                ),
              ),
              _divider(),
              Expanded(
                child: _action(
                  icon: Icons.edit_rounded,
                  label: AppStrings.t('تعديل', 'Edit', 'Modifier'),
                  color: _cs.primary,
                  onTap: () => _openEditor(s),
                ),
              ),
              _divider(),
              Expanded(
                child: _action(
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

  // ============================================================
  // Helpers
  // ============================================================
  Widget _metaChip({
    required IconData icon,
    required String label,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: .10),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: color.withValues(alpha: .25)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 11, color: color),
          const SizedBox(width: 4),
          Flexible(child: Text(
            label, maxLines: 1, overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 10.5,
              fontWeight: FontWeight.w700,
              color: color,
            ),
          )),
        ],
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
    height: 36,
    color: _cs.outlineVariant.withValues(alpha: .5),
  );

  List<String> _extractImages(RepairServiceModel s) {
    final list = <String>[];
    if (s.hasImage) list.add(s.imageUrl!);
    list.addAll(s.media.where((m) => m.isImage).map((m) => m.fileUrl));
    return list;
  }
}
