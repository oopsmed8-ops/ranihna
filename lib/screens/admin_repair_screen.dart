import 'package:flutter/material.dart';
import '../core/app_strings.dart';
import '../core/app_locale.dart';
import '../services/admin_service.dart';
import '../theme/app_colors.dart';
import '../theme/app_radius.dart';
import 'admin_order_details_screen.dart';
import 'user_profile_view_screen.dart';

import 'package:test_flutter/widgets/common/safe_row.dart';
class AdminRepairScreen extends StatefulWidget {
  const AdminRepairScreen({super.key});

  @override
  State<AdminRepairScreen> createState() => _AdminRepairScreenState();
}

class _AdminRepairScreenState extends State<AdminRepairScreen> {
  final _scroll = ScrollController();
  final _search = TextEditingController();
  final _items = <Map<String, dynamic>>[];
  final _selected = <String>{};

  String _scope = 'current'; // current | archived | user_deleted | cancelled
  String _statusFilter = 'all';

  bool _loading = true;
  bool _loadingMore = false;
  bool _hasMore = false;
  bool _bulkBusy = false;
  String? _error;

  static const _pageSize = 25;

  @override
  void initState() {
    super.initState();
    _scroll.addListener(_onScroll);
    _load(reset: true);
  }

  @override
  void dispose() {
    _scroll.dispose();
    _search.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (_scroll.hasClients &&
        _scroll.position.pixels >= _scroll.position.maxScrollExtent - 500) {
      _loadMore();
    }
  }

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

  Color get _repairColor =>
      _isDark ? const Color(0xFF72DED4) : AppColors.repair;

  // ============================================================
  // Load
  // ============================================================
  Future<void> _load({bool reset = false}) async {
    if (!reset && _loading) return;
    if (reset) {
      setState(() {
        _loading = true;
        _error = null;
        _items.clear();
        _selected.clear();
      });
    }

    try {
      if (_scope == 'user_deleted') {
        final result = await AdminService.fetchUserDeletedOrders(
          limit: 100,
          offset: 0,
        );
        var list = result.items.where((o) => o['_kind'] == 'repair').toList();

        if (_statusFilter != 'all') {
          list = list
              .where((r) => r['status']?.toString() == _statusFilter)
              .toList();
        }

        final q = _search.text.trim().toLowerCase();
        if (q.isNotEmpty) {
          list = list.where((r) {
            final name = '${r['user_name'] ?? ''}'.toLowerCase();
            final code = '${r['order_code'] ?? ''}'.toLowerCase();
            final device =
                '${r['device_type'] ?? ''} ${r['device_model'] ?? ''}'
                    .toLowerCase();
            return name.contains(q) || code.contains(q) || device.contains(q);
          }).toList();
        }

        if (!mounted) return;
        setState(() {
          _items.clear();
          _items.addAll(list);
          _hasMore = false;
          _loading = false;
        });
        return;
      }

      final result = await AdminService.fetchOrdersPaged(
        type: 'repair',
        status: _statusFilter,
        search: _search.text,
        scope: _scope,
        limit: _pageSize,
        offset: 0,
      );

      if (!mounted) return;
      setState(() {
        _items.clear();
        _items.addAll(result.items);
        _hasMore = result.hasMore;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = AppStrings.t(
          'تعذّر تحميل طلبات الصيانة',
          'Could not load repair requests',
          'Impossible de charger les réparations',
        );
      });
    }
  }

  Future<void> _loadMore() async {
    if (_loadingMore || !_hasMore || _loading) return;
    if (_scope == 'user_deleted') return;

    setState(() => _loadingMore = true);

    final result = await AdminService.fetchOrdersPaged(
      type: 'repair',
      status: _statusFilter,
      search: _search.text,
      scope: _scope,
      limit: _pageSize,
      offset: _items.length,
    );

    if (!mounted) return;

    final existing = _items.map(_key).toSet();
    setState(() {
      _items.addAll(result.items.where((e) => !existing.contains(_key(e))));
      _hasMore = result.hasMore;
      _loadingMore = false;
    });
  }

  // ============================================================
  // Helpers
  // ============================================================
  String _key(Map<String, dynamic> x) => 'repair:${x['id']}';

  bool _isArchived(Map<String, dynamic> r) {
    final v = r['is_archived'];
    return v == 1 || v == true;
  }

  bool _isUserDeleted(Map<String, dynamic> r) {
    final v = r['deleted_by_user'];
    return v == 1 || v == true;
  }

  bool _isCancelled(Map<String, dynamic> r) {
    return r['status']?.toString() == 'cancelled';
  }

