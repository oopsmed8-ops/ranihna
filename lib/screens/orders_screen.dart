// lib/screens/orders_screen.dart

import 'dart:convert';
import 'package:flutter/material.dart';

import '../core/app_locale.dart';
import '../core/app_strings.dart';
import '../core/localized_text.dart';
import '../core/tracking_manager.dart';
import '../models/order_model.dart';
import '../models/product_model.dart';
import '../models/repair_request_model.dart';
import '../models/payment_request_model.dart';
import '../services/order_service.dart';
import '../services/repair_service.dart';
import '../services/payment_service.dart';
import '../services/store_service.dart';
import '../theme/app_colors.dart';
import '../theme/app_radius.dart';
import '../theme/app_shadows.dart';
import '../theme/app_text_styles.dart';
import '../widgets/common/app_empty.dart';
import '../widgets/common/app_error.dart';
import '../widgets/common/app_loader.dart';
import 'delivery_tracking_screen.dart';
import 'payment_details_screen.dart';
import 'order_details_screen.dart';
import 'repair_request_details_screen.dart';

/// ============================================================
/// OrdersScreen — قائمة الطلبات الموحّدة
/// ============================================================
///
/// ✅ v1.5 — cache للمنتجات لتسريع OrderDetailsScreen
/// ✅ v1.4 — Immediate actions (لا await في onDismissed)
/// ✅ v1.3 — منع تكرار طلب الدفع في تبويب "الكل"
/// ✅ v2.0 — order_code فريد + ترجمة كاملة + Dark Mode
///           + أيقونات Material بدلاً من الإيموجي
///           + إزالة OrderReferenceChip من البطاقات
class OrdersScreen extends StatefulWidget {
  const OrdersScreen({super.key});

  @override
  State<OrdersScreen> createState() => _OrdersScreenState();
}

