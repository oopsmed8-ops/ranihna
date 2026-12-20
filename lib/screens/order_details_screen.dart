// lib/screens/order_details_screen.dart

import 'dart:convert';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/app_locale.dart';
import '../core/app_strings.dart';
import '../core/localized_text.dart';
import '../core/recent_products_cache.dart';
import '../models/order_model.dart';
import '../models/product_model.dart';
import '../services/order_service.dart';
import '../services/store_service.dart';
import '../theme/app_colors.dart';
import '../theme/app_radius.dart';
import '../theme/app_shadows.dart';
import 'product_details_screen.dart';

import 'package:test_flutter/widgets/common/safe_row.dart';
/// ============================================================
/// OrderDetailsScreen — تفاصيل الطلب
/// ============================================================
///
/// ✅ v2.3 — حل مضمون لعرض المنتج في التقسيط:
///           1) RecentProductsCache (محلي — الأولوية القصوى)
///           2) جلب بـ product_id من السيرفر
///           3) بحث بالاسم من كل منتجات السيرفر
///           + عرض مخصّص لكل نوع + Dark Mode + ترجمة كاملة
class OrderDetailsScreen extends StatefulWidget {
  final OrderModel order;
  final Map<int, ProductModel>? productCache;

  const OrderDetailsScreen({super.key, required this.order, this.productCache});

  @override
  State<OrderDetailsScreen> createState() => _OrderDetailsScreenState();
}

class _OrderDetailsScreenState extends State<OrderDetailsScreen> {
  late OrderModel _order;

  bool _loadingOrder = true;
  bool _loadingProducts = false;

  final Map<int, ProductModel> _productsMap = {};

  bool _cancelling = false;
  bool _deleting = false;

  static const double _gap = 12;

  @override
  void initState() {
    super.initState();
    _order = widget.order;

    final cache = widget.productCache;
    if (cache != null && cache.isNotEmpty) {
      _productsMap.addAll(cache);
    }

    _loadOrderDetails();
  }

  // ============================================================
  // Load
  // ============================================================
  Future<void> _loadOrderDetails() async {
    setState(() {
      _loadingOrder = true;
      _loadingProducts = false;
    });

    try {
      final raw = await OrderService.fetchOrderDetails(_order.id);
      if (raw != null && mounted) {
        _order = OrderModel.fromJson(raw);
      }
    } catch (_) {}

    if (mounted) setState(() => _loadingOrder = false);

    await _loadProducts();
  }

  /// ✅ v2.3 — سلسلة البحث ثلاثية المستويات
  Future<void> _loadProducts() async {
    final ids = _extractProductIds();

    if (mounted) setState(() => _loadingProducts = true);

    try {
      // ═══════════════════════════════════════════════════════════
      // ① RecentProductsCache (الأولوية القصوى)
      // ═══════════════════════════════════════════════════════════
      if (_isInstallment) {
        final details = _order.details;
        final productTitle =
            details['product_title']?.toString() ??
            details['product_name']?.toString() ??
            '';
        final productId = _parseId(details['product_id']);

        // ①.a بحث بـ ID
        if (productId != null && productId > 0) {
          final cached = await RecentProductsCache.findById(productId);
          if (cached != null) {
            _productsMap[productId] = _productFromCache(cached);
          }
        }

        // ①.b بحث بالاسم
        if (productTitle.isNotEmpty &&
            _findProductByName(productTitle) == null) {
          final cached = await RecentProductsCache.findByName(productTitle);
          if (cached != null) {
            final cid = _parseId(cached['id']) ?? 0;
            if (cid > 0) {
              _productsMap[cid] = _productFromCache(cached);
            }
          }
        }
      }

      // ═══════════════════════════════════════════════════════════
      // ② من السيرفر بـ IDs
      // ═══════════════════════════════════════════════════════════
      if (ids.isNotEmpty) {
        final missing = ids
            .where((id) => !_productsMap.containsKey(id))
            .toList();
        if (missing.isNotEmpty) {
          try {
            final map = await StoreService.fetchProductsByIds(missing);
            _productsMap.addAll(map);
          } catch (_) {}
        }
      }

      // ═══════════════════════════════════════════════════════════
      // ③ fallback: بحث بالاسم في كل منتجات السيرفر
      // ═══════════════════════════════════════════════════════════
      if (_isInstallment) {
        final details = _order.details;
        final productTitle =
            details['product_title']?.toString() ??
            details['product_name']?.toString() ??
            '';

        if (productTitle.isNotEmpty &&
            _findProductByName(productTitle) == null) {
          try {
            final all = await StoreService.fetchAllProducts();
            for (final p in all) {
              if (p.name == productTitle) {
                _productsMap[p.id] = p;
                break;
              }
            }
          } catch (_) {}
        }
      }

      if (mounted) setState(() => _loadingProducts = false);
    } catch (_) {
      if (mounted) setState(() => _loadingProducts = false);
    }
  }

  /// ✅ v2.3 — بناء ProductModel من cache
  ProductModel _productFromCache(Map<String, dynamic> c) {
    return ProductModel(
      id: _parseId(c['id']) ?? 0,
      name: c['name']?.toString() ?? '',
      description: '',
      price: (c['price'] is num) ? (c['price'] as num).toDouble() : 0,
      imageUrl: c['image_url']?.toString() ?? '',
      category: '',
      // ✅ v2.3 — قيمة افتراضية موجبة لعرض المنتج بشكل عادي
      // (الكمية الحقيقية تُجلب من السيرفر عند فتح التفاصيل)
      stock: 999,
      isFeatured: false,
    );
  }

  /// استخراج IDs من items + details
  List<int> _extractProductIds() {
    final ids = <int>{};

    for (final item in _items()) {
      final id = item['id'] ?? item['product_id'];
      final parsed = _parseId(id);
      if (parsed != null && parsed > 0) {
        ids.add(parsed);
      }
    }

    final detId = _parseId(_order.details['product_id']);
    if (detId != null && detId > 0) {
      ids.add(detId);
    }

    return ids.toList();
  }

  /// البحث بالاسم
  ProductModel? _findProductByName(String name) {
    if (name.isEmpty) return null;
    for (final p in _productsMap.values) {
      if (p.name == name) return p;
    }
    return null;
  }