  String _statusLabel(String s) {
    switch (s) {
      case 'pending':
        return AppStrings.t('قيد الانتظار', 'Pending', 'En attente');
      case 'in_progress':
        return AppStrings.t('قيد التنفيذ', 'In progress', 'En cours');
      case 'completed':
        return AppStrings.t('مكتمل', 'Completed', 'Terminée');
      case 'cancelled':
        return AppStrings.t('ملغي', 'Cancelled', 'Annulée');
      default:
        return s;
    }
  }

  Color _statusColor(String s) {
    switch (s) {
      case 'pending':
        return _isDark ? const Color(0xFFFFB74D) : AppColors.pending;
      case 'in_progress':
        return _isDark ? const Color(0xFFBA68C8) : AppColors.processing;
      case 'completed':
        return _isDark ? const Color(0xFF81C784) : AppColors.delivered;
      case 'cancelled':
        return _isDark ? const Color(0xFFEF9A9A) : AppColors.cancelled;
      default:
        return _textSecondary;
    }
  }

  IconData _statusIcon(String s) {
    switch (s) {
      case 'pending':
        return Icons.schedule_rounded;
      case 'in_progress':
        return Icons.build_rounded;
      case 'completed':
        return Icons.check_circle_rounded;
      case 'cancelled':
        return Icons.cancel_rounded;
      default:
        return Icons.info_outline_rounded;
    }
  }