class _OrdersScreenState extends State<OrdersScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabCtrl;

  List<_OrderTab> get _tabs => const [
    _OrderTab(key: 'all', label: '', icon: Icons.receipt_long_rounded),
    _OrderTab(key: 'product', label: '', icon: Icons.shopping_bag_rounded),
    _OrderTab(key: 'flexy', label: '', icon: Icons.phone_android_rounded),
    _OrderTab(key: 'delivery', label: '', icon: Icons.local_shipping_rounded),
    _OrderTab(
      key: 'installment',
      label: '',
      icon: Icons.account_balance_wallet_rounded,
    ),
    _OrderTab(key: 'repair', label: '', icon: Icons.build_circle_rounded),
    _OrderTab(key: 'payment', label: '', icon: Icons.payments_rounded),
  ];

  final Map<String, List<OrderModel>> _ordersByType = {};
  final Map<String, List<RepairRequestModel>> _repairsByType = {};
  final Map<String, List<PaymentRequestModel>> _paymentsByType = {};
  final Map<String, bool> _loadingByType = {};
  final Map<String, int> _counts = {};

  /// ✅ v1.5 — cache للمنتجات
  final Map<int, ProductModel> _productCache = {};

  bool _initialLoad = true;
  String? _error;
  final Set<String> _processingKeys = {};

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
      if (!_repairsByType.containsKey('repair')) _loadRepairs();
    } else if (tab.key == 'payment') {
      if (!_paymentsByType.containsKey('payment')) _loadPayments();
    } else {
      if (!_ordersByType.containsKey(tab.key)) _loadOrdersForTab(tab.key);
    }
  }

  // ============================================================
  // Tab Label Helper (مترجمة)
  // ============================================================
  String _tabLabel(String key) {
    switch (key) {
      case 'all':
        return AppStrings.t('الكل', 'All', 'Tous');
      case 'product':
        return AppStrings.t('متجر', 'Store', 'Boutique');
      case 'flexy':
        return AppStrings.t('فليكسي', 'Flexy', 'Flexy');
      case 'delivery':
        return AppStrings.t('توصيل', 'Delivery', 'Livraison');
      case 'installment':
        return AppStrings.t('تقسيط', 'Installments', 'Échelonnement');
      case 'repair':
        return AppStrings.t('صيانة', 'Repair', 'Réparation');
      case 'payment':
        return AppStrings.t('دفع', 'Payment', 'Paiement');
      default:
        return key;
    }
  }

  // ============================================================
  // Load
  // ============================================================
  Future<void> _initialLoadAll() async {
    setState(() {
      _initialLoad = true;
      _error = null;
    });

    await _loadCounts();
    await _loadOrdersForTab('all');
    await _preloadOrderProducts();

    if (!mounted) return;
    setState(() => _initialLoad = false);

    TrackingManager.trackScreen('OrdersScreen');

    for (final tab in _tabs) {
      if (tab.key == 'all') continue;
      if (tab.key == 'repair') {
        _loadRepairs(silent: true);
      } else if (tab.key == 'payment') {
        _loadPayments(silent: true);
      } else {
        _loadOrdersForTab(tab.key, silent: true);
      }
    }
  }

  Future<void> _loadCounts() async {
    final counts = await OrderService.fetchOrdersCount();
    if (!mounted) return;

    try {
      final repairs = await RepairService.fetchMyRequests();
      counts['repair'] = repairs.length;

      final payments = await PaymentService.fetchMyRequests();
      counts['payment'] = payments.length;

      final regularCount =
          (counts['product'] ?? 0) +
          (counts['flexy'] ?? 0) +
          (counts['delivery'] ?? 0) +
          (counts['installment'] ?? 0);
      counts['all'] = regularCount + repairs.length + payments.length;
    } catch (_) {}

    if (!mounted) return;
    setState(() {
      _counts.clear();
      _counts.addAll(counts);
    });
  }

  Future<void> _loadOrdersForTab(String type, {bool silent = false}) async {
    if (!silent) setState(() => _loadingByType[type] = true);

    if (type == 'all') {
      final results = await Future.wait([
        OrderService.fetchMyOrders(),
        RepairService.fetchMyRequests(),
        PaymentService.fetchMyRequests(),
      ]);

      final rawOrders = results[0] as List<OrderModel>;
      final orders = rawOrders.where((o) => o.orderType != 'payment').toList();

      final repairs = results[1] as List<RepairRequestModel>;
      final payments = results[2] as List<PaymentRequestModel>;

      if (!mounted) return;

      setState(() {
        _ordersByType[type] = orders;
        _repairsByType[type] = repairs;
        _paymentsByType[type] = payments;
        _loadingByType[type] = false;

        _counts['repair'] = repairs.length;
        _counts['payment'] = payments.length;
        final regularCount =
            (_counts['product'] ?? 0) +
            (_counts['flexy'] ?? 0) +
            (_counts['delivery'] ?? 0) +
            (_counts['installment'] ?? 0);
        _counts['all'] = regularCount + repairs.length + payments.length;
      });

      if (!silent) {
        final counts = await OrderService.fetchOrdersCount();
        if (!mounted) return;
        setState(() {
          _counts.clear();
          _counts.addAll(counts);
          _counts['repair'] = repairs.length;
          _counts['payment'] = payments.length;
          final regCount =
              (counts['product'] ?? 0) +
              (counts['flexy'] ?? 0) +
              (counts['delivery'] ?? 0) +
              (counts['installment'] ?? 0);
          _counts['all'] = regCount + repairs.length + payments.length;
        });
      }
      return;
    }

    final orders = await OrderService.fetchMyOrders(type: type);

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

  Future<void> _loadRepairs({bool silent = false}) async {
    if (!silent) setState(() => _loadingByType['repair'] = true);

    final repairs = await RepairService.fetchMyRequests();

    if (!mounted) return;
    setState(() {
      _repairsByType['repair'] = repairs;
      _loadingByType['repair'] = false;
    });
  }

  Future<void> _loadPayments({bool silent = false}) async {
    if (!silent) setState(() => _loadingByType['payment'] = true);

    final payments = await PaymentService.fetchMyRequests();

    if (!mounted) return;
    setState(() {
      _paymentsByType['payment'] = payments;
      _loadingByType['payment'] = false;
    });
  }

  // ============================================================
  // Preload product info
  // ============================================================
  Future<void> _preloadOrderProducts() async {
    try {
      final Set<int> ids = {};
      for (final list in _ordersByType.values) {
        for (final order in list) {
          for (final item in _parseItems(order.items)) {
            final pid = _extractProductId(item);
            if (pid != null && pid > 0) ids.add(pid);
          }
        }
      }

      if (ids.isEmpty) return;

      final idList = ids.toList();
      const batchSize = 5;

      for (int i = 0; i < idList.length; i += batchSize) {
        final batch = idList.sublist(
          i,
          (i + batchSize > idList.length) ? idList.length : i + batchSize,
        );

        await Future.wait(
          batch.map((id) async {
            if (_productCache.containsKey(id)) return;
            try {
              final product = await StoreService.fetchProductById(id);
              if (product != null && mounted) {
                _productCache[id] = product;
              }
            } catch (_) {}
          }),
        );

        if (!mounted) return;
      }

      if (mounted) setState(() {});
    } catch (_) {}
  }

  int? _extractProductId(Map<String, dynamic> item) {
    final raw = item['id'] ?? item['product_id'];
    if (raw is int) return raw;
    if (raw is num) return raw.toInt();
    return int.tryParse('$raw');
  }

  Future<void> _refreshCurrentTab() async {
    final tab = _tabs[_tabCtrl.index];
    if (tab.key == 'repair') {
      await Future.wait([_loadCounts(), _loadRepairs()]);
    } else if (tab.key == 'payment') {
      await Future.wait([_loadCounts(), _loadPayments()]);
    } else {
      await Future.wait([_loadCounts(), _loadOrdersForTab(tab.key)]);
    }
  }

  // ============================================================
  // Immediate actions
  // ============================================================
  void _removeOrderFromLists(int orderId) {
    for (final key in _ordersByType.keys) {
      _ordersByType[key]?.removeWhere((o) => o.id == orderId);
    }
  }

  Future<void> _cancelOrderImmediate(OrderModel order) async {
    final backup = List<OrderModel>.from(_ordersByType['all'] ?? []);

    setState(() {
      _removeOrderFromLists(order.id);
    });

    final res = await OrderService.cancelOrder(order.id);

    if (!mounted) return;

    if (res['success'] == true) {
      _snack(
        AppStrings.t(
          '✅ تم إلغاء الطلب',
          '✅ Order cancelled',
          '✅ Commande annulée',
        ),
        isError: false,
      );
      _loadCounts();
    } else {
      setState(() {
        _ordersByType['all'] = backup;
      });
      _snack(
        res['message']?.toString() ??
            AppStrings.t(
              '❌ فشل الإلغاء',
              '❌ Cancellation failed',
              '❌ Échec de l’annulation',
            ),
        isError: true,
      );
    }
  }

  Future<void> _deleteOrderImmediate(OrderModel order) async {
    final backup = List<OrderModel>.from(_ordersByType['all'] ?? []);

    setState(() {
      _removeOrderFromLists(order.id);
    });

    final res = await OrderService.userDeleteOrder(order.id);

    if (!mounted) return;

    if (res['success'] == true) {
      _snack(
        AppStrings.t('🗑️ تم الحذف', '🗑️ Deleted', '🗑️ Supprimé'),
        isError: false,
      );
      _loadCounts();
    } else {
      setState(() {
        _ordersByType['all'] = backup;
      });
      _snack(
        res['message']?.toString() ??
            AppStrings.t(
              '❌ فشل الحذف',
              '❌ Delete failed',
              '❌ Échec de la suppression',
            ),
        isError: true,
      );
    }
  }

  void _removeRepairFromLists(int repairId) {
    for (final key in _repairsByType.keys) {
      _repairsByType[key]?.removeWhere((r) => r.id == repairId);
    }
  }

  Future<void> _cancelRepairImmediate(RepairRequestModel repair) async {
    final backup = List<RepairRequestModel>.from(_repairsByType['all'] ?? []);

    setState(() {
      _removeRepairFromLists(repair.id);
    });

    final res = await RepairService.cancelRequest(repair.id);

    if (!mounted) return;

    if (res['success'] == true) {
      _snack(
        AppStrings.t(
          '✅ تم إلغاء الطلب',
          '✅ Request cancelled',
          '✅ Demande annulée',
        ),
        isError: false,
      );
      _loadCounts();
    } else {
      setState(() {
        _repairsByType['all'] = backup;
      });
      _snack(
        res['message']?.toString() ??
            AppStrings.t(
              '❌ فشل الإلغاء',
              '❌ Cancellation failed',
              '❌ Échec de l’annulation',
            ),
        isError: true,
      );
    }
  }

  Future<void> _deleteRepairImmediate(RepairRequestModel repair) async {
    final backup = List<RepairRequestModel>.from(_repairsByType['all'] ?? []);

    setState(() {
      _removeRepairFromLists(repair.id);
    });

    final res = await RepairService.userDeleteRequest(repair.id);

    if (!mounted) return;

    if (res['success'] == true) {
      _snack(
        AppStrings.t('🗑️ تم الحذف', '🗑️ Deleted', '🗑️ Supprimé'),
        isError: false,
      );
      _loadCounts();
    } else {
      setState(() {
        _repairsByType['all'] = backup;
      });
      _snack(
        res['message']?.toString() ??
            AppStrings.t(
              '❌ فشل الحذف',
              '❌ Delete failed',
              '❌ Échec de la suppression',
            ),
        isError: true,
      );
    }
  }

  void _removePaymentFromLists(int paymentId) {
    for (final key in _paymentsByType.keys) {
      _paymentsByType[key]?.removeWhere((p) => p.id == paymentId);
    }
  }

  Future<void> _cancelPaymentImmediate(PaymentRequestModel payment) async {
    final backup = List<PaymentRequestModel>.from(_paymentsByType['all'] ?? []);

    setState(() {
      _removePaymentFromLists(payment.id);
    });

    final res = await PaymentService.userCancelRequest(payment.id);

    if (!mounted) return;

    if (res['success'] == true) {
      _snack(
        AppStrings.t('✅ تم الإلغاء', '✅ Cancelled', '✅ Annulé'),
        isError: false,
      );
      _loadCounts();
    } else {
      setState(() {
        _paymentsByType['all'] = backup;
      });
      _snack(
        res['message']?.toString() ??
            AppStrings.t(
              '❌ فشل الإلغاء',
              '❌ Cancellation failed',
              '❌ Échec de l’annulation',
            ),
        isError: true,
      );
    }
  }

  Future<void> _deletePaymentImmediate(PaymentRequestModel payment) async {
    final backup = List<PaymentRequestModel>.from(_paymentsByType['all'] ?? []);

    setState(() {
      _removePaymentFromLists(payment.id);
    });

    final res = await PaymentService.userDeleteRequest(payment.id);

    if (!mounted) return;

    if (res['success'] == true) {
      _snack(
        AppStrings.t('🗑️ تم الحذف', '🗑️ Deleted', '🗑️ Supprimé'),
        isError: false,
      );
      _loadCounts();
    } else {
      setState(() {
        _paymentsByType['all'] = backup;
      });
      _snack(
        res['message']?.toString() ??
            AppStrings.t(
              '❌ فشل الحذف',
              '❌ Delete failed',
              '❌ Échec de la suppression',
            ),
        isError: true,
      );
    }
  }

  // ============================================================
  // Actions from Options Sheet
  // ============================================================
  Future<void> _cancelOrder(OrderModel order) async {
    final ok = await _confirm(
      AppStrings.t('إلغاء الطلب', 'Cancel order', 'Annuler la commande'),
      AppStrings.t(
        'هل تريد إلغاء هذا الطلب؟',
        'Do you want to cancel this order?',
        'Voulez-vous annuler cette commande ?',
      ),
      confirmText: AppStrings.t('تأكيد', 'Confirm', 'Confirmer'),
      confirmColor: AppColors.warning,
    );
    if (!ok) return;

    setState(() => _processingKeys.add('order-${order.id}'));

    final res = await OrderService.cancelOrder(order.id);

    if (!mounted) return;
    setState(() => _processingKeys.remove('order-${order.id}'));

    if (res['success'] == true) {
      setState(() {
        for (final key in _ordersByType.keys) {
          final list = _ordersByType[key];
          if (list == null) continue;
          final i = list.indexWhere((o) => o.id == order.id);
          if (i != -1) list[i] = list[i].copyWith(status: 'cancelled');
        }
      });
      _snack(
        AppStrings.t(
          '✅ تم إلغاء الطلب',
          '✅ Order cancelled',
          '✅ Commande annulée',
        ),
        isError: false,
      );
    } else {
      _snack(
        res['message']?.toString() ??
            AppStrings.t(
              '❌ فشل الإلغاء',
              '❌ Cancellation failed',
              '❌ Échec de l’annulation',
            ),
        isError: true,
      );
    }
  }

  Future<void> _deleteOrder(OrderModel order) async {
    final ok = await _confirm(
      AppStrings.t('حذف الطلب', 'Delete order', 'Supprimer la commande'),
      AppStrings.t(
        'سيختفي الطلب من قائمتك.\nسيتم إشعار الإدارة بذلك.',
        'The order will disappear from your list.\nAdmin will be notified.',
        'La commande disparaîtra de votre liste.\nL’administrateur sera notifié.',
      ),
      confirmText: AppStrings.t('حذف', 'Delete', 'Supprimer'),
      confirmColor: AppColors.error,
    );
    if (!ok) return;

    setState(() => _processingKeys.add('order-${order.id}'));

    final res = await OrderService.userDeleteOrder(order.id);

    if (!mounted) return;
    setState(() => _processingKeys.remove('order-${order.id}'));

    if (res['success'] == true) {
      setState(() {
        _removeOrderFromLists(order.id);
      });
      _snack(
        AppStrings.t('🗑️ تم الحذف', '🗑️ Deleted', '🗑️ Supprimé'),
        isError: false,
      );
      await _loadCounts();
    } else {
      _snack(
        res['message']?.toString() ??
            AppStrings.t(
              '❌ فشل الحذف',
              '❌ Delete failed',
              '❌ Échec de la suppression',
            ),
        isError: true,
      );
    }
  }

  Future<void> _cancelRepair(RepairRequestModel repair) async {
    final ok = await _confirm(
      AppStrings.t('إلغاء الطلب', 'Cancel request', 'Annuler la demande'),
      AppStrings.t(
        'هل تريد إلغاء طلب الصيانة؟',
        'Do you want to cancel this repair request?',
        'Voulez-vous annuler cette demande de réparation ?',
      ),
      confirmText: AppStrings.t('تأكيد', 'Confirm', 'Confirmer'),
      confirmColor: AppColors.warning,
    );
    if (!ok) return;

    setState(() => _processingKeys.add('repair-${repair.id}'));

    final res = await RepairService.cancelRequest(repair.id);

    if (!mounted) return;
    setState(() => _processingKeys.remove('repair-${repair.id}'));

    if (res['success'] == true) {
      setState(() {
        for (final key in _repairsByType.keys) {
          final list = _repairsByType[key];
          if (list == null) continue;
          final i = list.indexWhere((r) => r.id == repair.id);
          if (i != -1) list[i] = list[i].copyWith(status: 'cancelled');
        }
      });
      _snack(
        AppStrings.t(
          '✅ تم إلغاء الطلب',
          '✅ Request cancelled',
          '✅ Demande annulée',
        ),
        isError: false,
      );
    } else {
      _snack(
        res['message']?.toString() ??
            AppStrings.t(
              '❌ فشل الإلغاء',
              '❌ Cancellation failed',
              '❌ Échec de l’annulation',
            ),
        isError: true,
      );
    }
  }

  Future<void> _deleteRepair(RepairRequestModel repair) async {
    final ok = await _confirm(
      AppStrings.t('حذف الطلب', 'Delete request', 'Supprimer la demande'),
      AppStrings.t(
        'سيختفي الطلب من قائمتك.\nسيتم إشعار الإدارة بذلك.',
        'The request will disappear from your list.\nAdmin will be notified.',
        'La demande disparaîtra de votre liste.\nL’administrateur sera notifié.',
      ),
      confirmText: AppStrings.t('حذف', 'Delete', 'Supprimer'),
      confirmColor: AppColors.error,
    );
    if (!ok) return;

    setState(() => _processingKeys.add('repair-${repair.id}'));

    final res = await RepairService.userDeleteRequest(repair.id);

    if (!mounted) return;
    setState(() => _processingKeys.remove('repair-${repair.id}'));

    if (res['success'] == true) {
      setState(() {
        _removeRepairFromLists(repair.id);
      });
      _snack(
        AppStrings.t('🗑️ تم الحذف', '🗑️ Deleted', '🗑️ Supprimé'),
        isError: false,
      );
      await _loadCounts();
    } else {
      _snack(
        res['message']?.toString() ??
            AppStrings.t(
              '❌ فشل الحذف',
              '❌ Delete failed',
              '❌ Échec de la suppression',
            ),
        isError: true,
      );
    }
  }

  Future<void> _cancelPayment(PaymentRequestModel payment) async {
    if (!payment.isPending) return;

    final ok = await _confirm(
      AppStrings.t('إلغاء الطلب', 'Cancel payment', 'Annuler le paiement'),
      AppStrings.t(
        'هل تريد إلغاء طلب الدفع؟',
        'Do you want to cancel this payment request?',
        'Voulez-vous annuler cette demande de paiement ?',
      ),
      confirmText: AppStrings.t('تأكيد', 'Confirm', 'Confirmer'),
      confirmColor: AppColors.warning,
    );
    if (!ok) return;

    setState(() => _processingKeys.add('payment-${payment.id}'));

    final res = await PaymentService.userCancelRequest(payment.id);

    if (!mounted) return;
    setState(() => _processingKeys.remove('payment-${payment.id}'));

    if (res['success'] == true) {
      setState(() {
        for (final key in _paymentsByType.keys) {
          final list = _paymentsByType[key];
          if (list == null) continue;
          final i = list.indexWhere((p) => p.id == payment.id);
          if (i != -1) {
            list[i] = list[i].copyWith(status: 'cancelled');
          }
        }
      });
      _snack(
        AppStrings.t('✅ تم الإلغاء', '✅ Cancelled', '✅ Annulé'),
        isError: false,
      );
    } else {
      _snack(
        res['message']?.toString() ??
            AppStrings.t(
              '❌ فشل الإلغاء',
              '❌ Cancellation failed',
              '❌ Échec de l’annulation',
            ),
        isError: true,
      );
    }
  }

  Future<void> _deletePayment(PaymentRequestModel payment) async {
    final ok = await _confirm(
      AppStrings.t('حذف الطلب', 'Delete payment', 'Supprimer le paiement'),
      AppStrings.t(
        'سيختفي الطلب من قائمتك.\nسيتم إشعار الإدارة بذلك.',
        'The request will disappear from your list.\nAdmin will be notified.',
        'La demande disparaîtra de votre liste.\nL’administrateur sera notifié.',
      ),
      confirmText: AppStrings.t('حذف', 'Delete', 'Supprimer'),
      confirmColor: AppColors.error,
    );
    if (!ok) return;

    setState(() => _processingKeys.add('payment-${payment.id}'));

    final res = await PaymentService.userDeleteRequest(payment.id);

    if (!mounted) return;
    setState(() => _processingKeys.remove('payment-${payment.id}'));

    if (res['success'] == true) {
      setState(() {
        _removePaymentFromLists(payment.id);
      });
      _snack(
        AppStrings.t('🗑️ تم الحذف', '🗑️ Deleted', '🗑️ Supprimé'),
        isError: false,
      );
      await _loadCounts();
    } else {
      _snack(
        res['message']?.toString() ??
            AppStrings.t(
              '❌ فشل الحذف',
              '❌ Delete failed',
              '❌ Échec de la suppression',
            ),
        isError: true,
      );
    }
  }

  // ============================================================
  // Navigation
  // ============================================================
  Future<void> _openOrderDetails(OrderModel order, String tabKey) async {
    if (order.orderType == 'delivery') {
      await Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => DeliveryTrackingScreen(order: order)),
      );
    } else {
      await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => OrderDetailsScreen(
            order: order,
            productCache: Map<int, ProductModel>.from(_productCache),
          ),
        ),
      );
    }
    if (!mounted) return;
    await _refreshCurrentTab();
  }

  Future<void> _openRepairDetails(RepairRequestModel repair) async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => RepairRequestDetailsScreen(
          request: repair,
          onChanged: () {
            _loadRepairs(silent: true);
            _loadOrdersForTab('all', silent: true);
            _loadCounts();
          },
        ),
      ),
    );
    if (!mounted) return;
    await _refreshCurrentTab();
  }

  Future<void> _openPaymentDetails(PaymentRequestModel payment) async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => PaymentDetailsScreen(request: payment)),
    );
    if (!mounted) return;
    await _loadPayments(silent: true);
  }

  // ============================================================
  // Options sheets
  // ============================================================
  void _showOrderOptions(OrderModel order, String tabKey) {
    final canCancel =
        order.status != 'cancelled' && order.status != 'delivered';

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (_) => _OptionsSheet(
        title: _orderTypeLabel(order.orderType),
        subtitle: order.displayReference,
        items: [
          if (canCancel)
            _OptionItem(
              icon: Icons.cancel_outlined,
              color: AppColors.warning,
              title: AppStrings.t('إلغاء الطلب', 'Cancel order', 'Annuler'),
              subtitle: AppStrings.t(
                'تغيير حالة الطلب إلى ملغي',
                'Mark order as cancelled',
                'Marquer la commande comme annulée',
              ),
              onTap: () {
                Navigator.pop(context);
                _cancelOrder(order);
              },
            ),
          _OptionItem(
            icon: Icons.delete_outline_rounded,
            color: AppColors.error,
            title: AppStrings.t('حذف الطلب', 'Delete order', 'Supprimer'),
            subtitle: AppStrings.t(
              'إخفاؤه من قائمتك',
              'Hide from your list',
              'Masquer de votre liste',
            ),
            onTap: () {
              Navigator.pop(context);
              _deleteOrder(order);
            },
          ),
        ],
      ),
    );
  }

  void _showRepairOptions(RepairRequestModel repair) {
    final canCancel = repair.canCancel;

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (_) => _OptionsSheet(
        title: AppStrings.t(
          'طلب صيانة',
          'Repair request',
          'Demande de réparation',
        ),
        subtitle: repair.displayReference,
        items: [
          _OptionItem(
            icon: Icons.info_outline_rounded,
            color: AppColors.primary,
            title: AppStrings.t(
              'عرض التفاصيل',
              'View details',
              'Voir les détails',
            ),
            subtitle: AppStrings.t(
              'كل المعلومات والمرفقات',
              'All info and attachments',
              'Toutes les informations et pièces jointes',
            ),
            onTap: () {
              Navigator.pop(context);
              _openRepairDetails(repair);
            },
          ),
          if (canCancel)
            _OptionItem(
              icon: Icons.cancel_outlined,
              color: AppColors.warning,
              title: AppStrings.t('إلغاء الطلب', 'Cancel request', 'Annuler'),
              subtitle: AppStrings.t(
                'قبل اكتمال العمل',
                'Before work is completed',
                'Avant la fin des travaux',
              ),
              onTap: () {
                Navigator.pop(context);
                _cancelRepair(repair);
              },
            ),
          _OptionItem(
            icon: Icons.delete_outline_rounded,
            color: AppColors.error,
            title: AppStrings.t('حذف الطلب', 'Delete request', 'Supprimer'),
            subtitle: AppStrings.t(
              'إخفاؤه من قائمتك',
              'Hide from your list',
              'Masquer de votre liste',
            ),
            onTap: () {
              Navigator.pop(context);
              _deleteRepair(repair);
            },
          ),
        ],
      ),
    );
  }

  void _showPaymentOptions(PaymentRequestModel payment) {
    final canCancel = payment.isPending;

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (_) => _OptionsSheet(
        title: AppStrings.t(
          'طلب دفع',
          'Payment request',
          'Demande de paiement',
        ),
        subtitle: payment.orderCode.isNotEmpty
            ? payment.orderCode
            : '#${payment.id}',
        items: [
          _OptionItem(
            icon: Icons.info_outline_rounded,
            color: AppColors.primary,
            title: AppStrings.t(
              'عرض التفاصيل',
              'View details',
              'Voir les détails',
            ),
            subtitle: AppStrings.t(
              'كل المعلومات',
              'All information',
              'Toutes les informations',
            ),
            onTap: () {
              Navigator.pop(context);
              _openPaymentDetails(payment);
            },
          ),
          if (canCancel)
            _OptionItem(
              icon: Icons.cancel_outlined,
              color: AppColors.warning,
              title: AppStrings.t('إلغاء الطلب', 'Cancel payment', 'Annuler'),
              subtitle: AppStrings.t(
                'قبل المراجعة',
                'Before review',
                'Avant la révision',
              ),
              onTap: () {
                Navigator.pop(context);
                _cancelPayment(payment);
              },
            ),
          _OptionItem(
            icon: Icons.delete_outline_rounded,
            color: AppColors.error,
            title: AppStrings.t('حذف الطلب', 'Delete payment', 'Supprimer'),
            subtitle: AppStrings.t(
              'إخفاؤه من قائمتك',
              'Hide from your list',
              'Masquer de votre liste',
            ),
            onTap: () {
              Navigator.pop(context);
              _deletePayment(payment);
            },
          ),
        ],
      ),
    );
  }

  // ============================================================
  // Helpers
  // ============================================================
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
            child: LText(AppStrings.back),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: confirmColor),
            child: Text(
              confirmText,
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
    return res ?? false;
  }

  void _snack(String msg, {required bool isError}) {
    if (!mounted) return;
    final scheme = Theme.of(context).colorScheme;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        behavior: SnackBarBehavior.floating,
        backgroundColor: isError
            ? AppColors.error
            : scheme.surfaceContainerHighest,
        duration: const Duration(seconds: 2),
      ),
    );
  }

  List<Map<String, dynamic>> _parseItems(String raw) {
    if (raw.isEmpty) return [];
    try {
      final decoded = jsonDecode(raw);
      if (decoded is List) {
        return decoded.map((e) => Map<String, dynamic>.from(e as Map)).toList();
      }
    } catch (_) {}
    return [];
  }

  String _formatDate(String raw) {
    if (raw.isEmpty) return '';
    try {
      final dt = DateTime.parse(raw.replaceFirst(' ', 'T'));
      return '${dt.day.toString().padLeft(2, '0')}/'
          '${dt.month.toString().padLeft(2, '0')}/'
          '${dt.year}';
    } catch (_) {
      return raw.length >= 10 ? raw.substring(0, 10) : raw;
    }
  }

  DateTime _parseDateTime(String? raw) {
    if (raw == null || raw.isEmpty) return DateTime(2000);
    try {
      return DateTime.parse(raw.replaceFirst(' ', 'T'));
    } catch (_) {
      return DateTime(2000);
    }
  }

  Color _statusColor(BuildContext context, String s) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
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
      case 'failed':
        return isDark ? const Color(0xFFEF9A9A) : AppColors.error;
      default:
        return Theme.of(context).colorScheme.onSurfaceVariant;
    }
  }

  String _statusLabel(String s) {
    switch (s) {
      case 'pending':
        return AppStrings.orderStatusPending;
      case 'confirmed':
        return AppStrings.orderStatusConfirmed;
      case 'processing':
        return AppStrings.orderStatusProcessing;
      case 'delivered':
        return AppStrings.orderStatusDelivered;
      case 'cancelled':
        return AppStrings.orderStatusCancelled;
      case 'in_progress':
        return AppStrings.auto('قيد التنفيذ');
      case 'completed':
        return AppStrings.auto('مكتمل');
      case 'failed':
        return AppStrings.auto('فشل');
      default:
        return AppStrings.auto(s);
    }
  }

  Color _typeColor(BuildContext context, String type) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    switch (type) {
      case 'product':
        return isDark ? const Color(0xFFFF8A8A) : AppColors.store;
      case 'flexy':
        return isDark ? const Color(0xFF6CD3EC) : AppColors.flexy;
      case 'delivery':
        return isDark ? const Color(0xFF4DD0C1) : const Color(0xFF26A69A);
      case 'installment':
        return isDark ? const Color(0xFFC58AE0) : const Color(0xFFBA68C8);
      case 'repair':
        return isDark ? const Color(0xFF72DED4) : AppColors.repair;
      case 'payment':
        return isDark ? const Color(0xFFB39DDB) : const Color(0xFF7E57C2);
      default:
        return Theme.of(context).colorScheme.primary;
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

  String _orderTypeLabel(String type) {
    switch (type) {
      case 'product':
        return AppStrings.orderTypeProduct;
      case 'flexy':
        return AppStrings.orderTypeFlexy;
      case 'delivery':
        return AppStrings.orderTypeDelivery;
      case 'installment':
        return AppStrings.orderTypeInstallment;
      case 'repair':
        return AppStrings.orderTypeRepair;
      case 'payment':
        return AppStrings.orderTypePayment;
      default:
        return AppStrings.auto(type);
    }
  }

  // ============================================================
  // Build
  // ============================================================
  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Directionality(
      textDirection: AppLocaleController.instance.direction,
      child: Scaffold(
        backgroundColor: scheme.surface,
        appBar: AppBar(
          title: LText(
            AppStrings.orders,
            style: TextStyle(
              fontWeight: FontWeight.w900,
              color: scheme.onSurface,
            ),
          ),
          backgroundColor: scheme.surface,
          foregroundColor: scheme.onSurface,
          surfaceTintColor: Colors.transparent,
          elevation: 0,
          iconTheme: IconThemeData(color: scheme.onSurface),
          bottom: PreferredSize(
            preferredSize: const Size.fromHeight(49),
            child: Column(
              children: [
                Container(
                  height: 1,
                  color: scheme.outlineVariant.withValues(alpha: 0.4),
                ),
                Container(
                  color: scheme.surface,
                  child: TabBar(
                    controller: _tabCtrl,
                    isScrollable: true,
                    tabAlignment: TabAlignment.start,
                    labelColor: scheme.primary,
                    unselectedLabelColor: scheme.onSurfaceVariant,
                    indicatorColor: scheme.primary,
                    indicatorWeight: 3,
                    indicatorSize: TabBarIndicatorSize.tab,
                    dividerColor: Colors.transparent,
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
              ],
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
      ),
    );
  }

  // ============================================================
  // Tab Widget — أيقونة Material
  // ============================================================
  Widget _buildTab(_OrderTab tab) {
    final count = _counts[tab.key] ?? 0;
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final selected = _tabCtrl.index == _tabs.indexOf(tab);

    return Tab(
      height: 48,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              tab.icon,
              size: 16,
              color: selected ? scheme.primary : scheme.onSurfaceVariant,
            ),
            const SizedBox(width: 6),
            Flexible(child: Text(_tabLabel(tab.key), maxLines: 1, overflow: TextOverflow.ellipsis,)),
            if (count > 0) ...[
              const SizedBox(width: 6),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                constraints: const BoxConstraints(minWidth: 18),
                decoration: BoxDecoration(
                  color: selected
                      ? scheme.primary.withValues(alpha: 0.15)
                      : scheme.surfaceContainerHighest.withValues(
                          alpha: isDark ? 0.55 : 0.90,
                        ),
                  borderRadius: BorderRadius.circular(999),
                ),
                alignment: Alignment.center,
                child: Text(
                  '$count',
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                    color: selected ? scheme.primary : scheme.onSurfaceVariant,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  // ============================================================
  // Tab View Router
  // ============================================================
  Widget _buildTabView(_OrderTab tab) {
    if (tab.key == 'repair') return _buildRepairTabView(tab);
    if (tab.key == 'payment') return _buildPaymentTabView(tab);

    final isLoading = _loadingByType[tab.key] ?? false;

    if (tab.key == 'all') {
      final orders = _ordersByType['all'] ?? [];
      final repairs = _repairsByType['all'] ?? [];
      final payments = _paymentsByType['all'] ?? [];

      if (isLoading && orders.isEmpty && repairs.isEmpty && payments.isEmpty) {
        return const AppLoader();
      }

      if (orders.isEmpty && repairs.isEmpty && payments.isEmpty) {
        return RefreshIndicator(
          color: AppColors.orders,
          onRefresh: _refreshCurrentTab,
          child: _buildEmpty(tab),
        );
      }

      final mixed = <_MixedItem>[];
      for (final o in orders) {
        mixed.add(_MixedItem.order(o));
      }
      for (final r in repairs) {
        mixed.add(_MixedItem.repair(r));
      }
      for (final p in payments) {
        mixed.add(_MixedItem.payment(p));
      }

      mixed.sort((a, b) {
        final da = _parseDateTime(a.dateString);
        final db = _parseDateTime(b.dateString);
        return db.compareTo(da);
      });

      return RefreshIndicator(
        color: AppColors.orders,
        onRefresh: _refreshCurrentTab,
        child: ListView.builder(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(12),
          itemCount: mixed.length,
          itemBuilder: (_, i) {
            final m = mixed[i];
            if (m.isRepair) return _buildRepairCard(m.repair!);
            if (m.isPayment) return _buildPaymentCard(m.payment!);
            return _buildOrderCard(m.order!, 'all');
          },
        ),
      );
    }

    final orders = _ordersByType[tab.key] ?? [];
    if (isLoading && orders.isEmpty) return const AppLoader();

    return RefreshIndicator(
      color: AppColors.orders,
      onRefresh: _refreshCurrentTab,
      child: orders.isEmpty
          ? _buildEmpty(tab)
          : ListView.builder(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(12),
              itemCount: orders.length,
              itemBuilder: (_, i) => _buildOrderCard(orders[i], tab.key),
            ),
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

  Widget _buildPaymentTabView(_OrderTab tab) {
    final isLoading = _loadingByType['payment'] ?? false;
    final payments = _paymentsByType['payment'] ?? [];

    if (isLoading && payments.isEmpty) return const AppLoader();

    return RefreshIndicator(
      color: AppColors.primary,
      onRefresh: _refreshCurrentTab,
      child: payments.isEmpty
          ? _buildEmpty(tab)
          : ListView.builder(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(12),
              itemCount: payments.length,
              itemBuilder: (_, i) => _buildPaymentCard(payments[i]),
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
              ? '${AppStrings.emptyOrders}\n${AppStrings.startShopping}'
              : '${_tabLabel(tab.key)} — ${AppStrings.t("لا توجد طلبات", "No orders", "Aucune commande")}',
          icon: Icons.receipt_long_outlined,
        ),
      ],
    );
  }

  // ============================================================
  // Order Card
  // ============================================================
  Widget _buildOrderCard(OrderModel order, String tabKey) {
    final isProcessing = _processingKeys.contains('order-${order.id}');
    final canCancel =
        order.status != 'cancelled' && order.status != 'delivered';

    return Dismissible(
      key: Key('order_${tabKey}_${order.id}'),
      direction: canCancel
          ? DismissDirection.horizontal
          : DismissDirection.endToStart,

      background: canCancel
          ? _swipeBg(
              color: AppColors.warning,
              icon: Icons.cancel_outlined,
              label: AppStrings.t('إلغاء', 'Cancel', 'Annuler'),
              alignment: Alignment.centerLeft,
              padding: const EdgeInsets.only(left: 24),
            )
          : Container(color: Colors.transparent),

      secondaryBackground: _swipeBg(
        color: AppColors.error,
        icon: Icons.delete_outline_rounded,
        label: AppStrings.t('حذف', 'Delete', 'Supprimer'),
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 24),
      ),

      confirmDismiss: (direction) async {
        if (isProcessing) return false;
        if (direction == DismissDirection.startToEnd && canCancel) {
          return await _confirm(
            AppStrings.t('إلغاء الطلب', 'Cancel order', 'Annuler la commande'),
            AppStrings.t(
              'هل تريد إلغاء هذا الطلب؟',
              'Do you want to cancel this order?',
              'Voulez-vous annuler cette commande ?',
            ),
            confirmText: AppStrings.t('تأكيد', 'Confirm', 'Confirmer'),
            confirmColor: AppColors.warning,
          );
        }
        return await _confirm(
          AppStrings.t('حذف الطلب', 'Delete order', 'Supprimer'),
          AppStrings.t(
            'سيختفي الطلب من قائمتك.\nسيتم إشعار الإدارة بذلك.',
            'The order will disappear from your list.\nAdmin will be notified.',
            'La commande disparaîtra de votre liste.\nL’administrateur sera notifié.',
          ),
          confirmText: AppStrings.t('حذف', 'Delete', 'Supprimer'),
          confirmColor: AppColors.error,
        );
      },

      onDismissed: (direction) {
        if (direction == DismissDirection.startToEnd && canCancel) {
          _cancelOrderImmediate(order);
        } else {
          _deleteOrderImmediate(order);
        }
      },

      child: _orderCardBody(order, isProcessing: isProcessing, tabKey: tabKey),
    );
  }

  Widget _orderCardBody(
    OrderModel order, {
    required bool isProcessing,
    required String tabKey,
  }) {
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final items = _parseItems(order.items);
    final typeColor = _typeColor(context, order.orderType);
    final statusColor = _statusColor(context, order.status);
    final typeLabel = _orderTypeLabel(order.orderType);

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: scheme.surface,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(
          color: scheme.outlineVariant.withValues(alpha: isDark ? 0.30 : 0.65),
        ),
        boxShadow: isDark ? null : AppShadows.soft,
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        child: InkWell(
          borderRadius: BorderRadius.circular(AppRadius.lg),
          onTap: isProcessing ? null : () => _openOrderDetails(order, tabKey),
          onLongPress: isProcessing
              ? null
              : () => _showOrderOptions(order, tabKey),
          child: Stack(
            children: [
              Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(AppRadius.lg),
                  border: BorderDirectional(
                    start: BorderSide(color: typeColor, width: 4),
                  ),
                ),
                padding: const EdgeInsets.fromLTRB(15, 15, 15, 14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // ─── Row 1: Icon + Type + Status ───
                    Row(
                      children: [
                        Container(
                          width: 42,
                          height: 42,
                          decoration: BoxDecoration(
                            color: typeColor.withValues(
                              alpha: isDark ? 0.18 : 0.12,
                            ),
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Icon(
                            _typeIcon(order.orderType),
                            color: typeColor,
                            size: 21,
                          ),
                        ),
                        const SizedBox(width: 11),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              LText(
                                typeLabel,
                                style: TextStyle(
                                  color: typeColor,
                                  fontWeight: FontWeight.w900,
                                  fontSize: 14,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Row(
                                children: [
                                  Icon(
                                    Icons.calendar_today_rounded,
                                    size: 11,
                                    color: scheme.onSurfaceVariant,
                                  ),
                                  const SizedBox(width: 4),
                                  Expanded(
                                    child: Text(
                                      _formatDate(order.createdAt),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        color: scheme.onSurfaceVariant,
                                        fontSize: 11,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 9,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: statusColor.withValues(
                              alpha: isDark ? 0.20 : 0.12,
                            ),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: LText(
                            _statusLabel(order.status),
                            style: TextStyle(
                              color: statusColor,
                              fontWeight: FontWeight.w800,
                              fontSize: 10.5,
                            ),
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 14),

                    // ─── Info Strip ───
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: scheme.surfaceContainerHighest.withValues(
                          alpha: isDark ? 0.30 : 0.58,
                        ),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            Icons.shopping_bag_outlined,
                            size: 18,
                            color: scheme.onSurfaceVariant,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              '${items.length} ${AppStrings.orderProductsCount}',
                              style: TextStyle(
                                color: scheme.onSurface,
                                fontWeight: FontWeight.w700,
                                fontSize: 12,
                              ),
                            ),
                          ),
                          Text(
                            '${order.totalPrice.toStringAsFixed(0)} DA',
                            style: TextStyle(
                              color: scheme.primary,
                              fontWeight: FontWeight.w900,
                              fontSize: 16,
                            ),
                          ),
                        ],
                      ),
                    ),

                    if (order.location.trim().isNotEmpty) ...[
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Icon(
                            Icons.location_on_outlined,
                            size: 16,
                            color: scheme.onSurfaceVariant,
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              order.location,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: scheme.onSurfaceVariant,
                                fontSize: 11.5,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],

                    const SizedBox(height: 12),

                    // ─── View + Swipe hint ───
                    Row(
                      children: [
                        Icon(
                          Icons.chevron_left_rounded,
                          size: 18,
                          color: scheme.onSurfaceVariant,
                        ),
                        const SizedBox(width: 3),
                        LText(
                          AppStrings.view,
                          style: TextStyle(
                            color: scheme.primary,
                            fontWeight: FontWeight.w800,
                            fontSize: 12,
                          ),
                        ),
                        const Spacer(),
                        if (canCancelOrder(order))
                          Icon(
                            Icons.swipe_rounded,
                            size: 15,
                            color: scheme.onSurfaceVariant,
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
                      color: scheme.surface.withValues(alpha: 0.82),
                      borderRadius: BorderRadius.circular(AppRadius.lg),
                    ),
                    alignment: Alignment.center,
                    child: const SizedBox(
                      width: 25,
                      height: 25,
                      child: CircularProgressIndicator(strokeWidth: 2.5),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  bool canCancelOrder(OrderModel o) =>
      o.status != 'cancelled' && o.status != 'delivered';

  // ============================================================
  // Repair Card
  // ============================================================
  Widget _buildRepairCard(RepairRequestModel repair) {
    final isProcessing = _processingKeys.contains('repair-${repair.id}');
    final canCancel = repair.canCancel;
    final hasMedia = repair.media.isNotEmpty;
    final mediaCount = repair.media.length;

    return Dismissible(
      key: Key('repair_${repair.id}'),
      direction: canCancel
          ? DismissDirection.horizontal
          : DismissDirection.endToStart,

      background: canCancel
          ? _swipeBg(
              color: AppColors.warning,
              icon: Icons.cancel_outlined,
              label: AppStrings.t('إلغاء', 'Cancel', 'Annuler'),
              alignment: Alignment.centerLeft,
              padding: const EdgeInsets.only(left: 24),
            )
          : Container(color: Colors.transparent),

      secondaryBackground: _swipeBg(
        color: AppColors.error,
        icon: Icons.delete_outline_rounded,
        label: AppStrings.t('حذف', 'Delete', 'Supprimer'),
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 24),
      ),

      confirmDismiss: (direction) async {
        if (isProcessing) return false;
        if (direction == DismissDirection.startToEnd && canCancel) {
          return await _confirm(
            AppStrings.t('إلغاء الطلب', 'Cancel request', 'Annuler'),
            AppStrings.t(
              'هل تريد إلغاء طلب الصيانة؟',
              'Do you want to cancel this repair request?',
              'Voulez-vous annuler cette demande ?',
            ),
            confirmText: AppStrings.t('تأكيد', 'Confirm', 'Confirmer'),
            confirmColor: AppColors.warning,
          );
        }
        return await _confirm(
          AppStrings.t('حذف الطلب', 'Delete request', 'Supprimer'),
          AppStrings.t(
            'سيختفي الطلب من قائمتك.\nسيتم إشعار الإدارة بذلك.',
            'The request will disappear from your list.\nAdmin will be notified.',
            'La demande disparaîtra de votre liste.\nL’administrateur sera notifié.',
          ),
          confirmText: AppStrings.t('حذف', 'Delete', 'Supprimer'),
          confirmColor: AppColors.error,
        );
      },

      onDismissed: (direction) {
        if (direction == DismissDirection.startToEnd && canCancel) {
          _cancelRepairImmediate(repair);
        } else {
          _deleteRepairImmediate(repair);
        }
      },

      child: _repairCardBody(
        repair,
        isProcessing: isProcessing,
        hasMedia: hasMedia,
        mediaCount: mediaCount,
      ),
    );
  }

  Widget _repairCardBody(
    RepairRequestModel repair, {
    required bool isProcessing,
    required bool hasMedia,
    required int mediaCount,
  }) {
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final typeColor = _typeColor(context, 'repair');
    final statusColor = _statusColor(context, repair.status);

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: scheme.surface,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(
          color: scheme.outlineVariant.withValues(alpha: isDark ? 0.30 : 0.65),
        ),
        boxShadow: isDark ? null : AppShadows.soft,
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        child: InkWell(
          borderRadius: BorderRadius.circular(AppRadius.lg),
          onTap: isProcessing ? null : () => _openRepairDetails(repair),
          onLongPress: isProcessing ? null : () => _showRepairOptions(repair),
          child: Stack(
            children: [
              Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(AppRadius.lg),
                  border: BorderDirectional(
                    start: BorderSide(color: typeColor, width: 4),
                  ),
                ),
                padding: const EdgeInsets.fromLTRB(15, 15, 15, 14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // ─── Row 1 ───
                    Row(
                      children: [
                        Container(
                          width: 42,
                          height: 42,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: typeColor.withValues(
                              alpha: isDark ? 0.18 : 0.12,
                            ),
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Text(
                            repair.deviceIcon,
                            style: const TextStyle(fontSize: 20),
                          ),
                        ),
                        const SizedBox(width: 11),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  LText(
                                    AppStrings.t(
                                      'طلب صيانة',
                                      'Repair request',
                                      'Demande de réparation',
                                    ),
                                    style: TextStyle(
                                      color: typeColor,
                                      fontWeight: FontWeight.w900,
                                      fontSize: 14,
                                    ),
                                  ),
                                  if (hasMedia) ...[
                                    const SizedBox(width: 6),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 6,
                                        vertical: 2,
                                      ),
                                      decoration: BoxDecoration(
                                        color: AppColors.info.withValues(
                                          alpha: isDark ? 0.20 : 0.12,
                                        ),
                                        borderRadius: BorderRadius.circular(
                                          999,
                                        ),
                                      ),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          const Icon(
                                            Icons.attach_file_rounded,
                                            size: 10,
                                            color: AppColors.info,
                                          ),
                                          const SizedBox(width: 3),
                                          Flexible(child: Text(
                                            '$mediaCount', maxLines: 1, overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(
                                              color: AppColors.info,
                                              fontSize: 9.5,
                                              fontWeight: FontWeight.w800,
                                            ),
                                          )),
                                        ],
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                              const SizedBox(height: 4),
                              Row(
                                children: [
                                  Icon(
                                    Icons.calendar_today_rounded,
                                    size: 11,
                                    color: scheme.onSurfaceVariant,
                                  ),
                                  const SizedBox(width: 4),
                                  Expanded(
                                    child: Text(
                                      _formatDate(repair.createdAt),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        color: scheme.onSurfaceVariant,
                                        fontSize: 11,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 9,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: statusColor.withValues(
                              alpha: isDark ? 0.20 : 0.12,
                            ),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: LText(
                            repair.statusLabel,
                            style: TextStyle(
                              color: statusColor,
                              fontWeight: FontWeight.w800,
                              fontSize: 10.5,
                            ),
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 14),

                    // ─── Device Info ───
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: scheme.surfaceContainerHighest.withValues(
                          alpha: isDark ? 0.30 : 0.58,
                        ),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            Icons.phone_android_rounded,
                            size: 18,
                            color: scheme.onSurfaceVariant,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              '${repair.deviceType}'
                              '${repair.deviceModel.isNotEmpty ? ' • ${repair.deviceModel}' : ''}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: scheme.onSurface,
                                fontWeight: FontWeight.w700,
                                fontSize: 12,
                              ),
                            ),
                          ),
                          if (repair.serviceName?.isNotEmpty == true)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: typeColor.withValues(
                                  alpha: isDark ? 0.18 : 0.10,
                                ),
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: Text(
                                repair.serviceName!,
                                style: TextStyle(
                                  color: typeColor,
                                  fontSize: 10,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),

                    if (repair.issueDescription.isNotEmpty) ...[
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Icon(
                            Icons.description_outlined,
                            size: 14,
                            color: scheme.onSurfaceVariant,
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              repair.issueDescription,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: scheme.onSurfaceVariant,
                                fontSize: 11.5,
                                height: 1.4,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],

                    const SizedBox(height: 12),

                    Row(
                      children: [
                        Icon(
                          Icons.chevron_left_rounded,
                          size: 18,
                          color: scheme.onSurfaceVariant,
                        ),
                        const SizedBox(width: 3),
                        LText(
                          AppStrings.t(
                            'عرض التفاصيل',
                            'View details',
                            'Voir les détails',
                          ),
                          style: TextStyle(
                            color: scheme.primary,
                            fontWeight: FontWeight.w800,
                            fontSize: 12,
                          ),
                        ),
                        const Spacer(),
                        if (canCancelRepair(repair))
                          Icon(
                            Icons.swipe_rounded,
                            size: 15,
                            color: scheme.onSurfaceVariant,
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
                      color: scheme.surface.withValues(alpha: 0.82),
                      borderRadius: BorderRadius.circular(AppRadius.lg),
                    ),
                    alignment: Alignment.center,
                    child: const SizedBox(
                      width: 25,
                      height: 25,
                      child: CircularProgressIndicator(strokeWidth: 2.5),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  bool canCancelRepair(RepairRequestModel r) => r.canCancel;

  // ============================================================
  // Payment Card
  // ============================================================
  Widget _buildPaymentCard(PaymentRequestModel payment) {
    final isProcessing = _processingKeys.contains('payment-${payment.id}');
    final canCancel = payment.isPending;
    final color = _statusColor(context, payment.status);

    return Dismissible(
      key: Key('payment_${payment.id}'),
      direction: canCancel
          ? DismissDirection.horizontal
          : DismissDirection.endToStart,

      background: canCancel
          ? _swipeBg(
              color: AppColors.warning,
              icon: Icons.cancel_outlined,
              label: AppStrings.t('إلغاء', 'Cancel', 'Annuler'),
              alignment: Alignment.centerLeft,
              padding: const EdgeInsets.only(left: 24),
            )
          : Container(color: Colors.transparent),

      secondaryBackground: _swipeBg(
        color: AppColors.error,
        icon: Icons.delete_outline_rounded,
        label: AppStrings.t('حذف', 'Delete', 'Supprimer'),
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 24),
      ),

      confirmDismiss: (direction) async {
        if (isProcessing) return false;
        if (direction == DismissDirection.startToEnd && canCancel) {
          return await _confirm(
            AppStrings.t('إلغاء الطلب', 'Cancel payment', 'Annuler'),
            AppStrings.t(
              'هل تريد إلغاء طلب الدفع؟',
              'Do you want to cancel this payment request?',
              'Voulez-vous annuler cette demande de paiement ?',
            ),
            confirmText: AppStrings.t('تأكيد', 'Confirm', 'Confirmer'),
            confirmColor: AppColors.warning,
          );
        }
        return await _confirm(
          AppStrings.t('حذف الطلب', 'Delete payment', 'Supprimer'),
          AppStrings.t(
            'سيختفي الطلب من قائمتك.\nسيتم إشعار الإدارة بذلك.',
            'The request will disappear from your list.\nAdmin will be notified.',
            'La demande disparaîtra de votre liste.\nL’administrateur sera notifié.',
          ),
          confirmText: AppStrings.t('حذف', 'Delete', 'Supprimer'),
          confirmColor: AppColors.error,
        );
      },

      onDismissed: (direction) {
        if (direction == DismissDirection.startToEnd && canCancel) {
          _cancelPaymentImmediate(payment);
        } else {
          _deletePaymentImmediate(payment);
        }
      },

      child: _paymentCardBody(
        payment,
        isProcessing: isProcessing,
        color: color,
        canCancel: canCancel,
      ),
    );
  }

  Widget _paymentCardBody(
    PaymentRequestModel payment, {
    required bool isProcessing,
    required Color color,
    required bool canCancel,
  }) {
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final typeColor = _typeColor(context, 'payment');
    final hasReceipt = payment.hasReceipt;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: scheme.surface,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(
          color: scheme.outlineVariant.withValues(alpha: isDark ? 0.30 : 0.65),
        ),
        boxShadow: isDark ? null : AppShadows.soft,
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        child: InkWell(
          borderRadius: BorderRadius.circular(AppRadius.lg),
          onTap: isProcessing ? null : () => _openPaymentDetails(payment),
          onLongPress: isProcessing ? null : () => _showPaymentOptions(payment),
          child: Stack(
            children: [
              Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(AppRadius.lg),
                  border: BorderDirectional(
                    start: BorderSide(color: typeColor, width: 4),
                  ),
                ),
                padding: const EdgeInsets.fromLTRB(15, 15, 15, 14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // ─── Row 1 ───
                    Row(
                      children: [
                        Container(
                          width: 42,
                          height: 42,
                          decoration: BoxDecoration(
                            color: typeColor.withValues(
                              alpha: isDark ? 0.18 : 0.12,
                            ),
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Icon(
                            Icons.payments_rounded,
                            color: typeColor,
                            size: 21,
                          ),
                        ),
                        const SizedBox(width: 11),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  LText(
                                    AppStrings.t(
                                      'طلب دفع',
                                      'Payment',
                                      'Paiement',
                                    ),
                                    style: TextStyle(
                                      color: typeColor,
                                      fontWeight: FontWeight.w900,
                                      fontSize: 14,
                                    ),
                                  ),
                                  if (hasReceipt) ...[
                                    const SizedBox(width: 6),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 6,
                                        vertical: 2,
                                      ),
                                      decoration: BoxDecoration(
                                        color: AppColors.info.withValues(
                                          alpha: isDark ? 0.20 : 0.12,
                                        ),
                                        borderRadius: BorderRadius.circular(
                                          999,
                                        ),
                                      ),
                                      child: const Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Icon(
                                            Icons.attach_file_rounded,
                                            size: 10,
                                            color: AppColors.info,
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                              const SizedBox(height: 4),
                              Row(
                                children: [
                                  Icon(
                                    Icons.calendar_today_rounded,
                                    size: 11,
                                    color: scheme.onSurfaceVariant,
                                  ),
                                  const SizedBox(width: 4),
                                  Expanded(
                                    child: Text(
                                      _formatDate(payment.createdAt),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        color: scheme.onSurfaceVariant,
                                        fontSize: 11,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 9,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: color.withValues(
                              alpha: isDark ? 0.20 : 0.12,
                            ),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: LText(
                            payment.statusLabel,
                            style: TextStyle(
                              color: color,
                              fontWeight: FontWeight.w800,
                              fontSize: 10.5,
                            ),
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 14),

                    // ─── Amount + Method ───
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: scheme.surfaceContainerHighest.withValues(
                          alpha: isDark ? 0.30 : 0.58,
                        ),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            Icons.attach_money_rounded,
                            size: 20,
                            color: scheme.onSurfaceVariant,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  '${payment.amount.toStringAsFixed(0)} DA',
                                  style: TextStyle(
                                    color: scheme.primary,
                                    fontWeight: FontWeight.w900,
                                    fontSize: 16,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  payment.paymentMethodLabel,
                                  style: TextStyle(
                                    color: scheme.onSurfaceVariant,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          if (payment.purposeLabel.isNotEmpty)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: typeColor.withValues(
                                  alpha: isDark ? 0.18 : 0.10,
                                ),
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: Text(
                                payment.purposeLabel,
                                style: TextStyle(
                                  color: typeColor,
                                  fontSize: 10,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 12),

                    Row(
                      children: [
                        Icon(
                          Icons.chevron_left_rounded,
                          size: 18,
                          color: scheme.onSurfaceVariant,
                        ),
                        const SizedBox(width: 3),
                        LText(
                          AppStrings.view,
                          style: TextStyle(
                            color: scheme.primary,
                            fontWeight: FontWeight.w800,
                            fontSize: 12,
                          ),
                        ),
                        const Spacer(),
                        if (canCancel)
                          Icon(
                            Icons.swipe_rounded,
                            size: 15,
                            color: scheme.onSurfaceVariant,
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
                      color: scheme.surface.withValues(alpha: 0.82),
                      borderRadius: BorderRadius.circular(AppRadius.lg),
                    ),
                    alignment: Alignment.center,
                    child: const SizedBox(
                      width: 25,
                      height: 25,
                      child: CircularProgressIndicator(strokeWidth: 2.5),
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
  // Swipe background helper
  // ============================================================
  Widget _swipeBg({
    required Color color,
    required IconData icon,
    required String label,
    required Alignment alignment,
    required EdgeInsets padding,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: padding,
      alignment: alignment,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(AppRadius.lg),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, color: Colors.white, size: 26),
          const SizedBox(height: 3),
          Text(
            label,
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w800,
              fontSize: 11,
            ),
          ),
        ],
      ),
    );
  }
}

// ============================================================
// Tab Model
// ============================================================
class _OrderTab {
  final String key;
  final String label;
  final IconData icon;

  const _OrderTab({required this.key, required this.label, required this.icon});
}

// ============================================================
// Mixed Item
// ============================================================
class _MixedItem {
  final OrderModel? order;
  final RepairRequestModel? repair;
  final PaymentRequestModel? payment;

  _MixedItem.order(OrderModel o) : order = o, repair = null, payment = null;

  _MixedItem.repair(RepairRequestModel r)
    : order = null,
      repair = r,
      payment = null;

  _MixedItem.payment(PaymentRequestModel p)
    : order = null,
      repair = null,
      payment = p;

  bool get isRepair => repair != null;
  bool get isOrder => order != null;
  bool get isPayment => payment != null;

  String get dateString {
    if (isOrder) return order!.createdAt;
    if (isRepair) return repair!.createdAt;
    return payment!.createdAt;
  }
}

// ============================================================
// Options Sheet
// ============================================================
class _OptionsSheet extends StatelessWidget {
  final String title;
  final String subtitle;
  final List<_OptionItem> items;

  const _OptionsSheet({
    required this.title,
    required this.subtitle,
    required this.items,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12),
      decoration: BoxDecoration(
        color: scheme.surface,
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(AppRadius.xxl),
        ),
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 44,
              height: 4,
              margin: const EdgeInsets.only(bottom: 14),
              decoration: BoxDecoration(
                color: scheme.outlineVariant,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          title,
                          style: AppTextStyles.title.copyWith(
                            fontSize: 15,
                            color: scheme.onSurface,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          subtitle,
                          style: TextStyle(
                            color: scheme.onSurfaceVariant,
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                            letterSpacing: 0.3,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Divider(
              height: 1,
              color: scheme.outlineVariant.withValues(alpha: 0.4),
            ),
            ...items.map((it) => _buildTile(context, scheme, it)),
            const SizedBox(height: 6),
          ],
        ),
      ),
    );
  }

  Widget _buildTile(BuildContext context, ColorScheme scheme, _OptionItem it) {
    return ListTile(
      leading: Container(
        width: 40,
        height: 40,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: it.color.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Icon(it.icon, color: it.color, size: 20),
      ),
      title: Text(
        it.title,
        style: TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w700,
          color: it.color == AppColors.error
              ? AppColors.error
              : scheme.onSurface,
        ),
      ),
      subtitle: Text(
        it.subtitle,
        style: TextStyle(
          fontSize: 11.5,
          color: scheme.onSurfaceVariant,
          fontWeight: FontWeight.w500,
        ),
      ),
      onTap: it.onTap,
    );
  }
}

class _OptionItem {
  final IconData icon;
  final Color color;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _OptionItem({
    required this.icon,
    required this.color,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });
}