  // ============================================================
  // Data helpers
  // ============================================================
  List<Map<String, dynamic>> _items() {
    try {
      final value = jsonDecode(_order.items);
      if (value is List) {
        return value
            .whereType<Map>()
            .map((e) => Map<String, dynamic>.from(e))
            .toList();
      }
    } catch (_) {}
    return [];
  }

  bool get _isInstallment => _order.orderType == 'installment';

  bool get _isStoreOrder =>
      _order.orderType == 'product' || _order.orderType.isEmpty;

  bool get _isTimelineApplicable =>
      _order.orderType != 'payment' &&
      _order.orderType != 'flexy' &&
      _order.orderType != 'delivery';

  Color _typeColor(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    switch (_order.orderType) {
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
        return isDark ? const Color(0xFFFF8A8A) : AppColors.store;
    }
  }

  IconData _typeIcon() {
    switch (_order.orderType) {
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
        return Icons.shopping_bag_rounded;
    }
  }

  String _typeLabel() => AppStrings.orderType(_order.orderType);
  String _statusLabel() => AppStrings.orderStatus(_order.status);

  Color _statusColor(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    switch (_order.status) {
      case 'pending':
        return isDark ? const Color(0xFFFFB74D) : AppColors.pending;
      case 'confirmed':
        return isDark ? const Color(0xFF64B5F6) : AppColors.confirmed;
      case 'processing':
        return isDark ? const Color(0xFFBA68C8) : AppColors.processing;
      case 'delivered':
        return isDark ? const Color(0xFF81C784) : AppColors.delivered;
      case 'cancelled':
        return isDark ? const Color(0xFFEF9A9A) : AppColors.cancelled;
      default:
        return Theme.of(context).colorScheme.onSurfaceVariant;
    }
  }

  bool get _canCancel =>
      _order.status != 'cancelled' && _order.status != 'delivered';

  String _formatDateTime(String raw) {
    if (raw.isEmpty) return '—';
    try {
      final dt = DateTime.parse(raw.replaceFirst(' ', 'T'));
      return '${dt.day.toString().padLeft(2, '0')}/'
          '${dt.month.toString().padLeft(2, '0')}/'
          '${dt.year} • '
          '${dt.hour.toString().padLeft(2, '0')}:'
          '${dt.minute.toString().padLeft(2, '0')}';
    } catch (_) {
      return raw;
    }
  }

  String _elapsedLabel() {
    if (_order.createdAt.isEmpty) return '';

    try {
      final dt = DateTime.parse(_order.createdAt.replaceFirst(' ', 'T'));
      final diff = DateTime.now().difference(dt);

      if (diff.isNegative || diff.inSeconds < 60) {
        return AppStrings.t('الآن', 'Just now', 'À l’instant');
      }

      final minutes = diff.inMinutes;
      if (minutes < 60) {
        if (minutes == 1) {
          return AppStrings.t('منذ دقيقة', 'A minute ago', 'Il y a une minute');
        }
        if (minutes == 2) {
          return AppStrings.t(
            'منذ دقيقتين',
            '2 minutes ago',
            'Il y a 2 minutes',
          );
        }
        return AppStrings.t(
          'منذ $minutes دقيقة',
          '$minutes minutes ago',
          'Il y a $minutes minutes',
        );
      }

      final hours = diff.inHours;
      if (hours < 24) {
        if (hours == 1) {
          return AppStrings.t('منذ ساعة', 'An hour ago', 'Il y a une heure');
        }
        if (hours == 2) {
          return AppStrings.t('منذ ساعتين', '2 hours ago', 'Il y a 2 heures');
        }
        return AppStrings.t(
          'منذ $hours ساعة',
          '$hours hours ago',
          'Il y a $hours heures',
        );
      }

      final days = diff.inDays;
      if (days < 30) {
        if (days == 1) {
          return AppStrings.t('منذ يوم', 'A day ago', 'Il y a un jour');
        }
        if (days == 2) {
          return AppStrings.t('منذ يومين', '2 days ago', 'Il y a 2 jours');
        }
        return AppStrings.t(
          'منذ $days يوم',
          '$days days ago',
          'Il y a $days jours',
        );
      }

      if (days < 365) {
        final months = (days / 30).floor();
        if (months == 1) {
          return AppStrings.t('منذ شهر', 'A month ago', 'Il y a un mois');
        }
        return AppStrings.t(
          'منذ $months شهر',
          '$months months ago',
          'Il y a $months mois',
        );
      }

      final years = (days / 365).floor();
      if (years == 1) {
        return AppStrings.t('منذ سنة', 'A year ago', 'Il y a un an');
      }
      return AppStrings.t(
        'منذ $years سنة',
        '$years years ago',
        'Il y a $years ans',
      );
    } catch (_) {
      return '';
    }
  }

  String? _totalDurationLabel() {
    if (_order.status != 'delivered' && _order.status != 'cancelled') {
      return null;
    }
    if (_order.createdAt.isEmpty || (_order.updatedAt ?? '').isEmpty) {
      return null;
    }
    try {
      final start = DateTime.parse(_order.createdAt.replaceFirst(' ', 'T'));
      final end = DateTime.parse(
        (_order.updatedAt ?? '').replaceFirst(' ', 'T'),
      );
      final diff = end.difference(start);

      if (diff.inMinutes < 60) {
        return AppStrings.t(
          'استغرق ${diff.inMinutes} دقيقة',
          'Took ${diff.inMinutes} min',
          'A pris ${diff.inMinutes} min',
        );
      }
      if (diff.inHours < 24) {
        return AppStrings.t(
          'استغرق ${diff.inHours} ساعة',
          'Took ${diff.inHours} h',
          'A pris ${diff.inHours} h',
        );
      }
      return AppStrings.t(
        'استغرق ${diff.inDays} يوم',
        'Took ${diff.inDays} days',
        'A pris ${diff.inDays} jours',
      );
    } catch (_) {
      return null;
    }
  }

