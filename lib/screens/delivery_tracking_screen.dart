// lib/screens/delivery_tracking_screen.dart

import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/app_locale.dart';
import '../core/app_strings.dart';
import '../core/api_client.dart';
import '../core/constants.dart';
import '../core/localized_text.dart';
import '../core/tracking_manager.dart';
import '../models/order_model.dart';
import '../theme/app_colors.dart';
import '../theme/app_radius.dart';
import '../theme/app_shadows.dart';
import '../widgets/common/app_error.dart';
import '../widgets/common/app_loader.dart';
import 'package:test_flutter/widgets/common/safe_row.dart';

/// ============================================================
/// DeliveryTrackingScreen — تتبع طلب التوصيل
/// ============================================================
///
/// ✅ v2.0 — order_code فريد + ترجمة كاملة + Dark Mode دقيق
///           + أيقونات Material + سطر مخصّص للمعرّف (بلا overflow)
class DeliveryTrackingScreen extends StatefulWidget {
  final OrderModel order;

  const DeliveryTrackingScreen({super.key, required this.order});

  @override
  State<DeliveryTrackingScreen> createState() => _DeliveryTrackingScreenState();
}

class _DeliveryTrackingScreenState extends State<DeliveryTrackingScreen> {
  late OrderModel _order;
  bool _loading = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _order = widget.order;
    _refresh();
  }

  // ============================================================
  // Refresh
  // ============================================================
  Future<void> _refresh() async {
    if (!mounted) return;
    setState(() {
      _loading = true;
      _error = null;
    });

    final res = await ApiClient.get(
      AppConstants.full('/api/orders/${_order.id}'),
    );

    if (!mounted) return;

    if (res['success'] == true && res['order'] is Map) {
      setState(() {
        _order = OrderModel.fromJson(
          Map<String, dynamic>.from(res['order'] as Map),
        );
        _loading = false;
      });
    } else {
      setState(() {
        _loading = false;
        _error = null;
      });
    }

    TrackingManager.trackScreen('DeliveryTrackingScreen');
  }

  // ============================================================
  // Helpers
  // ============================================================
  int get _currentStep {
    switch (_order.status) {
      case 'pending':
        return 0;
      case 'confirmed':
        return 1;
      case 'processing':
        return 2;
      case 'delivered':
        return 3;
      case 'cancelled':
        return -1;
      default:
        return 0;
    }
  }

  bool get _isCancelled => _order.status == 'cancelled';

  /// لون التوصيل — متوافق مع الوضعين
  Color _deliveryColor(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return isDark ? const Color(0xFF4DD0C1) : const Color(0xFF26A69A);
  }

  Color _statusColor(BuildContext context, String status) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    switch (status) {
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

  IconData _statusIcon(String status) {
    switch (status) {
      case 'pending':
        return Icons.schedule_rounded;
      case 'confirmed':
        return Icons.check_circle_outline_rounded;
      case 'processing':
        return Icons.local_shipping_rounded;
      case 'delivered':
        return Icons.done_all_rounded;
      case 'cancelled':
        return Icons.cancel_outlined;
      default:
        return Icons.info_outline_rounded;
    }
  }

  String _statusLabel(String status) {
    switch (status) {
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
      default:
        return status;
    }
  }

  void _copyReference() {
    final ref = _order.displayReference;
    Clipboard.setData(ClipboardData(text: ref));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: LText(
          AppStrings.t(
            '📋 تم نسخ رقم الطلب',
            '📋 Order reference copied',
            '📋 Référence copiée',
          ),
        ),
        behavior: SnackBarBehavior.floating,
        backgroundColor: AppColors.success,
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
            AppStrings.t('تتبع الطلب', 'Track order', 'Suivre la commande'),
            style: TextStyle(
              fontWeight: FontWeight.w900,
              fontSize: 16,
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
              icon: const Icon(Icons.refresh_rounded),
              onPressed: _refresh,
            ),
          ],
        ),
        body: SafeArea(
          child: _loading
              ? const AppLoader()
              : _error != null
              ? AppError(message: _error!, onRetry: _refresh)
              : RefreshIndicator(
                  color: _deliveryColor(context),
                  onRefresh: _refresh,
                  child: ListView(
                    padding: const EdgeInsets.all(16),
                    children: [
                      _statusCard(context),
                      const SizedBox(height: 20),
                      if (_isCancelled)
                        _cancelledCard(context)
                      else
                        _timelineCard(context),
                      const SizedBox(height: 20),
                      _addressCard(context),
                      const SizedBox(height: 20),
                      _recipientCard(context),
                      const SizedBox(height: 20),
                      _itemsCard(context),
                      const SizedBox(height: 20),
                      _totalCard(context),
                      const SizedBox(height: 20),
                    ],
                  ),
                ),
        ),
      ),
    );
  }

  // ============================================================
  // Card Wrapper
  // ============================================================
  Widget _baseCard(BuildContext context, {required Widget child}) {
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark
            ? scheme.surfaceContainerHighest.withValues(alpha: 0.35)
            : scheme.surface,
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
  Widget _sectionTitle(BuildContext context, IconData icon, String title) {
    final scheme = Theme.of(context).colorScheme;
    final deliveryColor = _deliveryColor(context);

    return Row(
      children: [
        Icon(icon, color: deliveryColor, size: 22),
        const SizedBox(width: 8),
        LText(
          title,
          style: TextStyle(
            color: scheme.onSurface,
            fontWeight: FontWeight.w900,
            fontSize: 14.5,
          ),
        ),
      ],
    );
  }

  // ============================================================
  // Status Card
  // ============================================================
  Widget _statusCard(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final color = _statusColor(context, _order.status);

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: AlignmentDirectional.topStart,
          end: AlignmentDirectional.bottomEnd,
          colors: [
            color,
            color.withValues(alpha: isDark ? 0.55 : 0.70),
          ],
        ),
        borderRadius: BorderRadius.circular(AppRadius.xl),
        boxShadow: isDark ? null : AppShadows.colored(color),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.20),
                  borderRadius: BorderRadius.circular(AppRadius.md),
                ),
                child: Icon(
                  _statusIcon(_order.status),
                  color: Colors.white,
                  size: 26,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    LText(
                      AppStrings.t(
                        'حالة الطلب',
                        'Order status',
                        'Statut de la commande',
                      ),
                      style: const TextStyle(
                        color: Colors.white70,
                        fontSize: 12,
                      ),
                    ),
                    const SizedBox(height: 4),
                    LText(
                      _statusLabel(_order.status),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(AppRadius.md),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    const Icon(
                      Icons.calendar_today_rounded,
                      color: Colors.white,
                      size: 16,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        '${AppStrings.t("التاريخ", "Date", "Date")}: '
                        '${_formatDate(_order.createdAt)}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                // ─── Order reference (بعرض كامل + نسخ) ───
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.20),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.qr_code_rounded,
                        color: Colors.white,
                        size: 14,
                      ),
                      const SizedBox(width: 8),
                      LText(
                        AppStrings.t('رقم الطلب', 'Order ref', 'Réf.'),
                        style: const TextStyle(
                          color: Colors.white70,
                          fontSize: 10.5,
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
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 12.5,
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
                          borderRadius: BorderRadius.circular(999),
                          onTap: _copyReference,
                          child: const Padding(
                            padding: EdgeInsets.all(3),
                            child: Icon(
                              Icons.copy_rounded,
                              color: Colors.white,
                              size: 13,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // Timeline Card
  // ============================================================
  Widget _timelineCard(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final deliveryColor = _deliveryColor(context);

    final steps = [
      _StepData(
        label: AppStrings.t(
          'تم استلام الطلب',
          'Order received',
          'Commande reçue',
        ),
        description: AppStrings.t(
          'جاري مراجعة الطلب',
          'Order is under review',
          'Commande en cours d’examen',
        ),
        icon: Icons.receipt_long_rounded,
      ),
      _StepData(
        label: AppStrings.t('تم التأكيد', 'Confirmed', 'Confirmée'),
        description: AppStrings.t(
          'الطلب جاهز للتوصيل',
          'Order is ready for delivery',
          'La commande est prête à être livrée',
        ),
        icon: Icons.check_circle_outline_rounded,
      ),
      _StepData(
        label: AppStrings.t(
          'جاري التوصيل',
          'Out for delivery',
          'En cours de livraison',
        ),
        description: AppStrings.t(
          'المندوب في الطريق إليك',
          'Courier is on the way',
          'Le livreur est en route',
        ),
        icon: Icons.local_shipping_rounded,
      ),
      _StepData(
        label: AppStrings.t('تم التسليم', 'Delivered', 'Livrée'),
        description: AppStrings.t(
          'وصل الطلب بنجاح',
          'Order delivered successfully',
          'Commande livrée avec succès',
        ),
        icon: Icons.done_all_rounded,
      ),
    ];

    return _baseCard(
      context,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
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
          const SizedBox(height: 20),
          ...List.generate(steps.length, (i) {
            final step = steps[i];
            final isDone = i < _currentStep;
            final isActive = i == _currentStep;
            final isPending = i > _currentStep;

            final color = isDone
                ? (isDark ? const Color(0xFF81C784) : AppColors.success)
                : isActive
                ? deliveryColor
                : scheme.outlineVariant;

            return IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Column(
                    children: [
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 300),
                        width: 40,
                        height: 40,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: isPending
                              ? scheme.surfaceContainerHighest
                              : color.withValues(alpha: isDark ? 0.20 : 0.15),
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: color,
                            width: isActive ? 2.5 : 1.5,
                          ),
                        ),
                        child: isDone
                            ? Icon(Icons.check_rounded, color: color, size: 22)
                            : Icon(step.icon, color: color, size: 20),
                      ),
                      if (i < steps.length - 1)
                        Expanded(
                          child: Container(
                            width: 2.5,
                            margin: const EdgeInsets.symmetric(vertical: 4),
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
                  const SizedBox(width: 14),
                  Expanded(
                    child: Padding(
                      padding: EdgeInsets.only(
                        bottom: i < steps.length - 1 ? 24 : 0,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              Flexible(
                                child: LText(
                                  step.label,
                                  style: TextStyle(
                                    fontSize: 14,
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
                                    horizontal: 6,
                                    vertical: 2,
                                  ),
                                  decoration: BoxDecoration(
                                    color: color.withValues(
                                      alpha: isDark ? 0.20 : 0.15,
                                    ),
                                    borderRadius: BorderRadius.circular(999),
                                  ),
                                  child: LText(
                                    AppStrings.t('الآن', 'Now', 'Maintenant'),
                                    style: TextStyle(
                                      fontSize: 9,
                                      fontWeight: FontWeight.w800,
                                      color: color,
                                    ),
                                  ),
                                ),
                              ],
                            ],
                          ),
                          const SizedBox(height: 2),
                          LText(
                            step.description,
                            style: TextStyle(
                              fontSize: 11,
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                        ],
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
  // Cancelled Card
  // ============================================================
  Widget _cancelledCard(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.error.withValues(alpha: isDark ? 0.14 : 0.08),
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(
          color: AppColors.error.withValues(alpha: isDark ? 0.35 : 0.30),
        ),
      ),
      child: Column(
        children: [
          const Icon(Icons.cancel_outlined, color: AppColors.error, size: 60),
          const SizedBox(height: 12),
          LText(
            AppStrings.t(
              'تم إلغاء الطلب',
              'Order cancelled',
              'Commande annulée',
            ),
            style: TextStyle(
              color: AppColors.error,
              fontSize: 18,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 8),
          LText(
            AppStrings.t(
              'تم إلغاء هذا الطلب. إذا كنت بحاجة لمزيد من المساعدة، يرجى التواصل مع الدعم.',
              'This order was cancelled. If you need further help, please contact support.',
              'Cette commande a été annulée. Si vous avez besoin d’aide, veuillez contacter le support.',
            ),
            textAlign: TextAlign.center,
            style: TextStyle(
              color: scheme.onSurfaceVariant,
              fontSize: 12,
              height: 1.6,
            ),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // Address Card
  // ============================================================
  Widget _addressCard(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final items = _parseItems(_order.items);

    String from = '';
    String to = '';

    if (items.isNotEmpty) {
      final item = items.first;
      from = item['from']?.toString() ?? '';
      to = item['to']?.toString() ?? '';
    }

    if (from.isEmpty && to.isEmpty) return const SizedBox.shrink();

    return _baseCard(
      context,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _sectionTitle(
            context,
            Icons.route_rounded,
            AppStrings.t('المسار', 'Route', 'Itinéraire'),
          ),
          const SizedBox(height: 16),
          if (from.isNotEmpty)
            _addressRow(
              context,
              icon: Icons.location_on_rounded,
              label: AppStrings.t('من', 'From', 'De'),
              value: from,
              color: isDark ? const Color(0xFFFFB74D) : AppColors.warning,
            ),
          if (from.isNotEmpty && to.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(right: 20),
              child: Container(
                width: 2,
                height: 20,
                decoration: BoxDecoration(
                  color: scheme.outlineVariant,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
          if (to.isNotEmpty)
            _addressRow(
              context,
              icon: Icons.location_on_outlined,
              label: AppStrings.t('إلى', 'To', 'À'),
              value: to,
              color: isDark ? const Color(0xFF81C784) : AppColors.success,
            ),
        ],
      ),
    );
  }

  Widget _addressRow(
    BuildContext context, {
    required IconData icon,
    required String label,
    required String value,
    required Color color,
  }) {
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: color.withValues(alpha: isDark ? 0.20 : 0.12),
            borderRadius: BorderRadius.circular(AppRadius.md),
          ),
          child: Icon(icon, color: color, size: 18),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              LText(
                label,
                style: TextStyle(color: scheme.onSurfaceVariant, fontSize: 11),
              ),
              const SizedBox(height: 2),
              Text(
                value,
                style: TextStyle(
                  color: scheme.onSurface,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  // ============================================================
  // Recipient Card
  // ============================================================
  Widget _recipientCard(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final items = _parseItems(_order.items);

    String name = '';
    String phone = '';

    if (items.isNotEmpty) {
      final item = items.first;
      name = item['recipient']?.toString() ?? '';
      phone = item['recipient_phone']?.toString() ?? '';
    }

    if (name.isEmpty && phone.isEmpty) return const SizedBox.shrink();

    return _baseCard(
      context,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _sectionTitle(
            context,
            Icons.person_rounded,
            AppStrings.t('المستلم', 'Recipient', 'Destinataire'),
          ),
          const SizedBox(height: 12),
          if (name.isNotEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Row(
                children: [
                  Icon(
                    Icons.badge_outlined,
                    size: 16,
                    color: scheme.onSurfaceVariant,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      name,
                      style: TextStyle(
                        color: scheme.onSurface,
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          if (phone.isNotEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Row(
                children: [
                  Icon(
                    Icons.phone_outlined,
                    size: 16,
                    color: scheme.onSurfaceVariant,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Directionality(
                      textDirection: TextDirection.ltr,
                      child: Text(
                        phone,
                        textAlign: TextAlign.start,
                        style: TextStyle(
                          color: scheme.onSurface,
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          letterSpacing: 0.5,
                        ),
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

  // ============================================================
  // Items Card
  // ============================================================
  Widget _itemsCard(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final deliveryColor = _deliveryColor(context);
    final items = _parseItems(_order.items);

    if (items.isEmpty) return const SizedBox.shrink();

    return _baseCard(
      context,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _sectionTitle(
            context,
            Icons.inventory_2_rounded,
            AppStrings.t('تفاصيل الطرد', 'Package details', 'Détails du colis'),
          ),
          const SizedBox(height: 12),
          ...items.map((item) => _itemRow(context, item)),
        ],
      ),
    );
  }

  Widget _itemRow(BuildContext context, Map<String, dynamic> item) {
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final deliveryColor = _deliveryColor(context);
    final name = item['name']?.toString() ?? '';
    final qty = item['qty'] ?? 1;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
              color: deliveryColor.withValues(alpha: isDark ? 0.20 : 0.12),
              borderRadius: BorderRadius.circular(6),
            ),
            child: Text(
              '×$qty',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w800,
                color: deliveryColor,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              name,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: scheme.onSurface,
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // Total Card
  // ============================================================
  Widget _totalCard(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final deliveryColor = _deliveryColor(context);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: AlignmentDirectional.topStart,
          end: AlignmentDirectional.bottomEnd,
          colors: isDark
              ? [
                  deliveryColor.withValues(alpha: 0.18),
                  deliveryColor.withValues(alpha: 0.05),
                ]
              : [
                  deliveryColor.withValues(alpha: 0.10),
                  deliveryColor.withValues(alpha: 0.02),
                ],
        ),
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(
          color: deliveryColor.withValues(alpha: isDark ? 0.40 : 0.20),
        ),
      ),
      child: SafeRow(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: deliveryColor.withValues(alpha: isDark ? 0.22 : 0.15),
              borderRadius: BorderRadius.circular(AppRadius.md),
            ),
            child: Icon(Icons.payments_rounded, color: deliveryColor, size: 22),
          ),
          const SizedBox(width: 12),
          LText(
            AppStrings.t('المبلغ الإجمالي', 'Total amount', 'Montant total'),
            style: TextStyle(
              color: scheme.onSurface,
              fontWeight: FontWeight.w600,
              fontSize: 14,
            ),
          ),
          const Spacer(),
          Text(
            '${_order.totalPrice.toStringAsFixed(0)} DA',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w800,
              color: deliveryColor,
            ),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // Helpers
  // ============================================================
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
      return '${dt.day}/${dt.month}/${dt.year} '
          '${dt.hour.toString().padLeft(2, '0')}:'
          '${dt.minute.toString().padLeft(2, '0')}';
    } catch (_) {
      return raw;
    }
  }
}

class _StepData {
  final String label;
  final String description;
  final IconData icon;

  const _StepData({
    required this.label,
    required this.description,
    required this.icon,
  });
}
