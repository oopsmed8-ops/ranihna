import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../services/admin_service.dart';
import '../theme/app_colors.dart';
import '../theme/app_radius.dart';
import '../theme/app_text_styles.dart';
import '../widgets/common/app_empty.dart';
import '../widgets/common/app_error.dart';
import '../widgets/common/app_loader.dart';
import 'user_profile_view_screen.dart';

class AdminOrdersScreen extends StatefulWidget {
  const AdminOrdersScreen({super.key});

  @override
  State<AdminOrdersScreen> createState() => _AdminOrdersScreenState();
}

class _AdminOrdersScreenState extends State<AdminOrdersScreen>
    with SingleTickerProviderStateMixin {
  // ============================================================
  // Config
  // ============================================================
  static const int _pageSize = 20;
  static const double _loadMoreThreshold = 600; // px from bottom

  late TabController _tabCtrl;

  static const List<_OrderTab> _tabs = [
    _OrderTab(key: 'all', label: 'الكل', icon: '📋'),
    _OrderTab(key: 'product', label: 'متجر', icon: '🛍️'),
    _OrderTab(key: 'flexy', label: 'فليكسي', icon: '📱'),
    _OrderTab(key: 'delivery', label: 'توصيل', icon: '🚚'),
    _OrderTab(key: 'installment', label: 'تقسيط', icon: '💰'),
    _OrderTab(key: 'repair', label: 'صيانة', icon: '🔧'),
  ];

  // ✅ Pagination state (per tab)
  final Map<String, List<Map<String, dynamic>>> _items = {};
  final Map<String, bool> _loading = {};
  final Map<String, bool> _loadingMore = {};
  final Map<String, bool> _hasMore = {};
  final Map<String, int> _total = {};
  final Map<String, int> _offset = {};
  final Map<String, ScrollController> _scrollCtrls = {};
  final Map<String, String?> _errors = {};

  bool _initialLoad = true;

  // Selection
  bool _selectionMode = false;
  final Set<String> _selectedIds = {};

  @override
  void initState() {
    super.initState();
    _tabCtrl = TabController(length: _tabs.length, vsync: this);
    _tabCtrl.addListener(_onTabChanged);
    _initialLoadTab('all');
  }

  @override
  void dispose() {
    _tabCtrl.removeListener(_onTabChanged);
    _tabCtrl.dispose();
    for (final c in _scrollCtrls.values) {
      c.dispose();
    }
    super.dispose();
  }

  void _onTabChanged() {
    if (_tabCtrl.indexIsChanging) return;

    if (_selectionMode) {
      setState(() {
        _selectionMode = false;
        _selectedIds.clear();
      });
    }

    final tab = _tabs[_tabCtrl.index];
    if (!_items.containsKey(tab.key)) {
      _initialLoadTab(tab.key);
    }
  }

  ScrollController _getScrollCtrl(String tabKey) {
    return _scrollCtrls.putIfAbsent(tabKey, () {
      final ctrl = ScrollController();
      ctrl.addListener(() => _onScroll(tabKey));
      return ctrl;
    });
  }

  void _onScroll(String tabKey) {
    final ctrl = _scrollCtrls[tabKey];
    if (ctrl == null || !ctrl.hasClients) return;

    final position = ctrl.position;
    final threshold = position.maxScrollExtent - _loadMoreThreshold;

    if (position.pixels >= threshold) {
      _loadMore(tabKey);
    }
  }

  // ============================================================
  // Load Initial Tab
  // ============================================================
  Future<void> _initialLoadTab(String tabKey) async {
    setState(() {
      _loading[tabKey] = true;
      _errors[tabKey] = null;
      _offset[tabKey] = 0;
      _hasMore[tabKey] = true;
      _items[tabKey] = [];
    });

    final result = await AdminService.fetchOrdersPaged(
      type: tabKey,
      limit: _pageSize,
      offset: 0,
    );

    if (!mounted) return;

    setState(() {
      _items[tabKey] = result.items;
      _total[tabKey] = result.total;
      _hasMore[tabKey] = result.hasMore;
      _offset[tabKey] = result.items.length;
      _loading[tabKey] = false;
      _initialLoad = false;
    });
  }

  // ============================================================
  // Load More (Infinite Scroll)
  // ============================================================
  Future<void> _loadMore(String tabKey) async {
    if (_loadingMore[tabKey] == true) return;
    if (_hasMore[tabKey] != true) return;
    if (_loading[tabKey] == true) return;

    setState(() => _loadingMore[tabKey] = true);

    final currentOffset = _offset[tabKey] ?? 0;

    final result = await AdminService.fetchOrdersPaged(
      type: tabKey,
      limit: _pageSize,
      offset: currentOffset,
    );

    if (!mounted) return;

    setState(() {
      final existing = _items[tabKey] ?? [];

      // ✅ تفادي التكرار (خاصة في تبويب "الكل")
      final existingIds = existing.map((o) => _itemKey(tabKey, o)).toSet();
      final newItems = result.items
          .where((o) => !existingIds.contains(_itemKey(tabKey, o)))
          .toList();

      _items[tabKey] = [...existing, ...newItems];
      _offset[tabKey] = currentOffset + result.items.length;
      _hasMore[tabKey] = result.hasMore;
      _loadingMore[tabKey] = false;
    });
  }

  // ============================================================
  // Refresh
  // ============================================================
  Future<void> _refresh(String tabKey) async {
    await _initialLoadTab(tabKey);
  }

  // ============================================================
  // Selection
  // ============================================================
  String _itemKey(String tabKey, Map<String, dynamic> item) {
    final isRepair = item['_kind'] == 'repair' ||
        item['issue_description'] != null ||
        item['device_type'] != null;
    return isRepair ? 'repair_${item['id']}' : 'order_${item['id']}';
  }

  void _enterSelectionMode(String id) {
    setState(() {
      _selectionMode = true;
      _selectedIds.clear();
      _selectedIds.add(id);
    });
  }

  void _toggleSelection(String id) {
    setState(() {
      if (_selectedIds.contains(id)) {
        _selectedIds.remove(id);
        if (_selectedIds.isEmpty) _selectionMode = false;
      } else {
        _selectedIds.add(id);
      }
    });
  }

  void _cancelSelection() {
    setState(() {
      _selectionMode = false;
      _selectedIds.clear();
    });
  }

  void _selectAll() {
    final tab = _tabs[_tabCtrl.index];
    final list = _items[tab.key] ?? [];

    setState(() {
      _selectedIds.clear();
      for (final o in list) {
        _selectedIds.add(_itemKey(tab.key, o));
      }
    });
  }

  bool _isSelected(String tabKey, Map<String, dynamic> item) {
    return _selectedIds.contains(_itemKey(tabKey, item));
  }

  // ============================================================
  // Bulk Delete
  // ============================================================
  Future<void> _deleteSelected() async {
    if (_selectedIds.isEmpty) return;

    final count = _selectedIds.length;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.xl),
        ),
        title: const Text('حذف العناصر'),
        content: Text('هل أنت متأكد من حذف $count عنصر؟\n\nلا يمكن التراجع.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('إلغاء'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: AppColors.error),
            child: const Text('حذف',
                style: TextStyle(fontWeight: FontWeight.w700)),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    final orderIds = <int>[];
    final repairIds = <int>[];

    for (final key in _selectedIds) {
      if (key.startsWith('order_')) {
        final id = int.tryParse(key.replaceFirst('order_', ''));
        if (id != null) orderIds.add(id);
      } else if (key.startsWith('repair_')) {
        final id = int.tryParse(key.replaceFirst('repair_', ''));
        if (id != null) repairIds.add(id);
      }
    }

    if (orderIds.isNotEmpty) {
      await AdminService.bulkDeleteOrders(orderIds);
    }

    for (final id in repairIds) {
      await AdminService.deleteRepairRequest(id);
    }

    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('✅ تم حذف $count عنصر'),
        behavior: SnackBarBehavior.floating,
      ),
    );

    _cancelSelection();
    await _refresh(_tabs[_tabCtrl.index].key);
  }

  // ============================================================
  // Update Status
  // ============================================================
  Future<void> _update(int id, String status, String tabKey,
      {bool isRepair = false}) async {
    final res = isRepair
        ? await AdminService.updateRepairStatus(id, status)
        : await AdminService.updateOrderStatus(id, status);

    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(res['message']?.toString() ?? 'تم')),
    );
    await _refresh(tabKey);
  }

  void _picker(int id, String current, String tabKey,
      {bool isRepair = false}) {
    final list = isRepair
        ? const [
            {'key': 'pending', 'label': '⏳ قيد الانتظار'},
            {'key': 'in_progress', 'label': '🔧 قيد المعالجة'},
            {'key': 'completed', 'label': '✅ مكتمل'},
            {'key': 'cancelled', 'label': '❌ ملغي'},
          ]
        : const [
            {'key': 'pending', 'label': '⏳ قيد الانتظار'},
            {'key': 'confirmed', 'label': '✅ مؤكد'},
            {'key': 'processing', 'label': '🔧 قيد المعالجة'},
            {'key': 'delivered', 'label': '📦 تم التسليم'},
            {'key': 'cancelled', 'label': '❌ ملغي'},
          ];

    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 12),
            Text(
              isRepair ? 'تحديث حالة التصليح' : 'تحديث حالة الطلب',
              style: AppTextStyles.h3,
            ),
            const SizedBox(height: 8),
            ...list.map((s) => ListTile(
                  title: Text(s['label']!),
                  trailing: current == s['key']
                      ? const Icon(Icons.check, color: AppColors.success)
                      : null,
                  onTap: () {
                    Navigator.pop(context);
                    _update(id, s['key']!, tabKey, isRepair: isRepair);
                  },
                )),
          ],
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
      backgroundColor: AppColors.bg,
      appBar: _selectionMode ? _buildSelectionAppBar() : _buildNormalAppBar(),
      body: SafeArea(
        child: _initialLoad
            ? const AppLoader()
            : TabBarView(
                controller: _tabCtrl,
                children: _tabs.map((t) => _buildTabView(t)).toList(),
              ),
      ),
    );
  }

  PreferredSizeWidget _buildNormalAppBar() {
    return AppBar(
      title: const Text('🛒 إدارة الطلبات'),
      backgroundColor: AppColors.orders,
      foregroundColor: Colors.white,
      bottom: PreferredSize(
        preferredSize: const Size.fromHeight(48),
        child: Container(
          color: AppColors.orders,
          child: TabBar(
            controller: _tabCtrl,
            isScrollable: true,
            tabAlignment: TabAlignment.start,
            labelColor: Colors.white,
            unselectedLabelColor: Colors.white70,
            indicatorColor: Colors.white,
            indicatorWeight: 3,
            labelStyle: const TextStyle(
              fontWeight: FontWeight.w800,
              fontSize: 13,
            ),
            unselectedLabelStyle: const TextStyle(
              fontWeight: FontWeight.w600,
              fontSize: 13,
            ),
            tabs: _tabs.map((t) => _buildTab(t)).toList(),
          ),
        ),
      ),
    );
  }

  PreferredSizeWidget _buildSelectionAppBar() {
    final count = _selectedIds.length;
    final tab = _tabs[_tabCtrl.index];
    final list = _items[tab.key] ?? [];
    final allSelected =
        list.isNotEmpty && _selectedIds.length == list.length;

    return AppBar(
      backgroundColor: AppColors.primaryDark,
      foregroundColor: Colors.white,
      leading: IconButton(
        icon: const Icon(Icons.close_rounded),
        onPressed: _cancelSelection,
      ),
      title: Text('$count محدد'),
      actions: [
        IconButton(
          icon: Icon(
            allSelected ? Icons.deselect_rounded : Icons.select_all_rounded,
          ),
          tooltip: allSelected ? 'إلغاء التحديد' : 'تحديد الكل',
          onPressed: allSelected ? _cancelSelection : _selectAll,
        ),
        IconButton(
          icon: const Icon(Icons.delete_rounded),
          tooltip: 'حذف',
          onPressed: _deleteSelected,
        ),
      ],
    );
  }

  Widget _buildTab(_OrderTab tab) {
    // ✅ العدّاد من الـ total وليس من العناصر المحمّلة
    final count = _total[tab.key] ?? 0;

    return Tab(
      height: 48,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(tab.icon, style: const TextStyle(fontSize: 14)),
            const SizedBox(width: 6),
            Text(tab.label),
            if (count > 0) ...[
              const SizedBox(width: 6),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                constraints: const BoxConstraints(minWidth: 18),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.25),
                  borderRadius: BorderRadius.circular(999),
                ),
                alignment: Alignment.center,
                child: Text(
                  count > 999 ? '${(count / 1000).toStringAsFixed(1)}k' : '$count',
                  style: const TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildTabView(_OrderTab tab) {
    final isLoading = _loading[tab.key] ?? false;
    final items = _items[tab.key] ?? [];
    final error = _errors[tab.key];
    final hasMore = _hasMore[tab.key] ?? false;
    final loadingMore = _loadingMore[tab.key] ?? false;

    if (isLoading && items.isEmpty) {
      return const AppLoader();
    }

    if (error != null && items.isEmpty) {
      return AppError(
        message: error,
        onRetry: () => _initialLoadTab(tab.key),
      );
    }

    return RefreshIndicator(
      color: AppColors.orders,
      onRefresh: () => _refresh(tab.key),
      child: items.isEmpty
          ? _buildEmpty(tab)
          : _buildList(tab.key, items, hasMore, loadingMore),
    );
  }

  Widget _buildEmpty(_OrderTab tab) {
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      children: [
        const SizedBox(height: 120),
        AppEmpty(
          message: tab.key == 'all'
              ? '📭 لا توجد طلبات'
              : '${tab.icon} لا توجد طلبات ${tab.label}',
          icon: Icons.receipt_long_outlined,
        ),
      ],
    );
  }

  Widget _buildList(
    String tabKey,
    List<Map<String, dynamic>> items,
    bool hasMore,
    bool loadingMore,
  ) {
    return ListView.builder(
      controller: _getScrollCtrl(tabKey),
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(12),
      // ✅ عدد العناصر = items + loader (إن وُجد)
      itemCount: items.length + (hasMore ? 1 : 0),
      itemBuilder: (_, i) {
        if (i >= items.length) {
          return _buildLoaderTile(loadingMore);
        }

        final item = items[i];
        final isRepair = item['_kind'] == 'repair' ||
            item['issue_description'] != null ||
            item['device_type'] != null;

        return isRepair
            ? _buildRepairCard(item, tabKey)
            : _buildOrderCard(item, tabKey);
      },
    );
  }

  Widget _buildLoaderTile(bool loadingMore) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 20),
      child: Center(
        child: loadingMore
            ? const SizedBox(
                width: 28,
                height: 28,
                child: CircularProgressIndicator(strokeWidth: 2.5),
              )
            : Text(
                '↓ اسحب للمزيد',
                style: AppTextStyles.caption,
              ),
      ),
    );
  }

  // ============================================================
  // Order Card
  // ============================================================
  Widget _buildOrderCard(Map<String, dynamic> o, String tabKey) {
    final id = o['id'] ?? 0;
    final status = o['status'] ?? 'pending';
    final orderType = o['order_type'] ?? 'product';
    final totalPrice = o['total_price'] ?? 0;
    final location = o['location']?.toString() ?? '';
    final createdAt = o['created_at']?.toString() ?? '';
    final updatedAt = o['updated_at']?.toString();

    final lastUpdate = (updatedAt != null && updatedAt.isNotEmpty)
        ? updatedAt
        : createdAt;
    final durationInfo = _durationInfo(lastUpdate, status);

    final isSelected = _isSelected(tabKey, o);
    final isSelectionMode = _selectionMode;

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: isSelected
            ? Border.all(color: AppColors.primary, width: 2)
            : (durationInfo.showWarning
                ? Border.all(
                    color: durationInfo.warningColor.withValues(alpha: 0.4),
                    width: 1.5,
                  )
                : null),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(AppRadius.lg),
        onTap: () {
          if (isSelectionMode) {
            _toggleSelection(_itemKey(tabKey, o));
          } else {
            _showOrderDetails(o, tabKey);
          }
        },
        onLongPress: () {
          if (!isSelectionMode) {
            _enterSelectionMode(_itemKey(tabKey, o));
          }
        },
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              if (isSelectionMode) ...[
                Checkbox(
                  value: isSelected,
                  onChanged: (_) => _toggleSelection(_itemKey(tabKey, o)),
                  activeColor: AppColors.primary,
                ),
                const SizedBox(width: 4),
              ],
              Expanded(
                child: _cardContent(
                  o: o,
                  tabKey: tabKey,
                  orderType: orderType,
                  status: status,
                  totalPrice: totalPrice,
                  location: location,
                  createdAt: createdAt,
                  durationInfo: durationInfo,
                  isSelectionMode: isSelectionMode,
                  isRepair: false,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ============================================================
  // Repair Card
  // ============================================================
  Widget _buildRepairCard(Map<String, dynamic> r, String tabKey) {
    final id = r['id'] ?? 0;
    final status = r['status'] ?? 'pending';
    final priority = r['priority'] ?? 'normal';
    final deviceType = r['device_type']?.toString() ?? '';
    final deviceModel = r['device_model']?.toString() ?? '';
    final issue = r['issue_description']?.toString() ?? '';
    final createdAt = r['created_at']?.toString() ?? '';
    final updatedAt = r['updated_at']?.toString();

    final lastUpdate = (updatedAt != null && updatedAt.isNotEmpty)
        ? updatedAt
        : createdAt;
    final durationInfo = _durationInfo(lastUpdate, status);

    final isSelected = _isSelected(tabKey, r);
    final isSelectionMode = _selectionMode;

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: isSelected
            ? Border.all(color: AppColors.primary, width: 2)
            : (durationInfo.showWarning
                ? Border.all(
                    color: durationInfo.warningColor.withValues(alpha: 0.4),
                    width: 1.5,
                  )
                : null),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(AppRadius.lg),
        onTap: () {
          if (isSelectionMode) {
            _toggleSelection(_itemKey(tabKey, r));
          } else {
            _showRepairDetails(r, tabKey);
          }
        },
        onLongPress: () {
          if (!isSelectionMode) {
            _enterSelectionMode(_itemKey(tabKey, r));
          }
        },
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              if (isSelectionMode) ...[
                Checkbox(
                  value: isSelected,
                  onChanged: (_) => _toggleSelection(_itemKey(tabKey, r)),
                  activeColor: AppColors.primary,
                ),
                const SizedBox(width: 4),
              ],
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _userHeader(r, tabKey),
                    const SizedBox(height: 8),
                    const Divider(height: 1),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 5,
                      runSpacing: 5,
                      children: [
                        _statusBadge(status, isRepair: true),
                        _typeBadge('repair'),
                        _priorityBadge(priority),
                        _durationBadge(durationInfo),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Text(_deviceIcon(deviceType),
                            style: const TextStyle(fontSize: 16)),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            '$deviceType${deviceModel.isNotEmpty ? ' — $deviceModel' : ''}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style:
                                AppTextStyles.title.copyWith(fontSize: 12),
                          ),
                        ),
                        Text(
                          '#$id',
                          style: AppTextStyles.h3.copyWith(
                            color: AppColors.primary,
                            fontSize: 13,
                          ),
                        ),
                      ],
                    ),
                    if (issue.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        '📝 $issue',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style:
                            AppTextStyles.caption.copyWith(fontSize: 11),
                      ),
                    ],
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        const Icon(Icons.access_time_rounded,
                            size: 12, color: AppColors.textHint),
                        const SizedBox(width: 3),
                        Text(
                          _timeAgo(createdAt),
                          style: AppTextStyles.caption
                              .copyWith(fontSize: 10),
                        ),
                        const Spacer(),
                        if (!isSelectionMode)
                          _updateButton(
                            onTap: () => _picker(id, status, tabKey,
                                isRepair: true),
                            color: AppColors.repair,
                          ),
                      ],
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

  // ============================================================
  // Shared Card Content
  // ============================================================
  Widget _cardContent({
    required Map<String, dynamic> o,
    required String tabKey,
    required String orderType,
    required String status,
    required dynamic totalPrice,
    required String location,
    required String createdAt,
    required _DurationInfo durationInfo,
    required bool isSelectionMode,
    required bool isRepair,
  }) {
    final id = o['id'] ?? 0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _userHeader(o, tabKey),
        const SizedBox(height: 8),
        const Divider(height: 1),
        const SizedBox(height: 8),
        Wrap(
          spacing: 5,
          runSpacing: 5,
          children: [
            _statusBadge(status, isRepair: isRepair),
            _typeBadge(orderType),
            _durationBadge(durationInfo),
          ],
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            const Icon(Icons.access_time_rounded,
                size: 12, color: AppColors.textHint),
            const SizedBox(width: 3),
            Text(
              _timeAgo(createdAt),
              style: AppTextStyles.caption.copyWith(fontSize: 10),
            ),
            if (location.isNotEmpty) ...[
              const SizedBox(width: 10),
              const Icon(Icons.location_on_outlined,
                  size: 12, color: AppColors.textHint),
              const SizedBox(width: 3),
              Expanded(
                child: Text(
                  location,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.caption.copyWith(fontSize: 10),
                ),
              ),
            ],
          ],
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Text(
              '💰 ${totalPrice is num ? totalPrice.toStringAsFixed(0) : totalPrice} DA',
              style: AppTextStyles.price.copyWith(fontSize: 14),
            ),
            const Spacer(),
            Text(
              '#$id',
              style: AppTextStyles.h3.copyWith(
                color: AppColors.primary,
                fontSize: 13,
              ),
            ),
            const SizedBox(width: 8),
            if (!isSelectionMode)
              _updateButton(
                onTap: () => _picker(int.parse(id.toString()), status, tabKey),
                color: AppColors.orders,
              ),
          ],
        ),
      ],
    );
  }

  Widget _updateButton({
    required VoidCallback onTap,
    required Color color,
  }) {
    return ElevatedButton.icon(
      onPressed: onTap,
      icon: const Icon(Icons.edit_note, size: 14),
      label: const Text('تحديث', style: TextStyle(fontSize: 11)),
      style: ElevatedButton.styleFrom(
        backgroundColor: color,
        foregroundColor: Colors.white,
        padding:
            const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        minimumSize: Size.zero,
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
        ),
      ),
    );
  }

  // ============================================================
  // User Header (clickable)
  // ============================================================
  Widget _userHeader(Map<String, dynamic> o, String tabKey) {
    final userId = o['user_id'] ?? 0;
    final userName = o['user_name_full'] ?? o['user_name'] ?? '—';
    final userAvatar = o['user_avatar']?.toString() ?? '';
    final userVerified = o['user_verified'] == 1 || o['user_verified'] == true;
    final userPhone = o['user_phone']?.toString() ?? '';

    return Row(
      children: [
        // ✅ الأفاتار (clickable)
        GestureDetector(
          onTap: () {
            if (_selectionMode) {
              _toggleSelection(_itemKey(tabKey, o));
              return;
            }
            if (userId > 0) {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => UserProfileViewScreen(userId: userId),
                ),
              );
            }
          },
          child: Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(
                color: AppColors.primary.withValues(alpha: 0.3),
                width: 2,
              ),
            ),
            child: ClipOval(
              child: userAvatar.isEmpty
                  ? _avatarFallback(userName)
                  : CachedNetworkImage(
                      imageUrl: userAvatar,
                      fit: BoxFit.cover,
                      placeholder: (_, __) => _avatarFallback(userName),
                      errorWidget: (_, __, ___) => _avatarFallback(userName),
                    ),
            ),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  Flexible(
                    child: Text(
                      userName.toString(),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.title.copyWith(fontSize: 14),
                    ),
                  ),
                  if (userVerified) ...[
                    const SizedBox(width: 4),
                    const Icon(
                      Icons.verified_rounded,
                      color: AppColors.info,
                      size: 13,
                    ),
                  ],
                ],
              ),
              if (userPhone.isNotEmpty)
                Text(
                  '📞 $userPhone',
                  style: AppTextStyles.caption.copyWith(fontSize: 10),
                ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _avatarFallback(String name) {
    return Container(
      color: AppColors.primary,
      alignment: Alignment.center,
      child: Text(
        name.isNotEmpty ? name[0].toUpperCase() : '?',
        style: const TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.bold,
          fontSize: 15,
        ),
      ),
    );
  }

  // ============================================================
  // Details Sheets
  // ============================================================
  void _showOrderDetails(Map<String, dynamic> o, String tabKey) {
    final id = o['id'] ?? 0;
    final status = o['status'] ?? 'pending';
    final orderType = o['order_type'] ?? 'product';
    final totalPrice = o['total_price'] ?? 0;
    final location = o['location']?.toString() ?? '';
    final createdAt = o['created_at']?.toString() ?? '';
    final userName = o['user_name_full'] ?? o['user_name'] ?? '—';
    final userPhone = o['user_phone']?.toString() ?? '';

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _detailSheet(
        title: 'تفاصيل الطلب #$id',
        status: status,
        isRepair: false,
        rows: [
          ['النوع', '${_typeIcon(orderType)} ${_typeLabel(orderType)}'],
          ['المستخدم', userName.toString()],
          if (userPhone.isNotEmpty) ['الهاتف', userPhone],
          [
            'السعر',
            '${totalPrice is num ? totalPrice.toStringAsFixed(0) : totalPrice} DA',
          ],
          if (location.isNotEmpty) ['الموقع', location],
          ['التاريخ', createdAt],
        ],
        onUpdate: () {
          Navigator.pop(context);
          _picker(int.parse(id.toString()), status, tabKey);
        },
        onDelete: () {
          Navigator.pop(context);
          _deleteSingleOrder(int.parse(id.toString()), tabKey);
        },
      ),
    );
  }

  void _showRepairDetails(Map<String, dynamic> r, String tabKey) {
    final id = r['id'] ?? 0;
    final status = r['status'] ?? 'pending';
    final priority = r['priority'] ?? 'normal';
    final deviceType = r['device_type']?.toString() ?? '';
    final deviceModel = r['device_model']?.toString() ?? '';
    final issue = r['issue_description']?.toString() ?? '';
    final userName = r['user_name'] ?? r['user_name_full'] ?? '—';
    final userPhone = r['user_phone']?.toString() ?? '';
    final createdAt = r['created_at']?.toString() ?? '';
    final notes = r['notes']?.toString() ?? '';

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _detailSheet(
        title: 'تفاصيل التصليح #$id',
        status: status,
        isRepair: true,
        rows: [
          ['الجهاز', '$deviceType — $deviceModel'],
          ['الأولوية', priority],
          ['المشكلة', issue],
          ['المستخدم', userName.toString()],
          if (userPhone.isNotEmpty) ['الهاتف', userPhone],
          if (notes.isNotEmpty) ['ملاحظات', notes],
          ['التاريخ', createdAt],
        ],
        onUpdate: () {
          Navigator.pop(context);
          _picker(int.parse(id.toString()), status, tabKey, isRepair: true);
        },
        onDelete: () {
          Navigator.pop(context);
          _deleteSingleRepair(int.parse(id.toString()), tabKey);
        },
      ),
    );
  }

  Widget _detailSheet({
    required String title,
    required String status,
    required bool isRepair,
    required List<List<String>> rows,
    required VoidCallback onUpdate,
    required VoidCallback onDelete,
  }) {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
      decoration: const BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: SafeArea(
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
                    color: AppColors.border,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Text(title, style: AppTextStyles.h3),
                  const Spacer(),
                  _statusBadge(status, isRepair: isRepair),
                ],
              ),
              const SizedBox(height: 16),
              ...rows.map((r) => _detailRow(r[0], r[1])),
              const SizedBox(height: 20),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: onUpdate,
                      icon: const Icon(Icons.edit_note, size: 18),
                      label: const Text('تحديث'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor:
                            isRepair ? AppColors.repair : AppColors.orders,
                        side: BorderSide(
                            color:
                                isRepair ? AppColors.repair : AppColors.orders),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(AppRadius.md),
                        ),
                        padding: const EdgeInsets.symmetric(vertical: 12),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: onDelete,
                      icon: const Icon(Icons.delete_outline_rounded, size: 18),
                      label: const Text('حذف'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.error,
                        side: const BorderSide(color: AppColors.error),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(AppRadius.md),
                        ),
                        padding: const EdgeInsets.symmetric(vertical: 12),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
            ],
          ),
        ),
      ),
    );
  }

  Widget _detailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 90,
            child: Text(label, style: AppTextStyles.caption),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              value,
              style: AppTextStyles.body.copyWith(fontSize: 13),
            ),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // Single Delete
  // ============================================================
  Future<void> _deleteSingleOrder(int id, String tabKey) async {
    final confirmed = await _confirmDelete('الطلب #$id');
    if (!confirmed) return;

    await AdminService.deleteOrder(id);
    if (!mounted) return;

    _snack('✅ تم الحذف');
    await _refresh(tabKey);
  }

  Future<void> _deleteSingleRepair(int id, String tabKey) async {
    final confirmed = await _confirmDelete('طلب الصيانة #$id');
    if (!confirmed) return;

    await AdminService.deleteRepairRequest(id);
    if (!mounted) return;

    _snack('✅ تم الحذف');
    await _refresh(tabKey);
  }

  Future<bool> _confirmDelete(String title) async {
    final res = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.xl),
        ),
        title: const Text('تأكيد الحذف'),
        content: Text('حذف $title نهائياً؟'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('إلغاء'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: AppColors.error),
            child: const Text('حذف'),
          ),
        ],
      ),
    );
    return res ?? false;
  }

  void _snack(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg), behavior: SnackBarBehavior.floating),
    );
  }

  // ============================================================
  // Badges
  // ============================================================
  Widget _statusBadge(String s, {bool isRepair = false}) {
    final color = isRepair ? _statusColorRepair(s) : _statusColor(s);
    final label = isRepair ? _statusLabelRepair(s) : _statusLabel(s);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.w700,
          color: color,
        ),
      ),
    );
  }

  Widget _typeBadge(String type) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: _typeColor(type).withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        '${_typeIcon(type)} ${_typeLabel(type)}',
        style: TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.w700,
          color: _typeColor(type),
        ),
      ),
    );
  }

  Widget _priorityBadge(String p) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: AppColors.warning.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        '${_priorityIcon(p)} ${_priorityLabel(p)}',
        style: const TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.w700,
          color: AppColors.warning,
        ),
      ),
    );
  }

  Widget _durationBadge(_DurationInfo info) {
    if (info.text.isEmpty) return const SizedBox.shrink();

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: info.color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(999),
        border: info.showWarning
            ? Border.all(color: info.color.withValues(alpha: 0.4))
            : null,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            info.showWarning
                ? Icons.warning_amber_rounded
                : Icons.schedule_rounded,
            size: 11,
            color: info.color,
          ),
          const SizedBox(width: 3),
          Text(
            info.text,
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w700,
              color: info.color,
            ),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // Helpers
  // ============================================================
  _DurationInfo _durationInfo(String? timestamp, String status) {
    if (timestamp == null || timestamp.isEmpty) {
      return const _DurationInfo(text: '', color: AppColors.textHint);
    }

    if (status == 'delivered' ||
        status == 'cancelled' ||
        status == 'completed') {
      return const _DurationInfo(text: '', color: AppColors.textHint);
    }

    try {
      final dt = DateTime.parse(timestamp.replaceFirst(' ', 'T'));
      final diff = DateTime.now().difference(dt);

      String text;
      Color color;
      bool showWarning = false;

      if (diff.inMinutes < 30) {
        text = 'منذ ${diff.inMinutes} د';
        color = AppColors.success;
      } else if (diff.inMinutes < 60) {
        text = 'منذ ${diff.inMinutes} د';
        color = AppColors.info;
      } else if (diff.inHours < 6) {
        text = 'منذ ${diff.inHours} س';
        color = AppColors.info;
      } else if (diff.inHours < 24) {
        text = 'منذ ${diff.inHours} س';
        color = AppColors.warning;
      } else if (diff.inDays < 3) {
        text = 'منذ ${diff.inDays} ي';
        color = AppColors.warning;
        showWarning = true;
      } else {
        text = 'منذ ${diff.inDays} ي';
        color = AppColors.error;
        showWarning = true;
      }

      return _DurationInfo(
        text: text,
        color: color,
        showWarning: showWarning,
        warningColor: color,
      );
    } catch (_) {
      return const _DurationInfo(text: '', color: AppColors.textHint);
    }
  }

  String _timeAgo(String? timestamp) {
    if (timestamp == null || timestamp.isEmpty) return '—';

    try {
      final dt = DateTime.parse(timestamp.replaceFirst(' ', 'T'));
      final diff = DateTime.now().difference(dt);

      if (diff.inSeconds < 60) return 'الآن';
      if (diff.inMinutes < 60) return '${diff.inMinutes} دقيقة';
      if (diff.inHours < 24) return '${diff.inHours} ساعة';
      if (diff.inDays < 7) return '${diff.inDays} يوم';
      if (diff.inDays < 30) return '${(diff.inDays / 7).floor()} أسبوع';
      return '${dt.day}/${dt.month}/${dt.year}';
    } catch (_) {
      return timestamp;
    }
  }

  Color _statusColor(String s) {
    switch (s) {
      case 'pending':
        return AppColors.pending;
      case 'confirmed':
        return AppColors.confirmed;
      case 'processing':
        return AppColors.processing;
      case 'delivered':
        return AppColors.delivered;
      case 'cancelled':
        return AppColors.cancelled;
      default:
        return AppColors.textHint;
    }
  }

  Color _statusColorRepair(String s) {
    switch (s) {
      case 'pending':
        return AppColors.pending;
      case 'in_progress':
        return AppColors.processing;
      case 'completed':
        return AppColors.delivered;
      case 'cancelled':
        return AppColors.cancelled;
      default:
        return AppColors.textHint;
    }
  }

  String _statusLabel(String s) {
    switch (s) {
      case 'pending':
        return '⏳ انتظار';
      case 'confirmed':
        return '✅ مؤكد';
      case 'processing':
        return '🔧 معالجة';
      case 'delivered':
        return '📦 تم';
      case 'cancelled':
        return '❌ ملغي';
      default:
        return s;
    }
  }

  String _statusLabelRepair(String s) {
    switch (s) {
      case 'pending':
        return '⏳ انتظار';
      case 'in_progress':
        return '🔧 معالجة';
      case 'completed':
        return '✅ مكتمل';
      case 'cancelled':
        return '❌ ملغي';
      default:
        return s;
    }
  }

  Color _typeColor(String type) {
    switch (type) {
      case 'product':
        return AppColors.store;
      case 'flexy':
        return AppColors.flexy;
      case 'delivery':
        return const Color(0xFF26A69A);
      case 'installment':
        return const Color(0xFFBA68C8);
      case 'repair':
        return AppColors.repair;
      default:
        return AppColors.primary;
    }
  }

  String _typeIcon(String type) {
    switch (type) {
      case 'product':
        return '🛍️';
      case 'flexy':
        return '📱';
      case 'delivery':
        return '🚚';
      case 'installment':
        return '💰';
      case 'repair':
        return '🔧';
      default:
        return '📦';
    }
  }

  String _typeLabel(String type) {
    switch (type) {
      case 'product':
        return 'متجر';
      case 'flexy':
        return 'فليكسي';
      case 'delivery':
        return 'توصيل';
      case 'installment':
        return 'تقسيط';
      case 'repair':
        return 'صيانة';
      default:
        return type;
    }
  }

  String _priorityIcon(String p) {
    switch (p) {
      case 'low':
        return '🟢';
      case 'normal':
        return '🔵';
      case 'high':
        return '🟠';
      case 'urgent':
        return '🔴';
      default:
        return '🔵';
    }
  }

  String _priorityLabel(String p) {
    switch (p) {
      case 'low':
        return 'عادية';
      case 'normal':
        return 'عادي';
      case 'high':
        return 'عالية';
      case 'urgent':
        return 'عاجل';
      default:
        return p;
    }
  }

  String _deviceIcon(String type) {
    switch (type.toLowerCase()) {
      case 'phone':
      case 'mobile':
        return '📱';
      case 'laptop':
      case 'computer':
        return '💻';
      case 'tablet':
        return '📱';
      default:
        return '🔧';
    }
  }
}

// ============================================================
// Models
// ============================================================
class _OrderTab {
  final String key;
  final String label;
  final String icon;

  const _OrderTab({
    required this.key,
    required this.label,
    required this.icon,
  });
}

class _DurationInfo {
  final String text;
  final Color color;
  final bool showWarning;
  final Color warningColor;

  const _DurationInfo({
    required this.text,
    required this.color,
    this.showWarning = false,
    this.warningColor = AppColors.warning,
  });
}