  // ============================================================
  // Actions
  // ============================================================
  Future<void> _cancel() async {
    if (_cancelling || !_canCancel) return;

    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.xl),
        ),
        title: LText(
          AppStrings.t('إلغاء الطلب', 'Cancel order', 'Annuler la commande'),
        ),
        content: LText(
          AppStrings.t(
            'هل أنت متأكد من إلغاء هذا الطلب؟\n'
                'لا يمكن التراجع عن هذا الإجراء.',
            'Are you sure you want to cancel this order?\n'
                'This action cannot be undone.',
            'Voulez-vous vraiment annuler cette commande ?\n'
                'Cette action est irréversible.',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: LText(AppStrings.t('تراجع', 'Back', 'Retour')),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: AppColors.warning),
            child: LText(
              AppStrings.t(
                'تأكيد الإلغاء',
                'Confirm cancellation',
                'Confirmer l’annulation',
              ),
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );

    if (ok != true || !mounted) return;

    setState(() => _cancelling = true);

    final res = await OrderService.cancelOrder(_order.id);

    if (!mounted) return;
    setState(() => _cancelling = false);

    if (res['success'] == true) {
      setState(() => _order = _order.copyWith(status: 'cancelled'));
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

  Future<void> _delete() async {
    if (_deleting) return;

    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.xl),
        ),
        title: LText(
          AppStrings.t('حذف الطلب', 'Delete order', 'Supprimer la commande'),
        ),
        content: LText(
          AppStrings.t(
            'سيختفي الطلب من قائمتك نهائياً.\n'
                'سيتم إشعار الإدارة بذلك.',
            'The order will disappear from your list permanently.\n'
                'Admin will be notified.',
            'La commande disparaîtra définitivement de votre liste.\n'
                'L’administrateur sera notifié.',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: LText(AppStrings.t('تراجع', 'Back', 'Retour')),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: AppColors.error),
            child: LText(
              AppStrings.t('حذف', 'Delete', 'Supprimer'),
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );

    if (ok != true || !mounted) return;

    setState(() => _deleting = true);

    final res = await OrderService.userDeleteOrder(_order.id);

    if (!mounted) return;
    setState(() => _deleting = false);

    if (res['success'] == true) {
      if (!mounted) return;
      Navigator.pop(context, true);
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

  void _copyReference() {
    Clipboard.setData(ClipboardData(text: _order.displayReference));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: LText(
          AppStrings.t(
            '📋 تم نسخ رقم الطلب',
            '📋 Order ref copied',
            '📋 Référence copiée',
          ),
        ),
        behavior: SnackBarBehavior.floating,
        backgroundColor: AppColors.success,
        duration: const Duration(seconds: 2),
      ),
    );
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
          leading: const BackButton(),
          title: LText(
            AppStrings.t(
              'تفاصيل الطلب',
              'Order details',
              'Détails de la commande',
            ),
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
            preferredSize: const Size.fromHeight(1),
            child: Container(
              height: 1,
              color: scheme.outlineVariant.withValues(alpha: 0.4),
            ),
          ),
          actions: [
            IconButton(
              tooltip: AppStrings.t('تحديث', 'Refresh', 'Actualiser'),
              onPressed: _loadingOrder ? null : _loadOrderDetails,
              icon: const Icon(Icons.refresh_rounded),
            ),
          ],
        ),
        body: _loadingOrder && _order.items.isEmpty
            ? const Center(child: CircularProgressIndicator())
            : RefreshIndicator(
                onRefresh: _loadOrderDetails,
                child: ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(14, 14, 14, 30),
                  children: [
                    _heroCard(context),
                    const SizedBox(height: _gap),

                    _actionsBar(context),
                    const SizedBox(height: _gap),

                    if (_isInstallment) ...[
                      _installmentProductCard(context),
                      const SizedBox(height: _gap),
                      _installmentDetailsCard(context),
                      const SizedBox(height: _gap),
                      _installmentTimelineCard(context),
                    ] else if (_isStoreOrder) ...[
                      if (_items().isNotEmpty) ...[
                        _productsSection(context),
                        const SizedBox(height: _gap),
                      ],
                      if (_order.location.trim().isNotEmpty ||
                          _order.customerNotes.isNotEmpty) ...[
                        _deliverySection(context),
                        const SizedBox(height: _gap),
                      ],
                      _summarySection(context),
                      const SizedBox(height: _gap),
                      _timelineSection(context),
                    ] else ...[
                      if (_items().isNotEmpty) ...[
                        _productsSection(context),
                        const SizedBox(height: _gap),
                      ],
                      if (_order.location.trim().isNotEmpty ||
                          _order.customerNotes.isNotEmpty) ...[
                        _deliverySection(context),
                        const SizedBox(height: _gap),
                      ],
                      _summarySection(context),
                      const SizedBox(height: _gap),
                      if (_isTimelineApplicable) _timelineSection(context),
                    ],

                    if (_order.adminReply.trim().isNotEmpty) ...[
                      const SizedBox(height: _gap),
                      _adminReplyCard(context),
                    ],

                    if (_order.attachments.isNotEmpty) ...[
                      const SizedBox(height: _gap),
                      _attachmentsCard(context),
                    ],
                  ],
                ),
              ),
      ),
    );
  }

  // ============================================================
  // Card Wrapper
  // ============================================================
  Widget _card(BuildContext context, {required Widget child}) {
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: isDark
            ? scheme.surfaceContainerHighest.withValues(alpha: 0.35)
            : scheme.surfaceContainerHighest.withValues(alpha: 0.45),
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(
          color: scheme.outlineVariant.withValues(alpha: isDark ? 0.30 : 0.55),
        ),
        boxShadow: isDark ? null : AppShadows.soft,
      ),
      child: child,
    );
  }

  // ============================================================
  // Section Title
  // ============================================================
  Widget _sectionTitle(
    BuildContext context,
    IconData icon,
    String title, {
    Widget? trailing,
  }) {
    final scheme = Theme.of(context).colorScheme;
    final typeColor = _typeColor(context);

    return Row(
      children: [
        Container(
          width: 4,
          height: 18,
          decoration: BoxDecoration(
            color: typeColor,
            borderRadius: BorderRadius.circular(2),
          ),
        ),
        const SizedBox(width: 8),
        Icon(icon, size: 15, color: typeColor),
        const SizedBox(width: 6),
        Expanded(
          child: LText(
            title,
            style: TextStyle(
              color: scheme.onSurface,
              fontWeight: FontWeight.w900,
              fontSize: 14.5,
            ),
          ),
        ),
        if (trailing != null) trailing,
      ],
    );
  }

  // ============================================================
  // Hero Card
  // ============================================================
  Widget _heroCard(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final typeColor = _typeColor(context);
    final statusColor = _statusColor(context);
    final elapsed = _elapsedLabel();
    final totalDuration = _totalDurationLabel();

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: AlignmentDirectional.topStart,
          end: AlignmentDirectional.bottomEnd,
          colors: isDark
              ? [
                  typeColor.withValues(alpha: 0.18),
                  scheme.surfaceContainerHighest.withValues(alpha: 0.55),
                ]
              : [
                  typeColor.withValues(alpha: 0.12),
                  scheme.surfaceContainerHighest.withValues(alpha: 0.65),
                ],
        ),
        borderRadius: BorderRadius.circular(AppRadius.xl),
        border: Border.all(
          color: typeColor.withValues(alpha: isDark ? 0.40 : 0.28),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  color: typeColor.withValues(alpha: isDark ? 0.20 : 0.13),
                  borderRadius: BorderRadius.circular(17),
                ),
                child: Icon(_typeIcon(), color: typeColor, size: 25),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    LText(
                      _typeLabel(),
                      style: TextStyle(
                        color: typeColor,
                        fontWeight: FontWeight.w900,
                        fontSize: 16,
                      ),
                    ),
                    const SizedBox(height: 3),
                    LText(
                      _statusLabel(),
                      style: TextStyle(
                        color: statusColor,
                        fontWeight: FontWeight.w700,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),

          const SizedBox(height: 14),

          Divider(
            height: 1,
            color: scheme.outlineVariant.withValues(alpha: 0.5),
          ),

          const SizedBox(height: 12),

          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: scheme.surface.withValues(alpha: isDark ? 0.30 : 0.65),
              borderRadius: BorderRadius.circular(AppRadius.md),
              border: Border.all(
                color: typeColor.withValues(alpha: isDark ? 0.35 : 0.22),
              ),
            ),
            child: Row(
              children: [
                Icon(Icons.qr_code_rounded, size: 16, color: typeColor),
                const SizedBox(width: 8),
                LText(
                  AppStrings.t('رقم الطلب', 'Order ref', 'Réf.'),
                  style: TextStyle(
                    color: scheme.onSurfaceVariant,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Directionality(
                    textDirection: TextDirection.ltr,
                    child: Text(
                      _order.displayReference,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.end,
                      style: TextStyle(
                        color: typeColor,
                        fontSize: 13,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 1.0,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 4),
                Material(
                  color: Colors.transparent,
                  child: InkWell(
                    borderRadius: BorderRadius.circular(8),
                    onTap: _copyReference,
                    child: Padding(
                      padding: const EdgeInsets.all(4),
                      child: Icon(
                        Icons.copy_rounded,
                        size: 14,
                        color: typeColor,
                      ),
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
                Icons.calendar_today_rounded,
                size: 14,
                color: scheme.onSurfaceVariant,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  _formatDateTime(_order.createdAt),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: scheme.onSurface,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              if (elapsed.isNotEmpty)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: typeColor.withValues(alpha: isDark ? 0.18 : 0.10),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.schedule_rounded, size: 11, color: typeColor),
                      const SizedBox(width: 4),
                      Flexible(child: Text(
                        elapsed, maxLines: 1, overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w800,
                          color: typeColor,
                        ),
                      )),
                    ],
                  ),
                ),
            ],
          ),

          if (totalDuration != null) ...[
            const SizedBox(height: 8),
            SafeRow(
              children: [
                Icon(
                  Icons.timelapse_rounded,
                  size: 14,
                  color: scheme.onSurfaceVariant,
                ),
                const SizedBox(width: 6),
                Text(
                  totalDuration,
                  style: TextStyle(
                    color: scheme.onSurfaceVariant,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  // ============================================================
  // Actions Bar
  // ============================================================
  Widget _actionsBar(BuildContext context) {
    return Row(
      children: [
        if (_canCancel)
          Expanded(
            child: OutlinedButton.icon(
              onPressed: _cancelling ? null : _cancel,
              icon: _cancelling
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: AppColors.warning,
                      ),
                    )
                  : const Icon(Icons.cancel_outlined, size: 18),
              label: LText(
                AppStrings.t('إلغاء الطلب', 'Cancel order', 'Annuler'),
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.warning,
                side: const BorderSide(color: AppColors.warning, width: 1.4),
                minimumSize: const Size.fromHeight(48),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppRadius.md),
                ),
              ),
            ),
          ),
        if (_canCancel) const SizedBox(width: 10),
        Expanded(
          child: OutlinedButton.icon(
            onPressed: _deleting ? null : _delete,
            icon: _deleting
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: AppColors.error,
                    ),
                  )
                : const Icon(Icons.delete_outline_rounded, size: 18),
            label: LText(
              AppStrings.t('حذف', 'Delete', 'Supprimer'),
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.error,
              side: const BorderSide(color: AppColors.error, width: 1.4),
              minimumSize: const Size.fromHeight(48),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppRadius.md),
              ),
            ),
          ),
        ),
      ],
    );
  }

  // ============================================================
  // Installment Product Card
  // ============================================================
  Widget _installmentProductCard(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final typeColor = _typeColor(context);

    final details = _order.details;
    final productId = _parseId(details['product_id']);
    final productTitle =
        details['product_title']?.toString() ??
        details['product_name']?.toString() ??
        _firstItemName();

    // سلسلة fallback: ID → اسم → items
    ProductModel? product;
    if (productId != null && productId > 0) {
      product = _productsMap[productId];
    }
    if (product == null) {
      product = _findProductByName(productTitle);
    }
    if (product == null) {
      for (final item in _items()) {
        final itemId = _parseId(item['id'] ?? item['product_id']);
        if (itemId != null && itemId > 0) {
          product = _productsMap[itemId];
          if (product != null) break;
        }
      }
    }

    final imageUrl = product?.imageUrl ?? '';
    final hasImage = imageUrl.isNotEmpty;
    final isAvailable = product != null;
    final safeProduct = product;

    return _card(
      context,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _sectionTitle(
            context,
            Icons.shopping_bag_outlined,
            AppStrings.t('المنتج', 'Product', 'Produit'),
          ),
          const SizedBox(height: 12),
          Material(
            color: Colors.transparent,
            borderRadius: BorderRadius.circular(AppRadius.md),
            child: InkWell(
              borderRadius: BorderRadius.circular(AppRadius.md),
              onTap: safeProduct != null
                  ? () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) =>
                              ProductDetailsScreen(product: safeProduct),
                        ),
                      );
                    }
                  : null,
              child: Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: scheme.surface.withValues(
                    alpha: scheme.brightness == Brightness.dark ? 0.30 : 0.55,
                  ),
                  borderRadius: BorderRadius.circular(AppRadius.md),
                  border: Border.all(
                    color: scheme.outlineVariant.withValues(alpha: 0.55),
                  ),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(AppRadius.sm),
                      child: SizedBox(
                        width: 72,
                        height: 72,
                        child: hasImage
                            ? CachedNetworkImage(
                                imageUrl: imageUrl,
                                fit: BoxFit.cover,
                                placeholder: (_, __) => Container(
                                  color: scheme.surfaceContainerHighest,
                                  child: const Center(
                                    child: SizedBox(
                                      width: 16,
                                      height: 16,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                      ),
                                    ),
                                  ),
                                ),
                                errorWidget: (_, __, ___) =>
                                    _productPlaceholder(
                                      context,
                                      isAvailable: isAvailable,
                                    ),
                              )
                            : _productPlaceholder(
                                context,
                                isAvailable: isAvailable,
                              ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            productTitle,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: scheme.onSurface,
                              fontSize: 14,
                              fontWeight: FontWeight.w800,
                              height: 1.3,
                            ),
                          ),
                          if (product != null) ...[
                            const SizedBox(height: 6),
                            Text(
                              '${product.price.toStringAsFixed(0)} DA',
                              style: TextStyle(
                                color: typeColor,
                                fontSize: 15,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                          ] else if (!_loadingProducts) ...[
                            const SizedBox(height: 6),
                            LText(
                              AppStrings.t(
                                'غير متوفر حالياً',
                                'Currently unavailable',
                                'Actuellement indisponible',
                              ),
                              style: TextStyle(
                                color: scheme.onSurfaceVariant,
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    if (isAvailable)
                      Icon(
                        Icons.arrow_forward_ios_rounded,
                        size: 12,
                        color: scheme.onSurfaceVariant,
                      ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _productPlaceholder(
    BuildContext context, {
    required bool isAvailable,
  }) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      color: scheme.surfaceContainerHighest,
      alignment: Alignment.center,
      child: Icon(
        isAvailable ? Icons.image_outlined : Icons.inventory_2_outlined,
        size: 26,
        color: scheme.onSurfaceVariant,
      ),
    );
  }

  // ============================================================
  // Installment Details Card
  // ============================================================
  Widget _installmentDetailsCard(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final typeColor = _typeColor(context);
    final details = _order.details;

    final productPrice = _num(details['product_price']);
    final downPayment = _num(details['down_payment']);
    final monthly = _num(details['monthly_payment']);
    final months = _parseId(details['months']) ?? 0;
    final interestRate = _num(details['interest_rate']);
    final planLabel =
        details['plan_label']?.toString() ??
        '$months ${AppStrings.t("أشهر", "months", "mois")}';

    final hasDetails =
        productPrice > 0 || downPayment > 0 || monthly > 0 || months > 0;

    return _card(
      context,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _sectionTitle(
            context,
            Icons.payments_outlined,
            AppStrings.t(
              'تفاصيل التقسيط المطلوب',
              'Installment details',
              'Détails du paiement échelonné',
            ),
          ),
          const SizedBox(height: 14),

          if (!hasDetails)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: LText(
                AppStrings.t(
                  'سيتم تحديد تفاصيل التقسيط من قبل الشريك بعد مراجعة الطلب.',
                  'Installment details will be determined by the partner after review.',
                  'Les détails du paiement échelonné seront déterminés par le partenaire après examen.',
                ),
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: scheme.onSurfaceVariant,
                  fontSize: 12.5,
                  height: 1.6,
                  fontWeight: FontWeight.w600,
                ),
              ),
            )
          else ...[
            if (productPrice > 0)
              _infoRow(
                context,
                icon: Icons.attach_money_rounded,
                label: AppStrings.t(
                  'سعر المنتج',
                  'Product price',
                  'Prix du produit',
                ),
                value: '${productPrice.toStringAsFixed(0)} DA',
              ),
            if (downPayment > 0)
              _infoRow(
                context,
                icon: Icons.savings_outlined,
                label: AppStrings.t(
                  'الدفعة الأولى',
                  'Down payment',
                  'Premier versement',
                ),
                value: '${downPayment.toStringAsFixed(0)} DA',
              ),
            if (months > 0)
              _infoRow(
                context,
                icon: Icons.calendar_month_rounded,
                label: AppStrings.t('المدة', 'Duration', 'Durée'),
                value: planLabel,
                valueColor: typeColor,
              ),
            if (interestRate > 0)
              _infoRow(
                context,
                icon: Icons.percent_rounded,
                label: AppStrings.t(
                  'نسبة الفائدة',
                  'Interest rate',
                  'Taux d’intérêt',
                ),
                value: '${(interestRate * 100).toStringAsFixed(1)}%',
                valueColor: scheme.onSurfaceVariant,
              ),
            if (monthly > 0) ...[
              const SizedBox(height: 6),
              Divider(
                height: 1,
                color: scheme.outlineVariant.withValues(alpha: 0.5),
              ),
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: typeColor.withValues(alpha: 0.10),
                  borderRadius: BorderRadius.circular(AppRadius.md),
                  border: Border.all(color: typeColor.withValues(alpha: 0.25)),
                ),
                child: Row(
                  children: [
                    Icon(Icons.payments_rounded, color: typeColor, size: 20),
                    const SizedBox(width: 10),
                    Expanded(
                      child: LText(
                        AppStrings.t(
                          'القسط الشهري التقديري',
                          'Estimated monthly payment',
                          'Mensualité estimée',
                        ),
                        style: TextStyle(
                          color: scheme.onSurface,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    Text(
                      '${monthly.toStringAsFixed(0)} DA',
                      style: TextStyle(
                        color: typeColor,
                        fontSize: 17,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],

          if (_order.customerNotes.isNotEmpty) ...[
            const SizedBox(height: 14),
            Divider(
              height: 1,
              color: scheme.outlineVariant.withValues(alpha: 0.5),
            ),
            const SizedBox(height: 10),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  Icons.sticky_note_2_outlined,
                  size: 15,
                  color: scheme.onSurfaceVariant,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      LText(
                        AppStrings.t('ملاحظاتك', 'Your notes', 'Vos remarques'),
                        style: TextStyle(
                          color: scheme.onSurfaceVariant,
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        _order.customerNotes,
                        style: TextStyle(
                          color: scheme.onSurface,
                          fontSize: 12.5,
                          height: 1.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ],

          const SizedBox(height: 12),

          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: scheme.surfaceContainerHighest.withValues(alpha: 0.5),
              borderRadius: BorderRadius.circular(AppRadius.md),
              border: Border.all(
                color: scheme.outlineVariant.withValues(alpha: 0.5),
              ),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  Icons.info_outline_rounded,
                  size: 16,
                  color: scheme.onSurfaceVariant,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: LText(
                    AppStrings.t(
                      'الشروط النهائية يحددها شريك التقسيط بعد مراجعة طلبك.',
                      'Final terms are set by the installment partner after reviewing your request.',
                      'Les conditions finales sont fixées par le partenaire après examen de votre demande.',
                    ),
                    style: TextStyle(
                      color: scheme.onSurfaceVariant,
                      fontSize: 11,
                      height: 1.5,
                      fontWeight: FontWeight.w600,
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

  Widget _infoRow(
    BuildContext context, {
    required IconData icon,
    required String label,
    required String value,
    Color? valueColor,
  }) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Icon(icon, size: 16, color: scheme.onSurfaceVariant),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              label,
              style: TextStyle(
                color: scheme.onSurfaceVariant,
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Text(
            value,
            style: TextStyle(
              color: valueColor ?? scheme.onSurface,
              fontSize: 13.5,
              fontWeight: FontWeight.w900,
            ),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // Installment Timeline Card
  // ============================================================
  Widget _installmentTimelineCard(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    const states = ['pending', 'processing', 'confirmed', 'delivered'];
    final currentIndex = states.indexOf(_order.status);
    final isCancelled = _order.status == 'cancelled';

    return _card(
      context,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _sectionTitle(
            context,
            Icons.timeline_rounded,
            AppStrings.t(
              'مراحل الطلب',
              'Request stages',
              'Étapes de la demande',
            ),
          ),
          const SizedBox(height: 14),

          if (isCancelled)
            _cancelledStep(context)
          else
            ...List.generate(states.length, (i) {
              final stateKey = states[i];
              final isDone = currentIndex > i;
              final isActive = currentIndex == i;
              final isPending = currentIndex < i;

              final color = isDone
                  ? (isDark ? const Color(0xFF81C784) : AppColors.success)
                  : isActive
                  ? _typeColor(context)
                  : scheme.outlineVariant;

              return _timelineRow(
                context,
                label: _installmentStageLabel(stateKey),
                color: color,
                isDone: isDone,
                isActive: isActive,
                isPending: isPending,
                isLast: i == states.length - 1,
              );
            }),
        ],
      ),
    );
  }

  String _installmentStageLabel(String key) {
    switch (key) {
      case 'pending':
        return AppStrings.t(
          'استلام الطلب',
          'Request received',
          'Demande reçue',
        );
      case 'processing':
        return AppStrings.t(
          'مراجعة الشريك',
          'Partner review',
          'Examen du partenaire',
        );
      case 'confirmed':
        return AppStrings.t(
          'اعتماد الطلب',
          'Request approved',
          'Demande approuvée',
        );
      case 'delivered':
        return AppStrings.t('إتمام العملية', 'Completed', 'Terminée');
      default:
        return key;
    }
  }

  // ============================================================
  // Products Section
  // ============================================================
  Widget _productsSection(BuildContext context) {
    final items = _items();
    final typeColor = _typeColor(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return _card(
      context,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _sectionTitle(
            context,
            Icons.shopping_bag_outlined,
            AppStrings.t('المنتجات', 'Products', 'Produits'),
            trailing: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
              decoration: BoxDecoration(
                color: typeColor.withValues(alpha: isDark ? 0.18 : 0.12),
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text(
                '${items.length}',
                style: TextStyle(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w800,
                  color: typeColor,
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),

          if (_loadingProducts)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Row(
                children: [
                  SizedBox(
                    width: 14,
                    height: 14,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Theme.of(context).colorScheme.primary,
                    ),
                  ),
                  const SizedBox(width: 8),
                  LText(
                    AppStrings.t(
                      'جاري تحميل تفاصيل المنتجات...',
                      'Loading product details...',
                      'Chargement des détails…',
                    ),
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),

          ...items.asMap().entries.map((entry) {
            return Padding(
              padding: EdgeInsets.only(
                bottom: entry.key == items.length - 1 ? 0 : 10,
              ),
              child: _productTile(context, entry.value),
            );
          }),
        ],
      ),
    );
  }

  Widget _productTile(BuildContext context, Map<String, dynamic> item) {
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final typeColor = _typeColor(context);

    final productIdRaw = item['id'] ?? item['product_id'];
    final productId = _parseId(productIdRaw);

    final name = (item['name'] ?? AppStrings.t('منتج', 'Product', 'Produit'))
        .toString();
    final priceRaw = item['price'];
    final price = priceRaw is num
        ? priceRaw.toDouble()
        : double.tryParse('$priceRaw') ?? 0;

    final qtyRaw = item['qty'] ?? item['quantity'] ?? 1;
    final qty = qtyRaw is int
        ? qtyRaw
        : (qtyRaw is num ? qtyRaw.toInt() : int.tryParse('$qtyRaw') ?? 1);

    final lineTotalRaw = item['total'];
    final lineTotal = lineTotalRaw is num
        ? lineTotalRaw.toDouble()
        : (double.tryParse('$lineTotalRaw') ?? price * qty);

    final product = productId != null ? _productsMap[productId] : null;
    final isAvailable = product != null;
    final safeProduct = product;

    final imageUrl = product?.imageUrl ?? '';
    final hasImage = imageUrl.isNotEmpty;

    return Material(
      color: isDark
          ? scheme.surface.withValues(alpha: 0.30)
          : scheme.surface.withValues(alpha: 0.60),
      borderRadius: BorderRadius.circular(AppRadius.md),
      child: InkWell(
        borderRadius: BorderRadius.circular(AppRadius.md),
        onTap: safeProduct != null
            ? () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => ProductDetailsScreen(product: safeProduct),
                  ),
                );
              }
            : null,
        child: Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppRadius.md),
            border: Border.all(
              color: scheme.outlineVariant.withValues(
                alpha: isDark ? 0.30 : 0.55,
              ),
            ),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(AppRadius.sm),
                child: SizedBox(
                  width: 64,
                  height: 64,
                  child: hasImage
                      ? CachedNetworkImage(
                          imageUrl: imageUrl,
                          fit: BoxFit.cover,
                          placeholder: (_, __) => Container(
                            color: scheme.surfaceContainerHighest,
                            child: const Center(
                              child: SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              ),
                            ),
                          ),
                          errorWidget: (_, __, ___) => _productPlaceholder(
                            context,
                            isAvailable: isAvailable,
                          ),
                        )
                      : _productPlaceholder(context, isAvailable: isAvailable),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Text(
                            name,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: scheme.onSurface,
                              fontSize: 13.5,
                              fontWeight: FontWeight.w800,
                              height: 1.3,
                            ),
                          ),
                        ),
                        if (!isAvailable && !_loadingProducts) ...[
                          const SizedBox(width: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.warning.withValues(
                                alpha: isDark ? 0.22 : 0.15,
                              ),
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: LText(
                              AppStrings.t(
                                'غير متوفر',
                                'Unavailable',
                                'Indisponible',
                              ),
                              style: const TextStyle(
                                color: AppColors.warning,
                                fontSize: 9,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 4),
                    SafeRow(
                      children: [
                        Text(
                          '${price.toStringAsFixed(0)} DA',
                          style: TextStyle(
                            color: scheme.onSurfaceVariant,
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          '× $qty',
                          style: TextStyle(
                            color: scheme.onSurfaceVariant,
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: typeColor.withValues(
                              alpha: isDark ? 0.18 : 0.10,
                            ),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            '${lineTotal.toStringAsFixed(0)} DA',
                            style: TextStyle(
                              color: typeColor,
                              fontSize: 13,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ),
                        const Spacer(),
                        if (isAvailable)
                          Icon(
                            Icons.arrow_forward_ios_rounded,
                            size: 12,
                            color: scheme.onSurfaceVariant,
                          )
                        else
                          Icon(
                            Icons.info_outline_rounded,
                            size: 14,
                            color: AppColors.warning.withValues(alpha: 0.7),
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
  // Delivery Section
  // ============================================================
  Widget _deliverySection(BuildContext context) {
    final hasLocation = _order.location.trim().isNotEmpty;
    if (!hasLocation && _order.customerNotes.isEmpty) {
      return const SizedBox.shrink();
    }

    return _card(
      context,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _sectionTitle(
            context,
            Icons.location_on_rounded,
            AppStrings.t(
              'معلومات التوصيل',
              'Delivery info',
              'Informations de livraison',
            ),
          ),
          const SizedBox(height: 12),
          if (hasLocation)
            _line(
              context,
              AppStrings.t('العنوان', 'Address', 'Adresse'),
              _order.location,
            ),
          if (_order.customerNotes.isNotEmpty)
            _line(
              context,
              AppStrings.t('ملاحظات الطلب', 'Order notes', 'Notes de commande'),
              _order.customerNotes,
            ),
        ],
      ),
    );
  }

  // ============================================================
  // Summary Section
  // ============================================================
  Widget _summarySection(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final items = _items();

    if (items.isEmpty && _order.totalPrice == 0) {
      return const SizedBox.shrink();
    }

    final subtotal = items.fold<double>(0, (sum, it) {
      final priceRaw = it['price'];
      final price = priceRaw is num
          ? priceRaw.toDouble()
          : double.tryParse('$priceRaw') ?? 0;
      final qtyRaw = it['qty'] ?? it['quantity'] ?? 1;
      final qty = qtyRaw is int
          ? qtyRaw
          : (qtyRaw is num ? qtyRaw.toInt() : int.tryParse('$qtyRaw') ?? 1);
      return sum + (price * qty);
    });

    final delivery = (_order.totalPrice - subtotal).clamp(0, double.infinity);

    return _card(
      context,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _sectionTitle(
            context,
            Icons.receipt_rounded,
            AppStrings.t('الفاتورة', 'Invoice', 'Facture'),
          ),
          const SizedBox(height: 12),
          _summaryLine(
            context,
            AppStrings.t(
              'المنتجات (${items.length})',
              'Products (${items.length})',
              'Produits (${items.length})',
            ),
            '${subtotal.toStringAsFixed(0)} DA',
          ),
          if (delivery > 0)
            _summaryLine(
              context,
              AppStrings.t('التوصيل', 'Delivery', 'Livraison'),
              '${delivery.toStringAsFixed(0)} DA',
            ),
          const SizedBox(height: 10),
          Divider(
            height: 1,
            color: scheme.outlineVariant.withValues(alpha: 0.55),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: LText(
                  AppStrings.t(
                    'الإجمالي النهائي',
                    'Final total',
                    'Total final',
                  ),
                  style: TextStyle(
                    color: scheme.onSurface,
                    fontSize: 14.5,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                '${_order.totalPrice.toStringAsFixed(0)} DA',
                style: TextStyle(
                  color: scheme.primary,
                  fontSize: 20,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _summaryLine(BuildContext context, String label, String value) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: TextStyle(
                color: scheme.onSurfaceVariant,
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Text(
            value,
            style: TextStyle(
              color: scheme.onSurface,
              fontSize: 13,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // Timeline Section
  // ============================================================
  Widget _timelineSection(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    const states = ['pending', 'confirmed', 'processing', 'delivered'];
    final currentIndex = states.indexOf(_order.status);
    final isCancelled = _order.status == 'cancelled';

    return _card(
      context,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _sectionTitle(
            context,
            Icons.timeline_rounded,
            AppStrings.t(
              'مراحل الطلب',
              'Order stages',
              'Étapes de la commande',
            ),
          ),
          const SizedBox(height: 14),
          if (isCancelled)
            _cancelledStep(context)
          else
            ...List.generate(states.length, (i) {
              final stateKey = states[i];
              final isDone = currentIndex > i;
              final isActive = currentIndex == i;
              final isPending = currentIndex < i;
              final color = isDone
                  ? (isDark ? const Color(0xFF81C784) : AppColors.success)
                  : isActive
                  ? _typeColor(context)
                  : scheme.outlineVariant;

              return _timelineRow(
                context,
                label: AppStrings.orderStatus(stateKey),
                color: color,
                isDone: isDone,
                isActive: isActive,
                isPending: isPending,
                isLast: i == states.length - 1,
              );
            }),
        ],
      ),
    );
  }

  Widget _timelineRow(
    BuildContext context, {
    required String label,
    required Color color,
    required bool isDone,
    required bool isActive,
    required bool isPending,
    required bool isLast,
  }) {
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Column(
            children: [
              Container(
                width: 34,
                height: 34,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: isPending
                      ? scheme.surfaceContainerHighest
                      : color.withValues(alpha: isDark ? 0.20 : 0.15),
                  shape: BoxShape.circle,
                  border: Border.all(color: color, width: isActive ? 2.5 : 1.5),
                ),
                child: isDone
                    ? Icon(Icons.check_rounded, color: color, size: 18)
                    : Icon(
                        isActive
                            ? Icons.radio_button_checked_rounded
                            : Icons.radio_button_unchecked_rounded,
                        color: color,
                        size: 16,
                      ),
              ),
              if (!isLast)
                Expanded(
                  child: Container(
                    width: 2,
                    margin: const EdgeInsets.symmetric(vertical: 3),
                    decoration: BoxDecoration(
                      color: isDone
                          ? (isDark
                                ? const Color(0xFF81C784)
                                : AppColors.success)
                          : scheme.outlineVariant,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(top: 8, bottom: isLast ? 0 : 22),
              child: Row(
                children: [
                  Expanded(
                    child: LText(
                      label,
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: isActive
                            ? FontWeight.w800
                            : FontWeight.w700,
                        color: isPending
                            ? scheme.onSurfaceVariant
                            : scheme.onSurface,
                      ),
                    ),
                  ),
                  if (isActive) ...[
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: color.withValues(alpha: isDark ? 0.20 : 0.15),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: LText(
                        AppStrings.t('الآن', 'Now', 'Maintenant'),
                        style: TextStyle(
                          fontSize: 9.5,
                          fontWeight: FontWeight.w900,
                          color: color,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _cancelledStep(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.cancelled.withValues(alpha: isDark ? 0.14 : 0.08),
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(
          color: AppColors.cancelled.withValues(alpha: isDark ? 0.35 : 0.25),
        ),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.cancel_rounded,
            color: AppColors.cancelled,
            size: 26,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: LText(
              AppStrings.t(
                'تم إلغاء هذا الطلب',
                'This order was cancelled',
                'Cette commande a été annulée',
              ),
              style: const TextStyle(
                color: AppColors.cancelled,
                fontWeight: FontWeight.w800,
                fontSize: 13.5,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // Admin Reply Card
  // ============================================================
  Widget _adminReplyCard(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final adminColor = isDark ? const Color(0xFF64B5F6) : AppColors.info;

    return _card(
      context,
      child: Container(
        padding: const EdgeInsets.all(13),
        decoration: BoxDecoration(
          color: adminColor.withValues(alpha: isDark ? 0.12 : 0.07),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: adminColor.withValues(alpha: isDark ? 0.35 : 0.20),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: adminColor.withValues(alpha: isDark ? 0.22 : 0.15),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.support_agent_rounded,
                    color: adminColor,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      LText(
                        AppStrings.t(
                          'رد الإدارة',
                          'Admin reply',
                          'Réponse de l’administration',
                        ),
                        style: TextStyle(
                          color: adminColor,
                          fontWeight: FontWeight.w900,
                          fontSize: 13.5,
                        ),
                      ),
                      const SizedBox(height: 2),
                      LText(
                        AppStrings.t(
                          'آخر تحديث على الطلب',
                          'Latest update',
                          'Dernière mise à jour',
                        ),
                        style: TextStyle(
                          color: scheme.onSurfaceVariant,
                          fontSize: 10.5,
                        ),
                      ),
                    ],
                  ),
                ),
                Icon(Icons.verified_rounded, color: adminColor, size: 19),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              _order.adminReply,
              style: TextStyle(
                color: scheme.onSurface,
                fontSize: 13.5,
                height: 1.55,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ============================================================
  // Attachments Card
  // ============================================================
  Widget _attachmentsCard(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return _card(
      context,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _sectionTitle(
            context,
            Icons.attach_file_rounded,
            AppStrings.t('المرفقات', 'Attachments', 'Pièces jointes'),
          ),
          const SizedBox(height: 10),
          ..._order.attachments.map((attachment) {
            final url =
                (attachment['url'] ??
                        attachment['file_url'] ??
                        attachment['media_url'] ??
                        '')
                    .toString();
            return Container(
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.all(7),
              decoration: BoxDecoration(
                color: scheme.surfaceContainerHighest.withValues(
                  alpha: isDark ? 0.35 : 0.55,
                ),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Row(
                children: [
                  if (url.isNotEmpty)
                    ClipRRect(
                      borderRadius: BorderRadius.circular(10),
                      child: CachedNetworkImage(
                        imageUrl: url,
                        width: 55,
                        height: 55,
                        fit: BoxFit.cover,
                        errorWidget: (_, __, ___) => Icon(
                          Icons.insert_drive_file_rounded,
                          color: scheme.onSurfaceVariant,
                          size: 38,
                        ),
                      ),
                    )
                  else
                    Icon(
                      Icons.insert_drive_file_rounded,
                      color: scheme.onSurfaceVariant,
                      size: 38,
                    ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      (attachment['name'] ??
                              attachment['filename'] ??
                              AppStrings.t(
                                'مرفق',
                                'Attachment',
                                'Pièce jointe',
                              ))
                          .toString(),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: scheme.onSurface,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }

  // ============================================================
  // Line helper
  // ============================================================
  Widget _line(BuildContext context, String label, String value) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 110,
            child: Text(
              label,
              style: TextStyle(
                color: scheme.onSurfaceVariant,
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              value,
              style: TextStyle(
                color: scheme.onSurface,
                fontWeight: FontWeight.w700,
                fontSize: 13,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // Parsing helpers
  // ============================================================
  int? _parseId(dynamic value) {
    if (value == null) return null;
    if (value is int) return value;
    if (value is num) return value.toInt();
    return int.tryParse(value.toString());
  }

  double _num(dynamic value) {
    if (value == null) return 0;
    if (value is num) return value.toDouble();
    return double.tryParse(value.toString()) ?? 0;
  }

  String _firstItemName() {
    final items = _items();
    return items.isNotEmpty
        ? (items.first['name'] ?? AppStrings.t('منتج', 'Product', 'Produit'))
              .toString()
        : AppStrings.t('منتج', 'Product', 'Produit');
  }
}
