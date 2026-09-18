import 'dart:convert';
import 'package:flutter/material.dart';
import '../core/tracking_manager.dart';
import '../models/order_model.dart';
import '../models/repair_request_model.dart';
import '../services/order_service.dart';
import '../services/repair_service.dart';
import '../theme/app_colors.dart';
import '../theme/app_radius.dart';
import '../theme/app_shadows.dart';
import '../theme/app_text_styles.dart';
import '../widgets/common/app_empty.dart';
import '../widgets/common/app_error.dart';
import '../widgets/common/app_loader.dart';
import 'delivery_tracking_screen.dart';

class OrdersScreen extends StatefulWidget {
  const OrdersScreen({super.key});

  @override
  State<OrdersScreen> createState() => _OrdersScreenState();
}

class _OrdersScreenState extends State<OrdersScreen>
    with SingleTickerProviderStateMixin {
  // ============================================================
  // State
  // ============================================================
  late TabController _tabCtrl;

  static const List<_OrderTab> _tabs = [
    _OrderTab(key: 'all', label: 'الكل', icon: '📋'),
    _OrderTab(key: 'product', label: 'متجر', icon: '🛍️'),
    _OrderTab(key: 'flexy', label: 'فليكسي', icon: '📱'),
    _OrderTab(key: 'delivery', label: 'توصيل', icon: '🚚'),
    _OrderTab(key: 'installment', label: 'تقسيط', icon: '💰'),
    _OrderTab(key: 'repair', label: 'صيانة', icon: '🔧'),
  ];

  final Map<String, List<OrderModel>> _ordersByType = {};
  final Map<String, List<RepairRequestModel>> _repairsByType = {};
  final Map<String, bool> _loadingByType = {};
  final Map<String, int> _counts = {};

  bool _initialLoad = true;
  String? _error;

  final Set<int> _processingIds = {};

  @override
  void initState() {
    super.initState();
    _tabCtrl = TabController(length: _tabs.length, vsync: this);
    _tabCtrl.addListener(_onTabChanged);
    _initialLoadAll();
  }

  @override
  void dispose() {
    _tabCtrl.removeListener(_onTabChanged);
    _tabCtrl.dispose();
    super.dispose();
  }

  void _onTabChanged() {
    if (_tabCtrl.indexIsChanging) return;
    final tab = _tabs[_tabCtrl.index];
    if (tab.key == 'repair') {
      if (!_repairsByType.containsKey('repair')) {
        _loadRepairs();
      }
    } else {
      if (!_ordersByType.containsKey(tab.key)) {
        _loadOrdersForTab(tab.key);
      }
    }
  }

  // ============================================================
  // Load Initial
  // ============================================================
  Future<void> _initialLoadAll() async {
    setState(() {
      _initialLoad = true;
      _error = null;
    });

    await _loadCounts();
    await _loadOrdersForTab('all');

    if (!mounted) return;
    setState(() => _initialLoad = false);

    TrackingManager.trackScreen('OrdersScreen');

    // تحميل باقي التبويبات في الخلفية
    for (final tab in _tabs) {
      if (tab.key == 'all') continue;
      if (tab.key == 'repair') {
        _loadRepairs(silent: true);
      } else {
        _loadOrdersForTab(tab.key, silent: true);
      }
    }
  }

  Future<void> _loadCounts() async {
    final counts = await OrderService.fetchOrdersCount();
    if (!mounted) return;

    // ✅ إضافة عدد الصيانة للعدّاد
    try {
      final repairs = await RepairService.fetchMyRequests();
      counts['repair'] = repairs.length;
      counts['all'] = (counts['all'] ?? 0) + repairs.length;
    } catch (_) {}

    if (!mounted) return;
    setState(() {
      _counts.clear();
      _counts.addAll(counts);
    });
  }

  Future<void> _loadOrdersForTab(String type, {bool silent = false}) async {
    if (!silent) {
      setState(() => _loadingByType[type] = true);
    }

    final orders = await OrderService.fetchMyOrders(
      type: type == 'all' ? null : type,
    );

    if (!mounted) return;

    setState(() {
      _ordersByType[type] = orders;
      _loadingByType[type] = false;
    });

    if (!silent) {
      final counts = await OrderService.fetchOrdersCount();
      if (!mounted) return;
      setState(() {
        _counts.clear();
        _counts.addAll(counts);
      });
    }
  }

  // ✅ تحميل طلبات الصيانة
  Future<void> _loadRepairs({bool silent = false}) async {
    if (!silent) {
      setState(() => _loadingByType['repair'] = true);
    }

    final repairs = await RepairService.fetchMyRequests();

    if (!mounted) return;

    setState(() {
      _repairsByType['repair'] = repairs;
      _loadingByType['repair'] = false;
    });
  }

  Future<void> _refreshCurrentTab() async {
    final tab = _tabs[_tabCtrl.index];
    if (tab.key == 'repair') {
      await Future.wait([_loadCounts(), _loadRepairs()]);
    } else {
      await Future.wait([_loadCounts(), _loadOrdersForTab(tab.key)]);
    }
  }

  // ============================================================
  // Actions
  // ============================================================
  Future<void> _deleteOrder(OrderModel order, String tabKey) async {
    final confirmed = await _confirm(
      'حذف الطلب',
      'هل أنت متأكد من حذف الطلب #${order.id} نهائياً؟\n\nلا يمكن التراجع.',
      confirmText: 'حذف نهائي',
      confirmColor: AppColors.error,
    );

    if (!confirmed) return;

    setState(() {
      _processingIds.add(order.id);
      for (final key in _ordersByType.keys) {
        _ordersByType[key]?.removeWhere((o) => o.id == order.id);
      }
    });

    final res = await OrderService.deleteOrder(order.id);

    if (!mounted) return;
    setState(() => _processingIds.remove(order.id));

    if (res['success'] == true) {
      _snack('✅ ${res['message'] ?? 'تم الحذف'}');
      await _loadCounts();
    } else {
      await _loadOrdersForTab(tabKey, silent: true);
      _snack('❌ ${res['message'] ?? 'فشل الحذف'}', isError: true);
    }
  }

  Future<void> _cancelOrder(OrderModel order) async {
    final confirmed = await _confirm(
      'إلغاء الطلب',
      'هل تريد إلغاء الطلب #${order.id}؟',
      confirmText: 'إلغاء الطلب',
      confirmColor: AppColors.warning,
    );

    if (!confirmed) return;

    setState(() => _processingIds.add(order.id));

    final res = await OrderService.cancelOrder(order.id);

    if (!mounted) return;
    setState(() => _processingIds.remove(order.id));

    if (res['success'] == true) {
      _snack('✅ ${res['message'] ?? 'تم الإلغاء'}');
      setState(() {
        for (final key in _ordersByType.keys) {
          final list = _ordersByType[key];
          if (list == null) continue;
          final idx = list.indexWhere((o) => o.id == order.id);
          if (idx != -1) {
            list[idx] = list[idx].copyWith(status: 'cancelled');
          }
        }
      });
    } else {
      _snack('❌ ${res['message'] ?? 'فشل الإلغاء'}', isError: true);
    }
  }

  Future<void> _cancelRepair(RepairRequestModel repair) async {
    final confirmed = await _confirm(
      'إلغاء طلب الصيانة',
      'هل تريد إلغاء طلب الصيانة #${repair.id}؟',
      confirmText: 'إلغاء',
      confirmColor: AppColors.warning,
    );

    if (!confirmed) return;

    final res = await RepairService.cancelRequest(repair.id);

    if (!mounted) return;

    if (res['success'] == true) {
      _snack('✅ تم الإلغاء');
      await _loadRepairs();
    } else {
      _snack('❌ ${res['message'] ?? 'فشل الإلغاء'}', isError: true);
    }
  }

  void _showOptions(OrderModel order, String tabKey) {
    final canCancel =
        order.status != 'cancelled' && order.status != 'delivered';
    final canTrack = order.orderType == 'delivery';

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (_) => Container(
        padding: const EdgeInsets.all(16),
        decoration: const BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
        child: SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 44,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.border,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'خيارات الطلب #${order.id}',
                style: AppTextStyles.h3.copyWith(fontSize: 16),
              ),
              const SizedBox(height: 16),

              if (canTrack)
                _optionTile(
                  icon: Icons.local_shipping_rounded,
                  color: const Color(0xFF26A69A),
                  title: 'تتبع الطلب',
                  subtitle: 'شاهد حالة التوصيل',
                  onTap: () {
                    Navigator.pop(context);
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) =>
                            DeliveryTrackingScreen(order: order),
                      ),
                    );
                  },
                ),

              if (canCancel)
                _optionTile(
                  icon: Icons.cancel_outlined,
                  color: AppColors.warning,
                  title: 'إلغاء الطلب',
                  subtitle: 'تغيير الحالة إلى ملغي',
                  onTap: () {
                    Navigator.pop(context);
                    _cancelOrder(order);
                  },
                ),

              _optionTile(
                icon: Icons.delete_outline_rounded,
                color: AppColors.error,
                title: 'حذف الطلب',
                subtitle: 'حذف نهائي — لا يمكن التراجع',
                onTap: () {
                  Navigator.pop(context);
                  _deleteOrder(order, tabKey);
                },
              ),
              const SizedBox(height: 8),
            ],
          ),
        ),
      ),
    );
  }

  void _showRepairOptions(RepairRequestModel repair) {
    final canCancel = repair.canCancel;

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (_) => Container(
        padding: const EdgeInsets.all(16),
        decoration: const BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
        child: SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 44,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.border,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'خيارات طلب الصيانة #${repair.id}',
                style: AppTextStyles.h3.copyWith(fontSize: 16),
              ),
              const SizedBox(height: 16),

              if (canCancel)
                _optionTile(
                  icon: Icons.cancel_outlined,
                  color: AppColors.warning,
                  title: 'إلغاء الطلب',
                  subtitle: 'تغيير الحالة إلى ملغي',
                  onTap: () {
                    Navigator.pop(context);
                    _cancelRepair(repair);
                  },
                ),

              _optionTile(
                icon: Icons.info_outline_rounded,
                color: AppColors.primary,
                title: 'تفاصيل الطلب',
                subtitle: 'عرض معلومات كاملة',
                onTap: () {
                  Navigator.pop(context);
                  _showRepairDetails(repair);
                },
              ),
              const SizedBox(height: 8),
            ],
          ),
        ),
      ),
    );
  }

  void _showRepairDetails(RepairRequestModel repair) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => Container(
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
                    Text('تفاصيل طلب الصيانة',
                        style: AppTextStyles.h3),
                    const Spacer(),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: _repairStatusColor(repair.status)
                            .withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        repair.statusLabel,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: _repairStatusColor(repair.status),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                _detailRow('📱 الجهاز',
                    '${repair.deviceType} — ${repair.deviceModel}'),
                _detailRow('📝 المشكلة', repair.issueDescription),
                _detailRow('⚡ الأولوية', repair.priorityLabel),
                _detailRow('📅 التاريخ', repair.createdAt),
                if (repair.notes != null && repair.notes!.isNotEmpty)
                  _detailRow('📋 ملاحظات', repair.notes!),
                if (repair.assignedTo != null &&
                    repair.assignedTo!.isNotEmpty)
                  _detailRow('👨‍🔧 الفني', repair.assignedTo!),
                const SizedBox(height: 20),
              ],
            ),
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
            width: 100,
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

  Widget _optionTile({
    required IconData icon,
    required Color color,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(AppRadius.md),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(AppRadius.md),
                ),
                child: Icon(icon, color: color, size: 22),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(title, style: AppTextStyles.title),
                    Text(subtitle,
                        style:
                            AppTextStyles.caption.copyWith(fontSize: 11)),
                  ],
                ),
              ),
              const Icon(Icons.chevron_left_rounded,
                  color: AppColors.textHint),
            ],
          ),
        ),
      ),
    );
  }

  // ============================================================
  // Helpers
  // ============================================================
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

  Color _repairStatusColor(String s) {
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

  Future<bool> _confirm(
    String title,
    String message, {
    String confirmText = 'تأكيد',
    Color confirmColor = AppColors.primary,
  }) async {
    final res = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.xl),
        ),
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('تراجع'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: confirmColor),
            child: Text(confirmText,
                style: const TextStyle(fontWeight: FontWeight.w700)),
          ),
        ],
      ),
    );
    return res ?? false;
  }

  void _snack(String msg, {bool isError = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        behavior: SnackBarBehavior.floating,
        backgroundColor: isError ? AppColors.error : null,
        duration: const Duration(seconds: 2),
      ),
    );
  }

  List<Map<String, dynamic>> _parseItems(String raw) {
    if (raw.isEmpty) return [];
    try {
      final decoded = jsonDecode(raw);
      if (decoded is List) {
        return decoded
            .map((e) => Map<String, dynamic>.from(e as Map))
            .toList();
      }
    } catch (_) {}
    return [];
  }

  String _formatDate(String raw) {
    if (raw.isEmpty) return '';
    try {
      final dt = DateTime.parse(raw.replaceFirst(' ', 'T'));
      return '${dt.day}/${dt.month}/${dt.year}';
    } catch (_) {
      return raw.length >= 10 ? raw.substring(0, 10) : raw;
    }
  }

  // ============================================================
  // Build
  // ============================================================
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: AppBar(
        title: const Text('📋 طلباتي'),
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
      ),
      body: SafeArea(
        child: _initialLoad
            ? const AppLoader()
            : _error != null
                ? AppError(message: _error!, onRetry: _initialLoadAll)
                : TabBarView(
                    controller: _tabCtrl,
                    children: _tabs.map((t) => _buildTabView(t)).toList(),
                  ),
      ),
    );
  }

  Widget _buildTab(_OrderTab tab) {
    final count = _counts[tab.key] ?? 0;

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
                padding: const EdgeInsets.symmetric(
                    horizontal: 6, vertical: 1),
                constraints: const BoxConstraints(minWidth: 18),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.25),
                  borderRadius: BorderRadius.circular(999),
                ),
                alignment: Alignment.center,
                child: Text(
                  '$count',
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
    if (tab.key == 'repair') {
      return _buildRepairTabView(tab);
    }

    final isLoading = _loadingByType[tab.key] ?? false;
    final orders = _ordersByType[tab.key] ?? [];

    if (isLoading && orders.isEmpty) return const AppLoader();

    return RefreshIndicator(
      color: AppColors.orders,
      onRefresh: _refreshCurrentTab,
      child: orders.isEmpty
          ? _buildEmpty(tab)
          : _buildList(orders, tab.key),
    );
  }

  Widget _buildRepairTabView(_OrderTab tab) {
    final isLoading = _loadingByType['repair'] ?? false;
    final repairs = _repairsByType['repair'] ?? [];

    if (isLoading && repairs.isEmpty) return const AppLoader();

    return RefreshIndicator(
      color: AppColors.repair,
      onRefresh: _refreshCurrentTab,
      child: repairs.isEmpty
          ? _buildEmpty(tab)
          : ListView.builder(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(12),
              itemCount: repairs.length,
              itemBuilder: (_, i) => _buildRepairCard(repairs[i]),
            ),
    );
  }

  Widget _buildEmpty(_OrderTab tab) {
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      children: [
        const SizedBox(height: 120),
        AppEmpty(
          message: tab.key == 'all'
              ? '📭 لا توجد طلبات بعد\nابدأ التسوق الآن!'
              : '${tab.icon} لا توجد طلبات ${tab.label}',
          icon: Icons.receipt_long_outlined,
        ),
      ],
    );
  }

  Widget _buildList(List<OrderModel> orders, String tabKey) {
    return ListView.builder(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(12),
      itemCount: orders.length,
      itemBuilder: (_, i) => _buildSwipeableOrder(orders[i], tabKey),
    );
  }

  // ============================================================
  // Swipeable Order
  // ============================================================
  Widget _buildSwipeableOrder(OrderModel order, String tabKey) {
    final isProcessing = _processingIds.contains(order.id);
    final canCancel =
        order.status != 'cancelled' && order.status != 'delivered';

    if (canCancel) {
      return Dismissible(
        key: Key('order_${tabKey}_${order.id}'),
        direction: DismissDirection.horizontal,
        background: _swipeBackground(
          color: AppColors.warning,
          icon: Icons.cancel_outlined,
          label: 'إلغاء',
          alignment: Alignment.centerLeft,
          paddingSide: const EdgeInsets.only(left: 24),
        ),
        secondaryBackground: _swipeBackground(
          color: AppColors.error,
          icon: Icons.delete_outline_rounded,
          label: 'حذف',
          alignment: Alignment.centerRight,
          paddingSide: const EdgeInsets.only(right: 24),
        ),
        confirmDismiss: (direction) async {
          if (isProcessing) return false;
          if (direction == DismissDirection.startToEnd) {
            return await _confirm(
              'إلغاء الطلب',
              'هل تريد إلغاء الطلب #${order.id}؟',
              confirmText: 'إلغاء',
              confirmColor: AppColors.warning,
            );
          } else {
            return await _confirm(
              'حذف الطلب',
              'حذف الطلب #${order.id} نهائياً؟',
              confirmText: 'حذف',
              confirmColor: AppColors.error,
            );
          }
        },
        onDismissed: (direction) {
          if (direction == DismissDirection.startToEnd) {
            _cancelOrderSilently(order);
          } else {
            _deleteOrderSilently(order, tabKey);
          }
        },
        child: _orderCard(order, isProcessing: isProcessing, tabKey: tabKey),
      );
    }

    return Dismissible(
      key: Key('order_${tabKey}_${order.id}'),
      direction: DismissDirection.endToStart,
      background: _swipeBackground(
        color: AppColors.error,
        icon: Icons.delete_outline_rounded,
        label: 'حذف',
        alignment: Alignment.centerRight,
        paddingSide: const EdgeInsets.only(right: 24),
      ),
      confirmDismiss: (direction) async {
        if (isProcessing) return false;
        return await _confirm(
          'حذف الطلب',
          'حذف الطلب #${order.id} نهائياً؟',
          confirmText: 'حذف',
          confirmColor: AppColors.error,
        );
      },
      onDismissed: (_) => _deleteOrderSilently(order, tabKey),
      child: _orderCard(order, isProcessing: isProcessing, tabKey: tabKey),
    );
  }

  Widget _swipeBackground({
    required Color color,
    required IconData icon,
    required String label,
    required Alignment alignment,
    required EdgeInsets paddingSide,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: paddingSide,
      alignment: alignment,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(AppRadius.lg),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, color: Colors.white, size: 28),
          const SizedBox(height: 4),
          Text(
            label,
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w800,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _cancelOrderSilently(OrderModel order) async {
    setState(() {
      for (final key in _ordersByType.keys) {
        final list = _ordersByType[key];
        if (list == null) continue;
        final idx = list.indexWhere((o) => o.id == order.id);
        if (idx != -1) {
          list[idx] = list[idx].copyWith(status: 'cancelled');
        }
      }
    });

    final res = await OrderService.cancelOrder(order.id);
    if (!mounted) return;

    if (res['success'] == true) {
      _snack('✅ تم الإلغاء');
    } else {
      _snack('❌ ${res['message'] ?? 'فشل الإلغاء'}', isError: true);
      await _loadOrdersForTab('all', silent: true);
    }
  }

  Future<void> _deleteOrderSilently(OrderModel order, String tabKey) async {
    setState(() {
      for (final key in _ordersByType.keys) {
        _ordersByType[key]?.removeWhere((o) => o.id == order.id);
      }
    });

    final res = await OrderService.deleteOrder(order.id);
    if (!mounted) return;

    if (res['success'] == true) {
      _snack('✅ تم الحذف');
      await _loadCounts();
    } else {
      _snack('❌ ${res['message'] ?? 'فشل الحذف'}', isError: true);
      await _loadOrdersForTab(tabKey, silent: true);
    }
  }

  // ============================================================
  // Order Card
  // ============================================================
  Widget _orderCard(
    OrderModel order, {
    bool isProcessing = false,
    required String tabKey,
  }) {
    final items = _parseItems(order.items);

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        boxShadow: AppShadows.soft,
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        child: InkWell(
          borderRadius: BorderRadius.circular(AppRadius.lg),
          onTap: isProcessing
              ? null
              : () => _showOrderDetails(order, items, tabKey),
          onLongPress:
              isProcessing ? null : () => _showOptions(order, tabKey),
          child: Stack(
            children: [
              Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: _statusColor(order.status)
                                .withValues(alpha: 0.15),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            order.statusLabel,
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: _statusColor(order.status),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        if (order.orderType != 'product' ||
                            tabKey == 'all')
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(
                              color: _tabColor(order.orderType)
                                  .withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              _tabLabel(order.orderType),
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w700,
                                color: _tabColor(order.orderType),
                              ),
                            ),
                          ),
                        const Spacer(),
                        Text(
                          '#${order.id}',
                          style: AppTextStyles.h3.copyWith(
                            color: AppColors.primary,
                            fontSize: 14,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        const Icon(Icons.shopping_bag_outlined,
                            size: 16, color: AppColors.textSecondary),
                        const SizedBox(width: 6),
                        Text('${items.length} منتج',
                            style: AppTextStyles.caption),
                        const SizedBox(width: 14),
                        const Icon(Icons.location_on_outlined,
                            size: 16, color: AppColors.textSecondary),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            order.location.isEmpty
                                ? '—'
                                : order.location,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTextStyles.caption,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Text(
                          '${order.totalPrice.toStringAsFixed(0)} DA',
                          style: AppTextStyles.price
                              .copyWith(fontSize: 16),
                        ),
                        const Spacer(),
                        Text(
                          _formatDate(order.createdAt),
                          style: AppTextStyles.caption
                              .copyWith(fontSize: 10),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              if (isProcessing)
                Positioned.fill(
                  child: Container(
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.6),
                      borderRadius:
                          BorderRadius.circular(AppRadius.lg),
                    ),
                    alignment: Alignment.center,
                    child: const SizedBox(
                      width: 24,
                      height: 24,
                      child:
                          CircularProgressIndicator(strokeWidth: 2.5),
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
  // Repair Card
  // ============================================================
  Widget _buildRepairCard(RepairRequestModel repair) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        boxShadow: AppShadows.soft,
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        child: InkWell(
          borderRadius: BorderRadius.circular(AppRadius.lg),
          onTap: () => _showRepairDetails(repair),
          onLongPress: () => _showRepairOptions(repair),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: _repairStatusColor(repair.status)
                            .withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        repair.statusLabel,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: _repairStatusColor(repair.status),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: AppColors.repair.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: const Text(
                        '🔧 صيانة',
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          color: AppColors.repair,
                        ),
                      ),
                    ),
                    const Spacer(),
                    Text(
                      '#${repair.id}',
                      style: AppTextStyles.h3.copyWith(
                        color: AppColors.primary,
                        fontSize: 14,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Text(repair.deviceIcon,
                        style: const TextStyle(fontSize: 18)),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        '${repair.deviceType}${repair.deviceModel.isNotEmpty ? ' — ${repair.deviceModel}' : ''}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyles.title.copyWith(fontSize: 13),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    const Icon(Icons.description_outlined,
                        size: 14, color: AppColors.textSecondary),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        repair.issueDescription,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyles.caption.copyWith(fontSize: 12),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: AppColors.warning.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        repair.priorityLabel,
                        style: const TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          color: AppColors.warning,
                        ),
                      ),
                    ),
                    const Spacer(),
                    Text(
                      _formatDate(repair.createdAt),
                      style: AppTextStyles.caption.copyWith(fontSize: 10),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  String _tabLabel(String orderType) {
    switch (orderType) {
      case 'product':
        return '🛍️ متجر';
      case 'flexy':
        return '📱 فليكسي';
      case 'delivery':
        return '🚚 توصيل';
      case 'installment':
        return '💰 تقسيط';
      case 'repair':
        return '🔧 صيانة';
      default:
        return orderType;
    }
  }

  Color _tabColor(String orderType) {
    switch (orderType) {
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

  // ============================================================
  // Details Sheet
  // ============================================================
  void _showOrderDetails(
      OrderModel order, List<Map<String, dynamic>> items, String tabKey) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _OrderDetailsSheet(
        order: order,
        items: items,
        onCancel: () {
          Navigator.pop(context);
          _cancelOrder(order);
        },
        onDelete: () {
          Navigator.pop(context);
          _deleteOrder(order, tabKey);
        },
        onTrack: order.orderType == 'delivery'
            ? () {
                Navigator.pop(context);
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) =>
                        DeliveryTrackingScreen(order: order),
                  ),
                );
              }
            : null,
      ),
    );
  }
}

// ============================================================
// Order Tab Model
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

// ============================================================
// Order Details Sheet
// ============================================================
class _OrderDetailsSheet extends StatelessWidget {
  final OrderModel order;
  final List<Map<String, dynamic>> items;
  final VoidCallback onCancel;
  final VoidCallback onDelete;
  final VoidCallback? onTrack;

  const _OrderDetailsSheet({
    required this.order,
    required this.items,
    required this.onCancel,
    required this.onDelete,
    this.onTrack,
  });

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

  bool get _canCancel =>
      order.status != 'cancelled' && order.status != 'delivered';

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
      decoration: const BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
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
                Text('تفاصيل الطلب', style: AppTextStyles.h3),
                const Spacer(),
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: _statusColor(order.status)
                        .withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    order.statusLabel,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: _statusColor(order.status),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text('#${order.id}',
                style: AppTextStyles.caption.copyWith(fontSize: 12)),
            const SizedBox(height: 16),
            Text('📦 المنتجات', style: AppTextStyles.title),
            const SizedBox(height: 8),
            ...items.map(_itemRow),
            const SizedBox(height: 16),
            const Divider(height: 1),
            const SizedBox(height: 12),
            _infoRow(Icons.location_on_outlined, 'العنوان',
                order.location.isEmpty ? '—' : order.location),
            const SizedBox(height: 8),
            _infoRow(Icons.calendar_today_outlined, 'التاريخ',
                order.createdAt),
            const SizedBox(height: 12),
            const Divider(height: 1),
            const SizedBox(height: 12),
            Row(
              children: [
                Text('المجموع',
                    style: AppTextStyles.h3.copyWith(fontSize: 16)),
                const Spacer(),
                Text(
                  '${order.totalPrice.toStringAsFixed(0)} DA',
                  style: AppTextStyles.h3.copyWith(
                    color: AppColors.success,
                    fontSize: 20,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),

            if (onTrack != null) ...[
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: onTrack,
                  icon: const Icon(Icons.local_shipping_rounded, size: 18),
                  label: const Text('تتبع الطلب'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF26A69A),
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(AppRadius.md),
                    ),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                ),
              ),
              const SizedBox(height: 10),
            ],

            Row(
              children: [
                if (_canCancel)
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: onCancel,
                      icon: const Icon(Icons.cancel_outlined, size: 18),
                      label: const Text('إلغاء الطلب'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.warning,
                        side: const BorderSide(
                            color: AppColors.warning, width: 1.5),
                        shape: RoundedRectangleBorder(
                          borderRadius:
                              BorderRadius.circular(AppRadius.md),
                        ),
                        padding:
                            const EdgeInsets.symmetric(vertical: 12),
                      ),
                    ),
                  ),
                if (_canCancel) const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: onDelete,
                    icon: const Icon(Icons.delete_outline_rounded,
                        size: 18),
                    label: const Text('حذف'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.error,
                      side: const BorderSide(
                          color: AppColors.error, width: 1.5),
                      shape: RoundedRectangleBorder(
                        borderRadius:
                            BorderRadius.circular(AppRadius.md),
                      ),
                      padding:
                          const EdgeInsets.symmetric(vertical: 12),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }

  Widget _itemRow(Map<String, dynamic> item) {
    final name = item['name']?.toString() ?? '';
    final qty = item['qty'] ?? 1;
    final total = item['total'] ?? 0;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Container(
            padding:
                const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
              color: AppColors.success.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(6),
            ),
            child: Text('×$qty',
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: AppColors.success,
                )),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTextStyles.body.copyWith(fontSize: 13)),
          ),
          Text('$total DA',
              style: AppTextStyles.price.copyWith(fontSize: 13)),
        ],
      ),
    );
  }

  Widget _infoRow(IconData icon, String label, String value) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 16, color: AppColors.textSecondary),
        const SizedBox(width: 8),
        Text('$label:',
            style: AppTextStyles.caption.copyWith(fontSize: 12)),
        const SizedBox(width: 6),
        Expanded(
          child: Text(value,
              style: AppTextStyles.body.copyWith(fontSize: 12)),
        ),
      ],
    );
  }
}