import 'dart:convert';
import 'package:flutter/material.dart';
import '../core/app_strings.dart';
import '../core/app_locale.dart';
import '../services/admin_service.dart';
import '../theme/app_colors.dart';
import '../theme/app_radius.dart';
import '../theme/app_shadows.dart';
import 'admin_order_details_screen.dart';
import 'user_profile_view_screen.dart';

import 'package:test_flutter/widgets/common/safe_row.dart';
class AdminOrdersScreen extends StatefulWidget {
  const AdminOrdersScreen({super.key});
  @override
  State<AdminOrdersScreen> createState() => _AdminOrdersScreenState();
}

class _AdminOrdersScreenState extends State<AdminOrdersScreen> {
  static const _pageSize = 25;
  final _search = TextEditingController();
  final _scroll = ScrollController();
  final _items = <Map<String, dynamic>>[];
  final _selected = <String>{};

  String _scope = 'current';
  String _type = 'all';
  String _status = 'all';
  bool _loading = true;
  bool _loadingMore = false;
  bool _hasMore = false;
  int _total = 0;
  String? _error;
  bool _bulkBusy = false;

  @override
  void initState() {
    super.initState();
    _scroll.addListener(_onScroll);
    _load(reset: true);
  }

  @override
  void dispose() {
    _search.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (_scroll.hasClients &&
        _scroll.position.pixels >= _scroll.position.maxScrollExtent - 500) {
      _loadMore();
    }
  }

  // ============================================================
  // Load
  // ============================================================
  Future<void> _load({bool reset = false}) async {
    if (_loadingMore) return;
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
          limit: _pageSize,
          offset: 0,
        );
        var list = result.items;

        if (_type != 'all') {
          list = list.where((o) {
            final t = o['_kind'] == 'repair'
                ? 'repair'
                : (o['order_type']?.toString() ?? 'product');
            return t == _type;
          }).toList();
        }

        final q = _search.text.trim().toLowerCase();
        if (q.isNotEmpty) {
          list = list.where((o) {
            final name = '${o['user_name'] ?? ''}'.toLowerCase();
            final code = '${o['order_code'] ?? ''}'.toLowerCase();
            final items = '${o['items'] ?? ''}'.toLowerCase();
            return name.contains(q) || code.contains(q) || items.contains(q);
          }).toList();
        }