  // ============================================================
  // Actions
  // ============================================================
  Future<void> _open(Map<String, dynamic> item) async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => AdminOrderDetailsScreen(order: item)),
    );
    if (mounted) _load(reset: true);
  }

  void _openCustomerProfile(Map<String, dynamic> item) {
    final uid = item['user_id'];
    if (uid is! int || uid <= 0) return;
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => UserProfileViewScreen(userId: uid)),
    );
  }

  Future<void> _archiveOne(Map<String, dynamic> item) async {
    final id = item['id'];
    if (id is! int) return;
    final ok = await _confirm(
      AppStrings.t('أرشفة الطلب', 'Archive', 'Archiver'),
      AppStrings.t(
        'سيُنقل الطلب إلى الأرشيف.',
        'The request will be moved to archive.',
        'La demande sera archivée.',
      ),
      confirmText: AppStrings.t('أرشفة', 'Archive', 'Archiver'),
      confirmColor: AppColors.warning,
    );
    if (!ok) return;
    final res = await AdminService.archiveRepairRequest(id);
    if (!mounted) return;
    _snack(res['message']?.toString() ?? '');
    if (res['success'] == true) _load(reset: true);
  }

  Future<void> _unarchiveOne(Map<String, dynamic> item) async {
    final id = item['id'];
    if (id is! int) return;
    final ok = await _confirm(
      AppStrings.t('إلغاء الأرشفة', 'Unarchive', 'Désarchiver'),
      AppStrings.t(
        'سيعود الطلب إلى القائمة الحالية.',
        'The request will return to current list.',
        'La demande reviendra à la liste.',
      ),
      confirmText: AppStrings.t('إلغاء', 'Unarchive', 'Désarchiver'),
      confirmColor: AppColors.info,
    );
    if (!ok) return;
    final res = await AdminService.unarchiveRepairRequest(id);
    if (!mounted) return;
    _snack(res['message']?.toString() ?? '');
    if (res['success'] == true) _load(reset: true);
  }

  Future<void> _restoreUserDeleted(Map<String, dynamic> item) async {
    final id = item['id'];
    if (id is! int) return;
    final ok = await _confirm(
      AppStrings.t('استعادة', 'Restore', 'Restaurer'),
      AppStrings.t(
        'سيُستعاد الطلب ويظهر في قائمة المستخدم.',
        'The request will be restored.',
        'La demande sera restaurée.',
      ),
      confirmText: AppStrings.t('استعادة', 'Restore', 'Restaurer'),
      confirmColor: AppColors.success,
    );
    if (!ok) return;
    final res = await AdminService.restoreUserDeletedOrder(id);
    if (!mounted) return;
    _snack(res['message']?.toString() ?? '');
    if (res['success'] == true) _load(reset: true);
  }

  Future<void> _deleteOne(Map<String, dynamic> item) async {
    final id = item['id'];
    if (id is! int) return;
    final ok = await _confirm(
      AppStrings.t('حذف نهائي', 'Delete permanently', 'Supprimer'),
      AppStrings.t(
        'سيُحذف الطلب نهائياً. لا يمكن التراجع!',
        'The request will be permanently deleted!',
        'La demande sera supprimée définitivement !',
      ),
      confirmText: AppStrings.t('حذف', 'Delete', 'Supprimer'),
      confirmColor: AppColors.error,
    );
    if (!ok) return;
    final res = await AdminService.deleteRepairRequest(id);
    if (!mounted) return;
    _snack(res['message']?.toString() ?? '');
    if (res['success'] == true) _load(reset: true);
  }

  Future<void> _updateStatus(Map<String, dynamic> r, String status) async {
    final id = r['id'];
    if (id is! int) return;
    final res = await AdminService.updateRepairStatus(id, status);
    if (!mounted) return;
    _snack(res['message']?.toString() ?? '');
    if (res['success'] == true) _load(reset: true);
  }

  // ============================================================
  // Bulk
  // ============================================================
  Future<void> _archiveSelected() async {
    if (_selected.isEmpty) return;
    final ids = _items
        .where((e) => _selected.contains(_key(e)))
        .map((e) => e['id'])
        .whereType<int>()
        .toList();
    if (ids.isEmpty) return;

    final ok = await _confirm(
      AppStrings.t(
        'أرشفة ${ids.length} طلب',
        'Archive ${ids.length}',
        'Archiver ${ids.length}',
      ),
      AppStrings.t(
        'سيتم نقلهم إلى الأرشيف.',
        'They will be archived.',
        'Ils seront archivés.',
      ),
      confirmText: AppStrings.t('أرشفة', 'Archive', 'Archiver'),
      confirmColor: AppColors.warning,
    );
    if (!ok) return;

    setState(() => _bulkBusy = true);
    int successCount = 0;
    for (final id in ids) {
      final res = await AdminService.archiveRepairRequest(id);
      if (res['success'] == true) successCount++;
    }
    if (!mounted) return;
    setState(() => _bulkBusy = false);
    _snack(
      AppStrings.t(
        'تم أرشفة $successCount من ${ids.length}',
        'Archived $successCount of ${ids.length}',
        '$successCount / ${ids.length}',
      ),
    );
    _load(reset: true);
  }

  Future<void> _deleteSelected() async {
    if (_selected.isEmpty) return;
    final ids = _items
        .where((e) => _selected.contains(_key(e)))
        .map((e) => e['id'])
        .whereType<int>()
        .toList();
    if (ids.isEmpty) return;

    final ok = await _confirm(
      AppStrings.t(
        'حذف نهائي (${ids.length})',
        'Delete permanently (${ids.length})',
        'Supprimer (${ids.length})',
      ),
      AppStrings.t(
        'سيتم حذفهم نهائياً. لا يمكن التراجع!',
        'Permanent deletion! Cannot be undone!',
        'Suppression définitive !',
      ),
      confirmText: AppStrings.t('حذف', 'Delete', 'Supprimer'),
      confirmColor: AppColors.error,
    );
    if (!ok) return;

    setState(() => _bulkBusy = true);
    int successCount = 0;
    for (final id in ids) {
      final res = await AdminService.deleteRepairRequest(id);
      if (res['success'] == true) successCount++;
    }
    if (!mounted) return;
    setState(() => _bulkBusy = false);
    _snack(
      AppStrings.t(
        'تم حذف $successCount من ${ids.length}',
        'Deleted $successCount of ${ids.length}',
        '$successCount / ${ids.length}',
      ),
    );
    _load(reset: true);
  }

  // ============================================================
  // Filter Sheet
  // ============================================================
  void _showFilterSheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => StatefulBuilder(
        builder: (context, setSheet) => Container(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
          decoration: BoxDecoration(
            color: _surface,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
          ),
          child: SafeArea(
            top: false,
            child: SingleChildScrollView(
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
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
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
                          Icons.filter_alt_rounded,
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
                              AppStrings.t(
                                'تصفية الطلبات',
                                'Filter requests',
                                'Filtrer les demandes',
                              ),
                              style: TextStyle(
                                fontSize: 17,
                                fontWeight: FontWeight.w900,
                                color: _textPrimary,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              AppStrings.t(
                                'اختر الحالة',
                                'Choose status',
                                'Choisissez le statut',
                              ),
                              style: TextStyle(
                                color: _textSecondary,
                                fontSize: 11.5,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 22),
                  _filterSection(
                    AppStrings.t('الحالة', 'Status', 'Statut'),
                    Icons.timeline_rounded,
                    _statusFilter,
                    {
                      'all': AppStrings.t('الكل', 'All', 'Tous'),
                      'pending': AppStrings.t(
                        'قيد الانتظار',
                        'Pending',
                        'En attente',
                      ),
                      'in_progress': AppStrings.t(
                        'قيد التنفيذ',
                        'In progress',
                        'En cours',
                      ),
                      'completed': AppStrings.t(
                        'مكتمل',
                        'Completed',
                        'Terminée',
                      ),
                      'cancelled': AppStrings.t('ملغي', 'Cancelled', 'Annulée'),
                    },
                    (v) => setSheet(() => _statusFilter = v),
                  ),
                  const SizedBox(height: 24),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () {
                            setSheet(() => _statusFilter = 'all');
                          },
                          icon: const Icon(Icons.refresh_rounded, size: 18),
                          label: Text(
                            AppStrings.t(
                              'إعادة تعيين',
                              'Reset',
                              'Réinitialiser',
                            ),
                          ),
                          style: OutlinedButton.styleFrom(
                            minimumSize: const Size.fromHeight(50),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(AppRadius.md),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        flex: 2,
                        child: ElevatedButton.icon(
                          onPressed: () {
                            Navigator.pop(context);
                            _load(reset: true);
                          },
                          icon: const Icon(Icons.done_rounded, size: 18),
                          label: Text(
                            AppStrings.t('تطبيق', 'Apply', 'Appliquer'),
                          ),
                          style: ElevatedButton.styleFrom(
                            minimumSize: const Size.fromHeight(50),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(AppRadius.md),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _filterSection(
    String title,
    IconData icon,
    String value,
    Map<String, String> options,
    ValueChanged<String> onChanged,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SafeRow(
          children: [
            Icon(icon, size: 15, color: _textSecondary),
            const SizedBox(width: 6),
            Text(
              title,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w800,
                color: _textSecondary,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Container(
          decoration: BoxDecoration(
            color: _surfaceAlt,
            borderRadius: BorderRadius.circular(AppRadius.md),
            border: Border.all(color: _cs.outlineVariant),
          ),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<String>(
              value: value,
              isExpanded: true,
              padding: const EdgeInsets.symmetric(horizontal: 14),
              borderRadius: BorderRadius.circular(AppRadius.md),
              dropdownColor: _surface,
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
                if (v != null) onChanged(v);
              },
            ),
          ),
        ),
      ],
    );
  }

  // ============================================================
  // Build
  // ============================================================
  @override
  Widget build(BuildContext context) {
    final hasSelection = _selected.isNotEmpty;
    final canBulk = hasSelection && !_bulkBusy;

    return Directionality(
      textDirection: AppLocaleController.instance.direction,
      child: Scaffold(
        backgroundColor: _surface,
        appBar: AppBar(
          leading: const BackButton(),
          title: Text(_scopeTitle(_scope)),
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
            if (_bulkBusy)
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 12),
                child: Center(
                  child: SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                ),
              )
            else ...[
              if (canBulk && _scope == 'current')
                IconButton(
                  tooltip: AppStrings.t('أرشفة المحدد', 'Archive', 'Archiver'),
                  onPressed: _archiveSelected,
                  icon: const Icon(Icons.archive_rounded),
                ),
              if (canBulk)
                IconButton(
                  tooltip: AppStrings.t('حذف', 'Delete', 'Supprimer'),
                  onPressed: _deleteSelected,
                  icon: Icon(Icons.delete_forever_rounded, color: _cs.error),
                ),
            ],
            IconButton(
              onPressed: _showFilterSheet,
              icon: const Icon(Icons.tune_rounded),
            ),
          ],
        ),
        body: Column(
          children: [
            _header(hasSelection),
            Expanded(child: _buildList()),
          ],
        ),
      ),
    );
  }

  String _scopeTitle(String scope) {
    switch (scope) {
      case 'archived':
        return AppStrings.t(
          'أرشيف الصيانة',
          'Repair archive',
          'Archive réparation',
        );
      case 'user_deleted':
        return AppStrings.t(
          'محذوفة من المستخدم',
          'Deleted by user',
          'Supprimées par le client',
        );
      case 'cancelled':
        return AppStrings.t(
          'طلبات ملغاة',
          'Cancelled requests',
          'Demandes annulées',
        );
      default:
        return AppStrings.t(
          'طلبات التصليح',
          'Repair requests',
          'Demandes de réparation',
        );
    }
  }

  // ============================================================
  // Header
  // ============================================================
  Widget _header(bool hasSelection) => Container(
    padding: const EdgeInsets.fromLTRB(14, 12, 14, 10),
    color: _surface,
    child: Column(
      children: [
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: _search,
                onSubmitted: (_) => _load(reset: true),
                textInputAction: TextInputAction.search,
                decoration: InputDecoration(
                  hintText: AppStrings.t(
                    'ابحث باسم العميل أو الجهاز',
                    'Search by customer or device',
                    'Rechercher par client ou appareil',
                  ),
                  prefixIcon: const Icon(Icons.search_rounded),
                  suffixIcon: _search.text.isEmpty
                      ? null
                      : IconButton(
                          onPressed: () {
                            _search.clear();
                            _load(reset: true);
                          },
                          icon: const Icon(Icons.clear_rounded),
                        ),
                  filled: true,
                  fillColor: _surfaceAlt,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: BorderSide.none,
                  ),
                ),
                onChanged: (_) => setState(() {}),
              ),
            ),
            const SizedBox(width: 8),
            IconButton.filled(
              onPressed: _showFilterSheet,
              icon: const Icon(Icons.filter_alt_rounded),
            ),
          ],
        ),
        const SizedBox(height: 10),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              _scopeChip(
                AppStrings.t('الحالية', 'Current', 'Actuelles'),
                'current',
                _cs.primary,
              ),
              const SizedBox(width: 6),
              _scopeChip(
                AppStrings.t('الأرشيف', 'Archive', 'Archive'),
                'archived',
                _cs.tertiary,
              ),
              const SizedBox(width: 6),
              _scopeChip(
                AppStrings.t('المحذوفة', 'Deleted', 'Supprimées'),
                'user_deleted',
                _cs.error,
              ),
              const SizedBox(width: 6),
              _scopeChip(
                AppStrings.t('الملغاة', 'Cancelled', 'Annulées'),
                'cancelled',
                _cs.outline,
              ),
              const SizedBox(width: 10),
              if (hasSelection)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: _cs.primary.withValues(alpha: .15),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: SafeRow(
                    children: [
                      Icon(
                        Icons.check_circle_rounded,
                        size: 13,
                        color: _cs.primary,
                      ),
                      const SizedBox(width: 5),
                      Text(
                        AppStrings.t(
                          '${_selected.length} محددة',
                          '${_selected.length} selected',
                          '${_selected.length} sélectionnées',
                        ),
                        style: TextStyle(
                          color: _cs.primary,
                          fontSize: 11.5,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(width: 5),
                      InkWell(
                        onTap: () => setState(() => _selected.clear()),
                        child: Icon(
                          Icons.close_rounded,
                          size: 15,
                          color: _cs.primary,
                        ),
                      ),
                    ],
                  ),
                )
              else
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: _surfaceAlt,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    AppStrings.t(
                      '${_items.length} طلب',
                      '${_items.length} requests',
                      '${_items.length} demandes',
                    ),
                    style: TextStyle(
                      color: _textSecondary,
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ],
    ),
  );

  Widget _scopeChip(String label, String value, Color color) {
    final isSelected = _scope == value;
    return ChoiceChip(
      label: Text(
        label,
        style: TextStyle(
          fontSize: 11.5,
          fontWeight: FontWeight.w800,
          color: isSelected ? color : _textSecondary,
        ),
      ),
      selected: isSelected,
      onSelected: (_) {
        setState(() => _scope = value);
        _load(reset: true);
      },
      selectedColor: color.withValues(alpha: .14),
      backgroundColor: _surfaceAlt,
      showCheckmark: false,
      padding: const EdgeInsets.symmetric(horizontal: 8),
      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
      side: BorderSide(
        color: isSelected ? color.withValues(alpha: .4) : _cs.outlineVariant,
      ),
    );
  }

  // ============================================================
  // List
  // ============================================================
  Widget _buildList() {
    if (_loading) return const Center(child: CircularProgressIndicator());

    if (_error != null) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(_error!),
            const SizedBox(height: 10),
            ElevatedButton(
              onPressed: () => _load(reset: true),
              child: Text(AppStrings.t('إعادة المحاولة', 'Retry', 'Réessayer')),
            ),
          ],
        ),
      );
    }

    if (_items.isEmpty) {
      return RefreshIndicator(
        onRefresh: () => _load(reset: true),
        child: ListView(
          children: [
            const SizedBox(height: 100),
            Icon(
              _emptyIcon(_scope),
              size: 58,
              color: _textHint.withValues(alpha: .6),
            ),
            const SizedBox(height: 14),
            Center(
              child: Text(
                _emptyMessage(_scope),
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  color: _textSecondary,
                  fontSize: 14,
                ),
              ),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: () => _load(reset: true),
      child: ListView.builder(
        controller: _scroll,
        padding: const EdgeInsets.fromLTRB(12, 12, 12, 100),
        itemCount: _items.length + (_loadingMore ? 1 : 0),
        itemBuilder: (context, i) {
          if (i >= _items.length) {
            return const Padding(
              padding: EdgeInsets.all(18),
              child: Center(child: CircularProgressIndicator()),
            );
          }
          return _card(_items[i]);
        },
      ),
    );
  }

  IconData _emptyIcon(String scope) {
    switch (scope) {
      case 'archived':
        return Icons.inventory_2_outlined;
      case 'user_deleted':
        return Icons.delete_outline_rounded;
      case 'cancelled':
        return Icons.cancel_outlined;
      default:
        return Icons.build_outlined;
    }
  }

  String _emptyMessage(String scope) {
    switch (scope) {
      case 'archived':
        return AppStrings.t('الأرشيف فارغ', 'Archive is empty', 'Archive vide');
      case 'user_deleted':
        return AppStrings.t(
          'لا توجد طلبات محذوفة',
          'No deleted requests',
          'Aucune demande supprimée',
        );
      case 'cancelled':
        return AppStrings.t(
          'لا توجد طلبات ملغاة',
          'No cancelled requests',
          'Aucune demande annulée',
        );
      default:
        return AppStrings.t(
          'لا توجد طلبات صيانة',
          'No repair requests',
          'Aucune demande de réparation',
        );
    }
  }

  // ============================================================
  // Card
  // ============================================================
  Widget _card(Map<String, dynamic> r) {
    final status = r['status']?.toString() ?? 'pending';
    final isArchived = _isArchived(r);
    final isUserDeleted = _isUserDeleted(r);
    final isCancelled = _isCancelled(r);
    final selected = _selected.contains(_key(r));

    final customer = (r['user_name_full'] ?? r['user_name'] ?? '').toString();
    final userAvatar = r['user_avatar']?.toString() ?? '';
    final userId = r['user_id'] is int ? r['user_id'] as int : 0;

    final device = r['device_type']?.toString() ?? '';
    final model = r['device_model']?.toString() ?? '';
    final issue = r['issue_description']?.toString() ?? '';
    final mediaCount = r['media'] is List ? (r['media'] as List).length : 0;

    final statusColor = _statusColor(status);

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: _surface,
        borderRadius: BorderRadius.circular(20),
        border: selected
            ? Border.all(color: _cs.primary, width: 2)
            : isUserDeleted
            ? Border.all(color: _cs.error.withValues(alpha: .4), width: 1.2)
            : isCancelled
            ? Border.all(color: _cs.outline.withValues(alpha: .6), width: 1.2)
            : isArchived
            ? Border.all(color: _cs.tertiary.withValues(alpha: .4), width: 1.2)
            : Border.all(color: _cs.outlineVariant.withValues(alpha: .5)),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onLongPress: () {
          setState(() {
            if (selected) {
              _selected.remove(_key(r));
            } else {
              _selected.add(_key(r));
            }
          });
        },
        onTap: () => _open(r),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // ─── Row 1 ───
              Row(
                children: [
                  GestureDetector(
                    onTap: userId > 0 ? () => _openCustomerProfile(r) : null,
                    child: Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: _repairColor.withValues(alpha: .12),
                        shape: BoxShape.circle,
                        image: userAvatar.isNotEmpty
                            ? DecorationImage(
                                image: NetworkImage(userAvatar),
                                fit: BoxFit.cover,
                                onError: (_, __) {},
                              )
                            : null,
                      ),
                      child: userAvatar.isEmpty
                          ? Icon(
                              _statusIcon(status),
                              color: statusColor,
                              size: 22,
                            )
                          : null,
                    ),
                  ),
                  const SizedBox(width: 10),

                  Expanded(
                    child: GestureDetector(
                      onTap: userId > 0 ? () => _openCustomerProfile(r) : null,
                      behavior: HitTestBehavior.opaque,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          SafeRow(
                            children: [
                              Icon(
                                Icons.build_circle_rounded,
                                size: 12,
                                color: _repairColor,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                AppStrings.t(
                                  'طلب صيانة',
                                  'Repair',
                                  'Réparation',
                                ),
                                style: TextStyle(
                                  color: _repairColor,
                                  fontWeight: FontWeight.w900,
                                  fontSize: 11.5,
                                ),
                              ),
                              if (selected) ...[
                                const SizedBox(width: 6),
                                Container(
                                  padding: const EdgeInsets.all(2),
                                  decoration: BoxDecoration(
                                    color: _cs.primary,
                                    shape: BoxShape.circle,
                                  ),
                                  child: Icon(
                                    Icons.check_rounded,
                                    size: 10,
                                    color: _cs.onPrimary,
                                  ),
                                ),
                              ],
                            ],
                          ),
                          const SizedBox(height: 3),
                          Row(
                            children: [
                              Flexible(
                                child: Text(
                                  customer.isEmpty ? '—' : customer,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontWeight: FontWeight.w800,
                                    fontSize: 14,
                                    color: _textPrimary,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 4),
                              if (userId > 0)
                                Icon(
                                  Icons.arrow_forward_ios_rounded,
                                  size: 10,
                                  color: _textSecondary,
                                ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),

                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: statusColor.withValues(alpha: .12),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      _statusLabel(status),
                      style: TextStyle(
                        color: statusColor,
                        fontSize: 10.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ],
              ),

              if (isUserDeleted || isArchived || isCancelled) ...[
                const SizedBox(height: 10),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    if (isUserDeleted)
                      _badge(
                        AppStrings.t(
                          'حُذف بواسطة المستخدم',
                          'Deleted by user',
                          'Supprimée',
                        ),
                        _cs.error,
                        Icons.person_off_rounded,
                      ),
                    if (isCancelled && !isUserDeleted)
                      _badge(
                        AppStrings.t('ملغي', 'Cancelled', 'Annulée'),
                        _cs.outline,
                        Icons.cancel_rounded,
                      ),
                    if (isArchived)
                      _badge(
                        AppStrings.t('مؤرشف', 'Archived', 'Archivée'),
                        _cs.tertiary,
                        Icons.inventory_2_rounded,
                      ),
                  ],
                ),
              ],

              if (device.isNotEmpty || model.isNotEmpty) ...[
                const SizedBox(height: 10),
                Row(
                  children: [
                    Icon(
                      Icons.devices_rounded,
                      size: 14,
                      color: _textSecondary,
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        '$device${model.isNotEmpty ? ' • $model' : ''}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: _textPrimary,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
              ],

              if (issue.isNotEmpty) ...[
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: _surfaceAlt,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        Icons.description_outlined,
                        size: 14,
                        color: _textHint,
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          issue,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 12,
                            height: 1.4,
                            color: _textPrimary,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],

              const SizedBox(height: 10),
              Row(
                children: [
                  if (mediaCount > 0) ...[
                    Icon(Icons.attach_file_rounded, size: 14, color: _textHint),
                    const SizedBox(width: 3),
                    Text(
                      '$mediaCount',
                      style: TextStyle(
                        color: _textHint,
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(width: 10),
                  ],
                  Expanded(
                    child: Text(
                      _ageLabel(r['created_at']),
                      style: TextStyle(color: _textHint, fontSize: 11),
                    ),
                  ),
                  Icon(Icons.chevron_left_rounded, color: _textHint, size: 20),
                ],
              ),

              const SizedBox(height: 10),
              if (isArchived && !isUserDeleted)
                _quickAction(
                  label: AppStrings.t(
                    'إلغاء الأرشفة',
                    'Unarchive',
                    'Désarchiver',
                  ),
                  icon: Icons.unarchive_rounded,
                  color: _cs.primary,
                  onTap: () => _unarchiveOne(r),
                )
              else if (isUserDeleted)
                _quickAction(
                  label: AppStrings.t('استعادة', 'Restore', 'Restaurer'),
                  icon: Icons.restore_rounded,
                  color: _cs.primary,
                  onTap: () => _restoreUserDeleted(r),
                )
              else if (_scope == 'current') ...[
                Row(
                  children: [
                    Expanded(
                      child: _quickAction(
                        label: AppStrings.t('أرشفة', 'Archive', 'Archiver'),
                        icon: Icons.archive_rounded,
                        color: _cs.tertiary,
                        onTap: () => _archiveOne(r),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _quickAction(
                        label: AppStrings.t('الحالة', 'Status', 'Statut'),
                        icon: Icons.tune_rounded,
                        color: _repairColor,
                        onTap: () => _showStatusPicker(r),
                      ),
                    ),
                  ],
                ),
              ] else if (_scope == 'cancelled')
                _quickAction(
                  label: AppStrings.t('حذف نهائي', 'Delete', 'Supprimer'),
                  icon: Icons.delete_forever_rounded,
                  color: _cs.error,
                  onTap: () => _deleteOne(r),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _badge(String label, Color color, IconData icon) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
    decoration: BoxDecoration(
      color: color.withValues(alpha: .12),
      borderRadius: BorderRadius.circular(999),
      border: Border.all(color: color.withValues(alpha: .30)),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 12, color: color),
        const SizedBox(width: 4),
        Flexible(child: Text(
          label, maxLines: 1, overflow: TextOverflow.ellipsis,
          style: TextStyle(
            color: color,
            fontSize: 10.5,
            fontWeight: FontWeight.w800,
          ),
        )),
      ],
    ),
  );

  Widget _quickAction({
    required String label,
    required IconData icon,
    required Color color,
    required VoidCallback onTap,
  }) => SizedBox(
    width: double.infinity,
    child: OutlinedButton.icon(
      onPressed: onTap,
      icon: Icon(icon, size: 16),
      label: Text(
        label,
        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
      ),
      style: OutlinedButton.styleFrom(
        foregroundColor: color,
        side: BorderSide(color: color.withValues(alpha: .5)),
        padding: const EdgeInsets.symmetric(vertical: 8),
        minimumSize: Size.zero,
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    ),
  );

  // ============================================================
  // Status Picker
  // ============================================================
  void _showStatusPicker(Map<String, dynamic> r) {
    final current = r['status']?.toString() ?? 'pending';

    final statuses = [
      {
        'key': 'pending',
        'label': AppStrings.t('قيد الانتظار', 'Pending', 'En attente'),
        'icon': Icons.schedule_rounded,
        'color': _isDark ? const Color(0xFFFFB74D) : AppColors.pending,
      },
      {
        'key': 'in_progress',
        'label': AppStrings.t('قيد التنفيذ', 'In progress', 'En cours'),
        'icon': Icons.build_rounded,
        'color': _isDark ? const Color(0xFFBA68C8) : AppColors.processing,
      },
      {
        'key': 'completed',
        'label': AppStrings.t('مكتمل', 'Completed', 'Terminée'),
        'icon': Icons.check_circle_rounded,
        'color': _isDark ? const Color(0xFF81C784) : AppColors.delivered,
      },
      {
        'key': 'cancelled',
        'label': AppStrings.t('ملغي', 'Cancelled', 'Annulée'),
        'icon': Icons.cancel_rounded,
        'color': _isDark ? const Color(0xFFEF9A9A) : AppColors.cancelled,
      },
    ];

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => Container(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.7,
        ),
        decoration: BoxDecoration(
          color: _surface,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        ),
        child: SafeArea(
          top: false,
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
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
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                Row(
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: _repairColor.withValues(alpha: .12),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Icon(
                        Icons.timeline_rounded,
                        color: _repairColor,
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
                            AppStrings.t(
                              'تحديث الحالة',
                              'Update status',
                              'Mettre à jour',
                            ),
                            style: TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w900,
                              color: _textPrimary,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            AppStrings.t(
                              'اختر الحالة الجديدة',
                              'Choose the new status',
                              'Choisissez le nouveau statut',
                            ),
                            style: TextStyle(color: _textHint, fontSize: 11.5),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                ...statuses.map((s) {
                  final key = s['key'] as String;
                  final label = s['label'] as String;
                  final icon = s['icon'] as IconData;
                  final color = s['color'] as Color;
                  final isCurrent = key == current;

                  return Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Material(
                      color: isCurrent
                          ? color.withValues(alpha: .12)
                          : _surfaceAlt,
                      borderRadius: BorderRadius.circular(14),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(14),
                        onTap: isCurrent
                            ? null
                            : () {
                                Navigator.pop(context);
                                _updateStatus(r, key);
                              },
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 14,
                          ),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: isCurrent ? color : _border,
                              width: isCurrent ? 1.8 : 1,
                            ),
                          ),
                          child: Row(
                            children: [
                              Container(
                                width: 36,
                                height: 36,
                                decoration: BoxDecoration(
                                  color: color.withValues(alpha: .15),
                                  borderRadius: BorderRadius.circular(11),
                                ),
                                child: Icon(icon, color: color, size: 18),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Text(
                                  label,
                                  style: TextStyle(
                                    fontSize: 14.5,
                                    fontWeight: isCurrent
                                        ? FontWeight.w900
                                        : FontWeight.w600,
                                    color: isCurrent ? color : _textPrimary,
                                  ),
                                ),
                              ),
                              if (isCurrent)
                                Icon(
                                  Icons.check_circle_rounded,
                                  color: color,
                                  size: 22,
                                ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  );
                }),
                const SizedBox(height: 8),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ============================================================
  String _ageLabel(dynamic raw) {
    try {
      final d = DateTime.parse('$raw'.replaceFirst(' ', 'T'));
      final diff = DateTime.now().difference(d);
      if (diff.inMinutes < 60) {
        final m = diff.inMinutes.clamp(1, 59);
        return AppStrings.t('منذ $m د', '$m min ago', 'il y a $m min');
      }
      if (diff.inHours < 24) {
        return AppStrings.t(
          'منذ ${diff.inHours} س',
          '${diff.inHours}h ago',
          'il y a ${diff.inHours}h',
        );
      }
      if (diff.inDays < 30) {
        return AppStrings.t(
          'منذ ${diff.inDays} يوم',
          '${diff.inDays}d ago',
          'il y a ${diff.inDays}j',
        );
      }
      return '${d.day}/${d.month}/${d.year}';
    } catch (_) {
      return '';
    }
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
    if (!mounted || msg.isEmpty) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg), behavior: SnackBarBehavior.floating),
    );
  }
}
