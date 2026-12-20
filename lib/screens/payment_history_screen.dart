// lib/screens/payment_history_screen.dart

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/app_locale.dart';
import '../core/app_strings.dart';
import '../core/localized_text.dart';
import '../models/payment_request_model.dart';
import '../services/payment_service.dart';
import '../theme/app_colors.dart';
import '../theme/app_radius.dart';
import '../theme/app_shadows.dart';
import '../widgets/common/app_empty.dart';
import '../widgets/common/app_error.dart';
import '../widgets/common/app_loader.dart';
import 'payment_details_screen.dart';

class PaymentHistoryScreen extends StatefulWidget {
  const PaymentHistoryScreen({super.key});

  @override
  State<PaymentHistoryScreen> createState() => _PaymentHistoryScreenState();
}

class _PaymentHistoryScreenState extends State<PaymentHistoryScreen> {
  List<PaymentRequestModel> _items = [];
  List<PaymentRequestModel> _filtered = [];
  bool _loading = true;
  String? _error;
  String _filter = 'all';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final list = await PaymentService.fetchMyRequests();
      if (!mounted) return;
      setState(() {
        _items = list;
        _loading = false;
        _applyFilter();
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = AppStrings.t(
          'تعذّر تحميل الطلبات',
          'Could not load requests',
          'Impossible de charger les demandes',
        );
      });
    }
  }

  void _applyFilter() {
    if (_filter == 'all') {
      _filtered = _items;
    } else {
      _filtered = _items.where((r) => r.status == _filter).toList();
    }
  }

  int _countOf(String status) {
    if (status == 'all') return _items.length;
    return _items.where((r) => r.status == status).length;
  }

  Color _statusColor(BuildContext context, String status) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    switch (status) {
      case 'pending':
        return isDark ? const Color(0xFFFFB74D) : AppColors.warning;
      case 'confirmed':
        return isDark ? const Color(0xFF81C784) : AppColors.success;
      case 'failed':
        return isDark ? const Color(0xFFEF9A9A) : AppColors.error;
      case 'cancelled':
        return Theme.of(context).colorScheme.onSurfaceVariant;
      default:
        return Theme.of(context).colorScheme.onSurfaceVariant;
    }
  }

  IconData _statusIcon(String status) {
    switch (status) {
      case 'pending':
        return Icons.schedule_rounded;
      case 'confirmed':
        return Icons.check_circle_rounded;
      case 'failed':
        return Icons.cancel_rounded;
      case 'cancelled':
        return Icons.block_rounded;
      default:
        return Icons.info_outline_rounded;
    }
  }

  void _copyCode(String code) {
    Clipboard.setData(ClipboardData(text: code));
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
              'سجل طلبات الدفع',
              'Payment history',
              'Historique des paiements',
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
              icon: const Icon(Icons.refresh_rounded),
              onPressed: _load,
              tooltip: AppStrings.t('تحديث', 'Refresh', 'Actualiser'),
            ),
          ],
        ),
        body: SafeArea(
          child: Column(
            children: [
              _buildFilterBar(context),
              Expanded(child: _buildBody(context)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildFilterBar(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Container(
      color: scheme.surface,
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: [
            _filterChip(
              context,
              'all',
              AppStrings.t('الكل', 'All', 'Tous'),
              scheme.primary,
              Icons.inbox_rounded,
            ),
            _filterChip(
              context,
              'pending',
              AppStrings.t('معلق', 'Pending', 'En attente'),
              AppColors.warning,
              Icons.schedule_rounded,
            ),
            _filterChip(
              context,
              'confirmed',
              AppStrings.t('مؤكد', 'Confirmed', 'Confirmé'),
              AppColors.success,
              Icons.check_circle_rounded,
            ),
            _filterChip(
              context,
              'failed',
              AppStrings.t('فشل', 'Failed', 'Échec'),
              AppColors.error,
              Icons.cancel_rounded,
            ),
            _filterChip(
              context,
              'cancelled',
              AppStrings.t('ملغى', 'Cancelled', 'Annulé'),
              scheme.onSurfaceVariant,
              Icons.block_rounded,
            ),
          ],
        ),
      ),
    );
  }

  Widget _filterChip(
    BuildContext context,
    String key,
    String label,
    Color color,
    IconData icon,
  ) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final scheme = Theme.of(context).colorScheme;
    final selected = _filter == key;
    final count = _countOf(key);

    return Padding(
      padding: const EdgeInsets.only(left: 6),
      child: Material(
        color: selected
            ? color.withValues(alpha: isDark ? 0.20 : 0.15)
            : scheme.surfaceContainerHighest.withValues(
                alpha: isDark ? 0.35 : 0.55,
              ),
        borderRadius: BorderRadius.circular(999),
        child: InkWell(
          borderRadius: BorderRadius.circular(999),
          onTap: () {
            setState(() {
              _filter = key;
              _applyFilter();
            });
          },
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(999),
              border: Border.all(
                color: selected
                    ? color.withValues(alpha: 0.5)
                    : scheme.outlineVariant.withValues(
                        alpha: isDark ? 0.30 : 0.55,
                      ),
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  icon,
                  size: 14,
                  color: selected ? color : scheme.onSurfaceVariant,
                ),
                const SizedBox(width: 6),
                Flexible(child: Text(
                  label, maxLines: 1, overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: selected ? color : scheme.onSurface,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                  ),
                )),
                if (count > 0) ...[
                  const SizedBox(width: 5),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 1,
                    ),
                    constraints: const BoxConstraints(minWidth: 18),
                    decoration: BoxDecoration(
                      color: selected
                          ? color.withValues(alpha: 0.25)
                          : scheme.surface.withValues(
                              alpha: isDark ? 0.60 : 0.90,
                            ),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      '$count',
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                        color: selected ? color : scheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildBody(BuildContext context) {
    if (_loading) return const AppLoader();

    if (_error != null) {
      return AppError(message: _error!, onRetry: _load);
    }

    if (_filtered.isEmpty) {
      return RefreshIndicator(
        onRefresh: _load,
        color: Theme.of(context).colorScheme.primary,
        child: ListView(
          children: [
            const SizedBox(height: 120),
            AppEmpty(
              message: _filter == 'all'
                  ? AppStrings.t(
                      'لا توجد طلبات دفع بعد',
                      'No payment requests yet',
                      'Aucune demande de paiement',
                    )
                  : AppStrings.t(
                      'لا توجد طلبات بهذه الحالة',
                      'No requests with this status',
                      'Aucune demande avec ce statut',
                    ),
              icon: Icons.payment_rounded,
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _load,
      color: Theme.of(context).colorScheme.primary,
      child: ListView.builder(
        padding: const EdgeInsets.fromLTRB(12, 6, 12, 20),
        itemCount: _filtered.length,
        itemBuilder: (_, i) => _card(context, _filtered[i]),
      ),
    );
  }

  Widget _card(BuildContext context, PaymentRequestModel r) {
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final statusColor = _statusColor(context, r.status);
    final typeColor = isDark
        ? const Color(0xFFB39DDB)
        : const Color(0xFF7E57C2);

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: isDark
            ? scheme.surfaceContainerHighest.withValues(alpha: 0.35)
            : scheme.surface,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(
          color: statusColor.withValues(alpha: isDark ? 0.35 : 0.25),
          width: 1.5,
        ),
        boxShadow: isDark ? null : AppShadows.soft,
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        child: InkWell(
          borderRadius: BorderRadius.circular(AppRadius.lg),
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => PaymentDetailsScreen(request: r)),
          ).then((_) => _load()),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // ─── Row 1: Status + Purpose ───
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: statusColor.withValues(
                          alpha: isDark ? 0.20 : 0.15,
                        ),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            _statusIcon(r.status),
                            size: 12,
                            color: statusColor,
                          ),
                          const SizedBox(width: 4),
                          LText(
                            AppStrings.paymentStatus(r.statusKey),
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                              color: statusColor,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: typeColor.withValues(
                            alpha: isDark ? 0.20 : 0.12,
                          ),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          AppStrings.paymentPurpose(r.purpose),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                            color: typeColor,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),

                // ─── Row 2: Order code ───
                if (r.orderCode.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: scheme.primary.withValues(
                        alpha: isDark ? 0.10 : 0.05,
                      ),
                      borderRadius: BorderRadius.circular(AppRadius.md),
                      border: Border.all(
                        color: scheme.primary.withValues(
                          alpha: isDark ? 0.30 : 0.15,
                        ),
                      ),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.qr_code_rounded,
                          size: 14,
                          color: scheme.primary,
                        ),
                        const SizedBox(width: 8),
                        LText(
                          AppStrings.t('رقم الطلب', 'Order ref', 'Réf.'),
                          style: TextStyle(
                            color: scheme.onSurfaceVariant,
                            fontSize: 10.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Directionality(
                            textDirection: TextDirection.ltr,
                            child: Text(
                              r.orderCode,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              textAlign: TextAlign.end,
                              style: TextStyle(
                                color: scheme.primary,
                                fontSize: 12.5,
                                fontWeight: FontWeight.w900,
                                letterSpacing: 0.8,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 4),
                        Material(
                          color: Colors.transparent,
                          child: InkWell(
                            borderRadius: BorderRadius.circular(6),
                            onTap: () => _copyCode(r.orderCode),
                            child: Padding(
                              padding: const EdgeInsets.all(3),
                              child: Icon(
                                Icons.copy_rounded,
                                size: 13,
                                color: scheme.primary,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],

                const SizedBox(height: 12),
                Divider(
                  height: 1,
                  color: scheme.outlineVariant.withValues(alpha: 0.5),
                ),
                const SizedBox(height: 12),

                // ─── Row 3: Amount + Method + Receipt ───
                Row(
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: AppColors.success.withValues(
                          alpha: isDark ? 0.20 : 0.12,
                        ),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Icon(
                        Icons.attach_money_rounded,
                        color: isDark
                            ? const Color(0xFF81C784)
                            : AppColors.success,
                        size: 22,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            '${r.amount.toStringAsFixed(0)} DA',
                            style: TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w900,
                              color: isDark
                                  ? const Color(0xFF81C784)
                                  : AppColors.success,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            AppStrings.paymentMethod(r.paymentMethod),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: scheme.onSurfaceVariant,
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (r.hasReceipt)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.info.withValues(
                            alpha: isDark ? 0.20 : 0.12,
                          ),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              r.isReceiptImage
                                  ? Icons.image_rounded
                                  : Icons.picture_as_pdf_rounded,
                              size: 12,
                              color: AppColors.info,
                            ),
                            const SizedBox(width: 4),
                            LText(
                              AppStrings.t('دليل', 'Proof', 'Justificatif'),
                              style: const TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w700,
                                color: AppColors.info,
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),

                const SizedBox(height: 10),

                // ─── Row 4: Date + arrow ───
                Row(
                  children: [
                    Icon(
                      Icons.access_time_rounded,
                      size: 12,
                      color: scheme.onSurfaceVariant,
                    ),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Text(
                        r.timeAgo,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: scheme.onSurfaceVariant,
                          fontSize: 10.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    Icon(
                      Icons.arrow_forward_ios_rounded,
                      size: 11,
                      color: scheme.onSurfaceVariant,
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
}