        if (!mounted) return;
        setState(() {
          _items.addAll(list);
          _total = list.length;
          _hasMore = false;
          _loading = false;
        });
        return;
      }

      if (_type == 'payment') {
        final payments = await AdminService.fetchPayments(
          status: _status == 'all' ? null : _status,
          limit: 200,
          offset: 0,
        );
        var list = payments;
        final q = _search.text.trim().toLowerCase();
        if (q.isNotEmpty) {
          list = list.where((p) {
            return '${p['user_name'] ?? ''} ${p['purpose'] ?? ''} ${p['status'] ?? ''}'
                .toLowerCase()
                .contains(q);
          }).toList();
        }
        if (!mounted) return;
        setState(() {
          _items.addAll(list);
          _total = list.length;
          _hasMore = false;
          _loading = false;
        });
        return;
      }

      final result = await AdminService.fetchOrdersPaged(
        type: _type,
        status: _status,
        search: _search.text,
        scope: _scope,
        limit: _pageSize,
        offset: 0,
      );
      if (!mounted) return;
      setState(() {
        _items.addAll(result.items);
        _total = result.total;
        _hasMore = result.hasMore;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = AppStrings.t(
          'تعذّر تحميل الطلبات',
          'Could not load orders',
          'Impossible de charger les commandes',
        );
      });
    }
  }

  Future<void> _loadMore() async {
    if (_loading || _loadingMore || !_hasMore) return;
    if (_scope == 'user_deleted' || _type == 'payment') return;

    setState(() => _loadingMore = true);

    final result = await AdminService.fetchOrdersPaged(
      type: _type,
      status: _status,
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
  String _key(Map<String, dynamic> x) => '${x['_kind'] ?? 'order'}:${x['id']}';

  double _num(dynamic v) =>
      v is num ? v.toDouble() : double.tryParse('$v') ?? 0;

  DateTime _date(dynamic v) {
    try {
      return DateTime.parse('$v'.replaceFirst(' ', 'T'));
    } catch (_) {
      return DateTime(2000);
    }
  }

  bool _isUserDeleted(Map<String, dynamic> o) {
    final v = o['deleted_by_user'];
    return v == 1 || v == true;
  }

  bool _isArchived(Map<String, dynamic> o) {
    final v = o['is_archived'];
    return v == 1 || v == true;
  }

  bool _isCancelled(Map<String, dynamic> o) {
    return o['status']?.toString() == 'cancelled';
  }

  // ============================================================
  // Theme-aware colors
  // ============================================================
  bool _isDark(BuildContext c) => Theme.of(c).brightness == Brightness.dark;

  Color _surface(BuildContext c) => Theme.of(c).colorScheme.surface;

  Color _surfaceAlt(BuildContext c) =>
      Theme.of(c).colorScheme.surfaceContainerHighest;

  Color _textPrimary(BuildContext c) => Theme.of(c).colorScheme.onSurface;

  Color _textSecondary(BuildContext c) =>
      Theme.of(c).colorScheme.onSurfaceVariant;

  Color _textHint(BuildContext c) =>
      Theme.of(c).colorScheme.onSurfaceVariant.withValues(alpha: .55);

  Color _border(BuildContext c) =>
      Theme.of(c).colorScheme.outlineVariant.withValues(alpha: .35);

  // ============================================================
  // Filters
  // ============================================================
  Future<void> _changeFilters({
    String? scope,
    String? type,
    String? status,
  }) async {
    setState(() {
      if (scope != null) _scope = scope;
      if (type != null) _type = type;
      if (status != null) _status = status;
      _selected.clear();
    });
    await _load(reset: true);
  }

  Future<void> _searchNow() => _load(reset: true);

  Future<void> _open(Map<String, dynamic> item) async {
    if (item['_kind'] == 'payment' || _type == 'payment') return;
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

  // ============================================================
  // Labels
  // ============================================================
  String _itemType(Map<String, dynamic> o) => o['_kind'] == 'repair'
      ? 'repair'
      : (o['order_type']?.toString() ?? 'product');

  String _typeLabel(String type) {
    switch (type) {
      case 'product':
        return AppStrings.t('متجر', 'Store', 'Boutique');
      case 'flexy':
        return AppStrings.t('فليكسي', 'Flexy', 'Flexy');
      case 'delivery':
        return AppStrings.t('توصيل', 'Delivery', 'Livraison');
      case 'installment':
        return AppStrings.t('تقسيط', 'Installment', 'Échelonné');
      case 'repair':
        return AppStrings.t('صيانة', 'Repair', 'Réparation');
      case 'payment':
        return AppStrings.t('دفع', 'Payment', 'Paiement');
      default:
        return AppStrings.t('طلب', 'Order', 'Commande');
    }
  }

  IconData _typeIcon(String type) {
    switch (type) {
      case 'product':
        return Icons.shopping_bag_rounded;
      case 'flexy':
        return Icons.phone_android_rounded;
      case 'delivery':
        return Icons.local_shipping_rounded;
      case 'installment':
        return Icons.account_balance_wallet_rounded;
      case 'repair':
        return Icons.build_circle_rounded;
      case 'payment':
        return Icons.payments_rounded;
      default:
        return Icons.receipt_long_rounded;
    }
  }

  Color _typeColor(String type, BuildContext c) {
    final isDark = _isDark(c);
    switch (type) {
      case 'product':
        return isDark ? const Color(0xFFFF8A8A) : AppColors.store;
      case 'flexy':
        return isDark ? const Color(0xFF6CD3EC) : AppColors.flexy;
      case 'delivery':
        return isDark ? const Color(0xFF4DD0C1) : const Color(0xFF26A69A);
      case 'installment':
        return isDark ? const Color(0xFFC58AE0) : const Color(0xFF9C5AC5);
      case 'repair':
        return isDark ? const Color(0xFF72DED4) : AppColors.repair;
      case 'payment':
        return isDark ? const Color(0xFFB39DDB) : const Color(0xFF7E57C2);
      default:
        return Theme.of(c).colorScheme.primary;
    }
  }

  String _statusLabel(String s) {
    switch (s) {
      case 'pending':
        return AppStrings.t('قيد الانتظار', 'Pending', 'En attente');
      case 'confirmed':
        return AppStrings.t('مؤكد', 'Confirmed', 'Confirmée');
      case 'processing':
        return AppStrings.t('قيد المعالجة', 'Processing', 'En traitement');
      case 'delivered':
        return AppStrings.t('تم التسليم', 'Delivered', 'Livrée');
      case 'cancelled':
        return AppStrings.t('ملغي', 'Cancelled', 'Annulée');
      case 'in_progress':
        return AppStrings.t('قيد التنفيذ', 'In progress', 'En cours');
      case 'completed':
        return AppStrings.t('مكتمل', 'Completed', 'Terminée');
      case 'rejected':
        return AppStrings.t('مرفوض', 'Rejected', 'Rejetée');
      default:
        return s;
    }
  }

  Color _statusColor(String s, BuildContext c) {
    final isDark = _isDark(c);
    switch (s) {
      case 'pending':
        return isDark ? const Color(0xFFFFB74D) : AppColors.pending;
      case 'confirmed':
        return isDark ? const Color(0xFF64B5F6) : AppColors.confirmed;
      case 'processing':
      case 'in_progress':
        return isDark ? const Color(0xFFBA68C8) : AppColors.processing;
      case 'delivered':
      case 'completed':
        return isDark ? const Color(0xFF81C784) : AppColors.delivered;
      case 'cancelled':
        return isDark ? const Color(0xFFEF9A9A) : AppColors.cancelled;
      case 'rejected':
        return isDark ? const Color(0xFFEF9A9A) : AppColors.error;
      default:
        return _textSecondary(c);
    }
  }

  int _attachmentsCount(Map<String, dynamic> o) {
    final a = o['attachments'];
    if (a is List) return a.length;
    final m = o['media'];
    if (m is List) return m.length;
    try {
      final x = jsonDecode('${o['attachments_json'] ?? ''}');
      return x is List ? x.length : 0;
    } catch (_) {
      return 0;
    }
  }

  // ============================================================
  // Actions
  // ============================================================
  Future<void> _archiveOne(Map<String, dynamic> item) async {
    final id = item['id'];
    if (id is! int) return;
    final ok = await _confirm(
      AppStrings.t('أرشفة الطلب', 'Archive order', 'Archiver la commande'),
      AppStrings.t(
        'سيُنقل الطلب إلى الأرشيف.',
        'The order will be moved to archive.',
        'La commande sera archivée.',
      ),
      confirmText: AppStrings.t('أرشفة', 'Archive', 'Archiver'),
      confirmColor: AppColors.warning,
    );
    if (!ok) return;
    final res = _itemType(item) == 'repair'
        ? await AdminService.archiveRepairRequest(id)
        : await AdminService.archiveOrder(id);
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
        'The order will return to current list.',
        'La commande reviendra à la liste actuelle.',
      ),
      confirmText: AppStrings.t('إلغاء', 'Unarchive', 'Désarchiver'),
      confirmColor: AppColors.info,
    );
    if (!ok) return;
    final res = _itemType(item) == 'repair'
        ? await AdminService.unarchiveRepairRequest(id)
        : await AdminService.unarchiveOrder(id);
    if (!mounted) return;
    _snack(res['message']?.toString() ?? '');
    if (res['success'] == true) _load(reset: true);
  }

  Future<void> _restoreUserDeleted(Map<String, dynamic> item) async {
    final id = item['id'];
    if (id is! int) return;
    final ok = await _confirm(
      AppStrings.t('استعادة الطلب', 'Restore order', 'Restaurer'),
      AppStrings.t(
        'سيُستعاد الطلب ويظهر في قائمة المستخدم.',
        'The order will be restored to the user\'s list.',
        'La commande sera restaurée.',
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
        'The order will be permanently deleted. Cannot be undone!',
        'La commande sera supprimée définitivement. Action irréversible !',
      ),
      confirmText: AppStrings.t('حذف', 'Delete', 'Supprimer'),
      confirmColor: AppColors.error,
    );
    if (!ok) return;
    final res = _itemType(item) == 'repair'
        ? await AdminService.deleteRepairRequest(id)
        : await AdminService.deleteOrder(id);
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
        .where(
          (e) =>
              _selected.contains(_key(e)) &&
              e['_kind'] != 'repair' &&
              _itemType(e) != 'payment',
        )
        .map((e) => e['id'])
        .whereType<int>()
        .toList();
    if (ids.isEmpty) {
      _snack(
        AppStrings.t(
          'لا يمكن أرشفة طلبات الصيانة بشكل جماعي',
          'Cannot bulk-archive repair requests',
          'Impossible d\'archiver en masse les réparations',
        ),
      );
      return;
    }
    final ok = await _confirm(
      AppStrings.t(
        'أرشفة ${ids.length} طلب',
        'Archive ${ids.length} orders',
        'Archiver ${ids.length} commandes',
      ),
      AppStrings.t(
        'سيتم نقلهم إلى الأرشيف.',
        'They will be moved to archive.',
        'Ils seront archivés.',
      ),
      confirmText: AppStrings.t('أرشفة', 'Archive', 'Archiver'),
      confirmColor: AppColors.warning,
    );
    if (!ok) return;
    setState(() => _bulkBusy = true);
    int successCount = 0;
    for (final id in ids) {
      final res = await AdminService.archiveOrder(id);
      if (res['success'] == true) successCount++;
    }
    if (!mounted) return;
    setState(() => _bulkBusy = false);
    _snack(
      AppStrings.t(
        'تم أرشفة $successCount من ${ids.length}',
        'Archived $successCount of ${ids.length}',
        '$successCount sur ${ids.length} archivés',
      ),
    );
    _load(reset: true);
  }

  Future<void> _deleteSelected() async {
    if (_selected.isEmpty) return;
    final orderIds = _items
        .where(
          (e) =>
              _selected.contains(_key(e)) &&
              e['_kind'] != 'repair' &&
              _itemType(e) != 'payment',
        )
        .map((e) => e['id'])
        .whereType<int>()
        .toList();
    final repairIds = _items
        .where((e) => _selected.contains(_key(e)) && e['_kind'] == 'repair')
        .map((e) => e['id'])
        .whereType<int>()
        .toList();
    if (orderIds.isEmpty && repairIds.isEmpty) {
      _snack(
        AppStrings.t(
          'لا يمكن حذف طلبات الدفع',
          'Cannot delete payment requests',
          'Impossible de supprimer les paiements',
        ),
      );
      return;
    }
    final totalCount = orderIds.length + repairIds.length;
    final ok = await _confirm(
      AppStrings.t(
        'حذف نهائي ($totalCount)',
        'Delete permanently ($totalCount)',
        'Supprimer définitivement ($totalCount)',
      ),
      AppStrings.t(
        'سيتم حذفهم نهائياً. لا يمكن التراجع!',
        'They will be permanently deleted. Cannot be undone!',
        'Suppression définitive. Action irréversible !',
      ),
      confirmText: AppStrings.t('حذف', 'Delete', 'Supprimer'),
      confirmColor: AppColors.error,
    );
    if (!ok) return;
    setState(() => _bulkBusy = true);
    int successCount = 0;
    if (orderIds.isNotEmpty) {
      final res = await AdminService.bulkDeleteOrders(orderIds);
      if (res['success'] == true) {
        successCount += (res['deleted'] as int?) ?? 0;
      }
    }
    for (final id in repairIds) {
      final res = await AdminService.deleteRepairRequest(id);
      if (res['success'] == true) successCount++;
    }
    if (!mounted) return;
    setState(() => _bulkBusy = false);
    _snack(
      AppStrings.t(
        'تم حذف $successCount من $totalCount',
        'Deleted $successCount of $totalCount',
        '$successCount sur $totalCount supprimés',
      ),
    );
    _load(reset: true);
  }

  // ============================================================
  // Filter Sheet
  // ============================================================
  void _showFilterSheet() {
    final cs = Theme.of(context).colorScheme;
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => StatefulBuilder(
        builder: (context, setSheet) => Container(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
          decoration: BoxDecoration(
            color: cs.surface,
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
                        color: cs.outlineVariant,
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
                          color: cs.primary.withValues(alpha: .12),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Icon(
                          Icons.filter_alt_rounded,
                          color: cs.primary,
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
                                'Filter orders',
                                'Filtrer les commandes',
                              ),
                              style: TextStyle(
                                fontSize: 17,
                                fontWeight: FontWeight.w900,
                                color: cs.onSurface,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              AppStrings.t(
                                'اختر النوع والحالة',
                                'Choose type and status',
                                'Choisissez le type et le statut',
                              ),
                              style: TextStyle(
                                color: cs.onSurfaceVariant,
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
                    context,
                    AppStrings.t('نوع الطلب', 'Order type', 'Type'),
                    Icons.category_rounded,
                    _type,
                    {
                      'all': AppStrings.t('الكل', 'All', 'Tous'),
                      'product': AppStrings.t('متجر', 'Store', 'Boutique'),
                      'flexy': AppStrings.t('فليكسي', 'Flexy', 'Flexy'),
                      'delivery': AppStrings.t(
                        'توصيل',
                        'Delivery',
                        'Livraison',
                      ),
                      'installment': AppStrings.t(
                        'تقسيط',
                        'Installment',
                        'Échelonné',
                      ),
                      'repair': AppStrings.t('صيانة', 'Repair', 'Réparation'),
                      'payment': AppStrings.t('دفع', 'Payment', 'Paiement'),
                    },
                    (v) => setSheet(() => _type = v),
                  ),
                  const SizedBox(height: 16),
                  if (_scope != 'cancelled' && _type != 'payment')
                    _filterSection(
                      context,
                      AppStrings.t('حالة الطلب', 'Order status', 'Statut'),
                      Icons.timeline_rounded,
                      _status,
                      {
                        'all': AppStrings.t(
                          'كل الحالات',
                          'All statuses',
                          'Tous les statuts',
                        ),
                        'pending': AppStrings.t(
                          'قيد الانتظار',
                          'Pending',
                          'En attente',
                        ),
                        'confirmed': AppStrings.t(
                          'مؤكد',
                          'Confirmed',
                          'Confirmée',
                        ),
                        'processing': AppStrings.t(
                          'قيد المعالجة',
                          'Processing',
                          'En traitement',
                        ),
                        'delivered': AppStrings.t(
                          'تم التسليم',
                          'Delivered',
                          'Livrée',
                        ),
                      },
                      (v) => setSheet(() => _status = v),
                    ),
                  const SizedBox(height: 24),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () {
                            setSheet(() {
                              _type = 'all';
                              _status = 'all';
                            });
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
                            _changeFilters(
                              scope: _scope,
                              type: _type,
                              status: _status,
                            );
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
    BuildContext context,
    String title,
    IconData icon,
    String value,
    Map<String, String> options,
    ValueChanged<String> onChanged,
  ) {
    final cs = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SafeRow(
          children: [
            Icon(icon, size: 15, color: cs.onSurfaceVariant),
            const SizedBox(width: 6),
            Text(
              title,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w800,
                color: cs.onSurfaceVariant,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Container(
          decoration: BoxDecoration(
            color: cs.surfaceContainerHighest,
            borderRadius: BorderRadius.circular(AppRadius.md),
            border: Border.all(color: cs.outlineVariant),
          ),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<String>(
              value: value,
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
    final canBulk = hasSelection && !_bulkBusy && _type != 'payment';
    final cs = Theme.of(context).colorScheme;

    return Directionality(
      textDirection: AppLocaleController.instance.direction,
      child: Scaffold(
        backgroundColor: cs.surface,
        appBar: AppBar(
          leading: const BackButton(),
          title: Text(_scopeTitle(_scope)),
          backgroundColor: cs.surface,
          foregroundColor: cs.onSurface,
          surfaceTintColor: Colors.transparent,
          elevation: 0,
          iconTheme: IconThemeData(color: cs.onSurface),
          bottom: PreferredSize(
            preferredSize: const Size.fromHeight(1),
            child: Container(
              height: 1,
              color: cs.outlineVariant.withValues(alpha: .4),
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
                  tooltip: AppStrings.t(
                    'أرشفة المحدد',
                    'Archive selected',
                    'Archiver la sélection',
                  ),
                  onPressed: _archiveSelected,
                  icon: const Icon(Icons.archive_rounded),
                ),
              if (canBulk)
                IconButton(
                  tooltip: AppStrings.t(
                    'حذف المحدد',
                    'Delete selected',
                    'Supprimer la sélection',
                  ),
                  onPressed: _deleteSelected,
                  icon: Icon(Icons.delete_forever_rounded, color: cs.error),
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
        return AppStrings.t('الأرشيف', 'Archive', 'Archive');
      case 'user_deleted':
        return AppStrings.t('المحذوفة', 'Deleted by user', 'Supprimées');
      case 'cancelled':
        return AppStrings.t('الملغاة', 'Cancelled', 'Annulées');
      default:
        return AppStrings.t(
          'الطلبات الحالية',
          'Current orders',
          'Commandes actuelles',
        );
    }
  }

  // ============================================================
  // Header
  // ============================================================
  Widget _header(bool hasSelection) {
    final cs = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 10),
      color: cs.surface,
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _search,
                  onSubmitted: (_) => _searchNow(),
                  textInputAction: TextInputAction.search,
                  decoration: InputDecoration(
                    hintText: AppStrings.t(
                      'ابحث باسم العميل أو رقم الطلب',
                      'Search by customer or order code',
                      'Rechercher par client ou n° de commande',
                    ),
                    prefixIcon: const Icon(Icons.search_rounded),
                    suffixIcon: _search.text.isEmpty
                        ? null
                        : IconButton(
                            onPressed: () {
                              _search.clear();
                              _searchNow();
                            },
                            icon: const Icon(Icons.clear_rounded),
                          ),
                    filled: true,
                    fillColor: cs.surfaceContainerHighest,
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
                  cs.primary,
                ),
                const SizedBox(width: 6),
                _scopeChip(
                  AppStrings.t('الأرشيف', 'Archive', 'Archive'),
                  'archived',
                  cs.tertiary,
                ),
                const SizedBox(width: 6),
                _scopeChip(
                  AppStrings.t('المحذوفة', 'Deleted', 'Supprimées'),
                  'user_deleted',
                  cs.error,
                ),
                const SizedBox(width: 6),
                _scopeChip(
                  AppStrings.t('الملغاة', 'Cancelled', 'Annulées'),
                  'cancelled',
                  cs.outline,
                ),
                const SizedBox(width: 10),
                if (hasSelection)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: cs.primary.withValues(alpha: .15),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: SafeRow(
                      children: [
                        Icon(
                          Icons.check_circle_rounded,
                          size: 13,
                          color: cs.primary,
                        ),
                        const SizedBox(width: 5),
                        Text(
                          AppStrings.t(
                            '${_selected.length} محددة',
                            '${_selected.length} selected',
                            '${_selected.length} sélectionnés',
                          ),
                          style: TextStyle(
                            color: cs.primary,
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
                            color: cs.primary,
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
                      color: cs.surfaceContainerHighest,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      AppStrings.t(
                        '$_total نتيجة',
                        '$_total results',
                        '$_total résultats',
                      ),
                      style: TextStyle(
                        color: cs.onSurfaceVariant,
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
  }

  Widget _scopeChip(String label, String value, Color color) {
    final cs = Theme.of(context).colorScheme;
    final isSelected = _scope == value;
    return ChoiceChip(
      label: Text(
        label,
        style: TextStyle(
          fontSize: 11.5,
          fontWeight: FontWeight.w800,
          color: isSelected ? color : cs.onSurfaceVariant,
        ),
      ),
      selected: isSelected,
      onSelected: (_) => _changeFilters(scope: value),
      selectedColor: color.withValues(alpha: .14),
      backgroundColor: cs.surfaceContainerHighest,
      showCheckmark: false,
      padding: const EdgeInsets.symmetric(horizontal: 8),
      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
      side: BorderSide(
        color: isSelected ? color.withValues(alpha: .4) : cs.outlineVariant,
      ),
    );
  }

  // ============================================================
  // List
  // ============================================================
  Widget _buildList() {
    final cs = Theme.of(context).colorScheme;

    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }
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
              color: cs.onSurfaceVariant.withValues(alpha: .4),
            ),
            const SizedBox(height: 14),
            Center(
              child: Text(
                _emptyMessage(_scope),
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  color: cs.onSurfaceVariant,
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
        padding: const EdgeInsets.fromLTRB(12, 12, 12, 110),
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
        return Icons.inbox_outlined;
    }
  }

  String _emptyMessage(String scope) {
    switch (scope) {
      case 'archived':
        return AppStrings.t('الأرشيف فارغ', 'Archive is empty', 'Archive vide');
      case 'user_deleted':
        return AppStrings.t(
          'لا توجد طلبات محذوفة',
          'No deleted orders',
          'Aucune commande supprimée',
        );
      case 'cancelled':
        return AppStrings.t(
          'لا توجد طلبات ملغاة',
          'No cancelled orders',
          'Aucune commande annulée',
        );
      default:
        return AppStrings.t(
          'لا توجد طلبات حالية',
          'No current orders',
          'Aucune commande actuelle',
        );
    }
  }

  // ============================================================
  // Card
  // ============================================================
  Widget _card(Map<String, dynamic> o) {
    final cs = Theme.of(context).colorScheme;
    final type = _itemType(o);
    final status = o['status']?.toString() ?? 'pending';
    final color = _typeColor(type, context);
    final attachments = _attachmentsCount(o);
    final selected = _selected.contains(_key(o));
    final isUserDeleted = _isUserDeleted(o);
    final isArchived = _isArchived(o);
    final isCancelled = _isCancelled(o);

    final canSelect = type != 'payment';

    final customer = (o['user_name_full'] ?? o['user_name'] ?? '').toString();
    final userAvatar = o['user_avatar']?.toString() ?? '';
    final userId = o['user_id'] is int ? o['user_id'] as int : 0;

    final title = type == 'repair'
        ? '${o['device_type'] ?? ''}'
              '${(o['device_model'] ?? '').toString().isNotEmpty ? ' • ${o['device_model']}' : ''}'
        : _summaryTitle(o);

    final amount = _num(o['total_price']);

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: cs.surface,
        borderRadius: BorderRadius.circular(20),
        border: selected
            ? Border.all(color: cs.primary, width: 2)
            : isUserDeleted
            ? Border.all(color: cs.error.withValues(alpha: .4), width: 1.2)
            : isCancelled
            ? Border.all(color: cs.outline.withValues(alpha: .6), width: 1.2)
            : isArchived
            ? Border.all(color: cs.tertiary.withValues(alpha: .4), width: 1.2)
            : Border.all(color: cs.outlineVariant.withValues(alpha: .5)),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onLongPress: !canSelect
            ? null
            : () {
                setState(() {
                  if (selected) {
                    _selected.remove(_key(o));
                  } else {
                    _selected.add(_key(o));
                  }
                });
              },
        onTap: () => _open(o),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // ═══ Row 1: Avatar + Customer + Status ═══
              Row(
                children: [
                  GestureDetector(
                    onTap: userId > 0 ? () => _openCustomerProfile(o) : null,
                    child: Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: color.withValues(alpha: .12),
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
                          ? Icon(_typeIcon(type), color: color, size: 20)
                          : null,
                    ),
                  ),
                  const SizedBox(width: 10),

                  Expanded(
                    child: GestureDetector(
                      onTap: userId > 0 ? () => _openCustomerProfile(o) : null,
                      behavior: HitTestBehavior.opaque,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          SafeRow(
                            children: [
                              Icon(_typeIcon(type), size: 12, color: color),
                              const SizedBox(width: 4),
                              Text(
                                _typeLabel(type),
                                style: TextStyle(
                                  color: color,
                                  fontWeight: FontWeight.w900,
                                  fontSize: 11.5,
                                ),
                              ),
                              if (selected) ...[
                                const SizedBox(width: 6),
                                Container(
                                  padding: const EdgeInsets.all(2),
                                  decoration: BoxDecoration(
                                    color: cs.primary,
                                    shape: BoxShape.circle,
                                  ),
                                  child: Icon(
                                    Icons.check_rounded,
                                    size: 10,
                                    color: cs.onPrimary,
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
                                    color: cs.onSurface,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 4),
                              if (userId > 0)
                                Icon(
                                  Icons.arrow_forward_ios_rounded,
                                  size: 10,
                                  color: cs.onSurfaceVariant,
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
                      color: _statusColor(
                        status,
                        context,
                      ).withValues(alpha: .12),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      _statusLabel(status),
                      style: TextStyle(
                        color: _statusColor(status, context),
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
                          'Supprimée par l\'utilisateur',
                        ),
                        cs.error,
                        Icons.person_off_rounded,
                      ),
                    if (isCancelled && !isUserDeleted)
                      _badge(
                        AppStrings.t('ملغي', 'Cancelled', 'Annulée'),
                        cs.outline,
                        Icons.cancel_rounded,
                      ),
                    if (isArchived)
                      _badge(
                        AppStrings.t('مؤرشف', 'Archived', 'Archivée'),
                        cs.tertiary,
                        Icons.inventory_2_rounded,
                      ),
                  ],
                ),
              ],

              const SizedBox(height: 12),
              Text(
                title.isEmpty ? '—' : title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 14,
                  color: cs.onSurface,
                ),
              ),

              const SizedBox(height: 8),
              SafeRow(
                children: [
                  if (amount > 0)
                    Text(
                      '${amount.toStringAsFixed(0)} DA',
                      style: TextStyle(
                        color: color,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  const Spacer(),
                  Text(
                    _ageLabel(o['created_at']),
                    style: TextStyle(color: cs.onSurfaceVariant, fontSize: 11),
                  ),
                  if (attachments > 0) ...[
                    const SizedBox(width: 10),
                    Icon(
                      Icons.attach_file_rounded,
                      size: 15,
                      color: cs.onSurfaceVariant,
                    ),
                    const SizedBox(width: 2),
                    Text(
                      '$attachments',
                      style: TextStyle(
                        color: cs.onSurfaceVariant,
                        fontSize: 11,
                      ),
                    ),
                  ],
                  const SizedBox(width: 8),
                  Icon(
                    Icons.chevron_left_rounded,
                    color: cs.onSurfaceVariant,
                    size: 20,
                  ),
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
                  color: cs.primary,
                  onTap: () => _unarchiveOne(o),
                )
              else if (isUserDeleted)
                _quickAction(
                  label: AppStrings.t('استعادة', 'Restore', 'Restaurer'),
                  icon: Icons.restore_rounded,
                  color: cs.primary,
                  onTap: () => _restoreUserDeleted(o),
                )
              else if (_scope == 'current' && type != 'payment')
                Row(
                  children: [
                    Expanded(
                      child: _quickAction(
                        label: AppStrings.t('أرشفة', 'Archive', 'Archiver'),
                        icon: Icons.archive_rounded,
                        color: cs.tertiary,
                        onTap: () => _archiveOne(o),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _quickAction(
                        label: AppStrings.t('حذف', 'Delete', 'Supprimer'),
                        icon: Icons.delete_forever_rounded,
                        color: cs.error,
                        onTap: () => _deleteOne(o),
                      ),
                    ),
                  ],
                )
              else if (_scope == 'cancelled' && type != 'payment')
                _quickAction(
                  label: AppStrings.t(
                    'حذف نهائي',
                    'Delete permanently',
                    'Supprimer',
                  ),
                  icon: Icons.delete_forever_rounded,
                  color: cs.error,
                  onTap: () => _deleteOne(o),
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
  String _summaryTitle(Map<String, dynamic> o) {
    final type = o['order_type']?.toString();
    if (type == 'installment') {
      final d = o['details'];
      if (d is Map && d['product_title'] != null) {
        return d['product_title'].toString();
      }
    }
    final raw = o['items']?.toString() ?? '';
    try {
      final x = jsonDecode(raw);
      if (x is List && x.isNotEmpty && x.first is Map) {
        return (x.first['name'] ?? '').toString();
      }
    } catch (_) {}
    return '';
  }

  String _ageLabel(dynamic raw) {
    final d = _date(raw);
    if (d.year == 2000) return '';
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
    return _formatDate(raw);
  }

  String _formatDate(dynamic raw) {
    final d = _date(raw);
    if (d.year == 2000) return '';
    return '${d.day}/${d.month}/${d.year} • '
        '${d.hour.toString().padLeft(2, '0')}:'
        '${d.minute.toString().padLeft(2, '0')}';
  }

  Future<bool> _confirm(
    String title,
    String message, {
    String confirmText = '',
    Color confirmColor = AppColors.primary,
  }) async {
    final cs = Theme.of(context).colorScheme;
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
