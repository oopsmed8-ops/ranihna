import 'dart:convert';
import 'package:flutter/material.dart';
import '../core/api_client.dart';
import '../core/constants.dart';
import '../core/tracking_manager.dart';
import '../models/order_model.dart';
import '../theme/app_colors.dart';
import '../theme/app_radius.dart';
import '../theme/app_shadows.dart';
import '../theme/app_text_styles.dart';
import '../widgets/common/app_error.dart';
import '../widgets/common/app_loader.dart';

class DeliveryTrackingScreen extends StatefulWidget {
  final OrderModel order;

  const DeliveryTrackingScreen({super.key, required this.order});

  @override
  State<DeliveryTrackingScreen> createState() =>
      _DeliveryTrackingScreenState();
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: AppBar(
        title: Text('🚚 تتبع الطلب #${_order.id}'),
        backgroundColor: const Color(0xFF26A69A),
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded),
            onPressed: _refresh,
            tooltip: 'تحديث',
          ),
        ],
      ),
      body: SafeArea(
        child: _loading
            ? const AppLoader()
            : _error != null
                ? AppError(message: _error!, onRetry: _refresh)
                : RefreshIndicator(
                    color: const Color(0xFF26A69A),
                    onRefresh: _refresh,
                    child: ListView(
                      padding: const EdgeInsets.all(16),
                      children: [
                        _statusCard(),
                        const SizedBox(height: 20),
                        if (_isCancelled)
                          _cancelledCard()
                        else
                          _timelineCard(),
                        const SizedBox(height: 20),
                        _addressCard(),
                        const SizedBox(height: 20),
                        _recipientCard(),
                        const SizedBox(height: 20),
                        _itemsCard(),
                        const SizedBox(height: 20),
                        _totalCard(),
                        const SizedBox(height: 20),
                      ],
                    ),
                  ),
      ),
    );
  }

  Widget _statusCard() {
    final color = _statusColor(_order.status);
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [color, color.withValues(alpha: 0.7)],
        ),
        borderRadius: BorderRadius.circular(AppRadius.xl),
        boxShadow: AppShadows.colored(color),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.2),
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
                    const Text(
                      'حالة الطلب',
                      style: TextStyle(color: Colors.white70, fontSize: 12),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      _order.statusLabel,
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
            child: Row(
              children: [
                const Icon(Icons.calendar_today_rounded,
                    color: Colors.white, size: 16),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'تاريخ الطلب: ${_formatDate(_order.createdAt)}',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 12,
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

  Color _statusColor(String status) {
    switch (status) {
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

  Widget _timelineCard() {
    const steps = [
      _StepData(
        label: 'تم استلام الطلب',
        description: 'جاري مراجعة الطلب',
        icon: Icons.receipt_long_rounded,
      ),
      _StepData(
        label: 'تم التأكيد',
        description: 'الطلب جاهز للتوصيل',
        icon: Icons.check_circle_outline_rounded,
      ),
      _StepData(
        label: 'جاري التوصيل',
        description: 'المندوب في الطريق إليك',
        icon: Icons.local_shipping_rounded,
      ),
      _StepData(
        label: 'تم التسليم',
        description: 'وصل الطلب بنجاح',
        icon: Icons.done_all_rounded,
      ),
    ];

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        boxShadow: AppShadows.soft,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: const [
              Icon(Icons.timeline_rounded,
                  color: Color(0xFF26A69A), size: 22),
              SizedBox(width: 8),
              Text('مراحل الطلب', style: AppTextStyles.h3),
            ],
          ),
          const SizedBox(height: 20),
          ...List.generate(steps.length, (i) {
            final step = steps[i];
            final isDone = i < _currentStep;
            final isActive = i == _currentStep;
            final isPending = i > _currentStep;

            final color = isDone
                ? AppColors.success
                : isActive
                    ? const Color(0xFF26A69A)
                    : AppColors.border;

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
                              ? AppColors.surfaceAlt
                              : color.withValues(alpha: 0.15),
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: color,
                            width: isActive ? 2.5 : 1.5,
                          ),
                        ),
                        child: isDone
                            ? Icon(Icons.check_rounded,
                                color: color, size: 22)
                            : Icon(step.icon, color: color, size: 20),
                      ),
                      if (i < steps.length - 1)
                        Expanded(
                          child: Container(
                            width: 2.5,
                            margin: const EdgeInsets.symmetric(vertical: 4),
                            decoration: BoxDecoration(
                              color: isDone
                                  ? AppColors.success
                                  : AppColors.border,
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
                          bottom: i < steps.length - 1 ? 24 : 0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              Flexible(
                                child: Text(
                                  step.label,
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: isActive
                                        ? FontWeight.w800
                                        : FontWeight.w700,
                                    color: isPending
                                        ? AppColors.textHint
                                        : AppColors.textPrimary,
                                  ),
                                ),
                              ),
                              if (isActive) ...[
                                const SizedBox(width: 8),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 6, vertical: 2),
                                  decoration: BoxDecoration(
                                    color: color.withValues(alpha: 0.15),
                                    borderRadius:
                                        BorderRadius.circular(999),
                                  ),
                                  child: Text(
                                    'الآن',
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
                          Text(
                            step.description,
                            style: AppTextStyles.caption.copyWith(
                              fontSize: 11,
                              color: isPending
                                  ? AppColors.textHint
                                  : AppColors.textSecondary,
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

  Widget _cancelledCard() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.error.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: AppColors.error.withValues(alpha: 0.3)),
      ),
      child: Column(
        children: [
          const Icon(Icons.cancel_outlined,
              color: AppColors.error, size: 60),
          const SizedBox(height: 12),
          Text('تم إلغاء الطلب',
              style: AppTextStyles.h3.copyWith(color: AppColors.error)),
          const SizedBox(height: 8),
          Text(
            'تم إلغاء هذا الطلب. إذا كنت بحاجة لمزيد من المساعدة، يرجى التواصل مع الدعم.',
            textAlign: TextAlign.center,
            style: AppTextStyles.caption,
          ),
        ],
      ),
    );
  }

  Widget _addressCard() {
    final items = _parseItems(_order.items);
    String from = '';
    String to = '';

    if (items.isNotEmpty) {
      final item = items.first;
      from = item['from']?.toString() ?? '';
      to = item['to']?.toString() ?? '';
    }

    if (from.isEmpty && to.isEmpty) return const SizedBox.shrink();

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        boxShadow: AppShadows.soft,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: const [
              Icon(Icons.route_rounded,
                  color: Color(0xFF26A69A), size: 22),
              SizedBox(width: 8),
              Text('المسار', style: AppTextStyles.h3),
            ],
          ),
          const SizedBox(height: 16),
          if (from.isNotEmpty)
            _addressRow(
              icon: Icons.location_on_rounded,
              label: 'من',
              value: from,
              color: AppColors.warning,
            ),
          if (from.isNotEmpty && to.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(right: 20),
              child: Container(
                width: 2,
                height: 20,
                decoration: BoxDecoration(
                  color: AppColors.border,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
          if (to.isNotEmpty)
            _addressRow(
              icon: Icons.location_on_outlined,
              label: 'إلى',
              value: to,
              color: AppColors.success,
            ),
        ],
      ),
    );
  }

  Widget _addressRow({
    required IconData icon,
    required String label,
    required String value,
    required Color color,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(AppRadius.md),
          ),
          child: Icon(icon, color: color, size: 18),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label,
                  style: AppTextStyles.caption.copyWith(fontSize: 11)),
              const SizedBox(height: 2),
              Text(value,
                  style: AppTextStyles.body.copyWith(fontSize: 13)),
            ],
          ),
        ),
      ],
    );
  }

  Widget _recipientCard() {
    final items = _parseItems(_order.items);
    String name = '';
    String phone = '';

    if (items.isNotEmpty) {
      final item = items.first;
      name = item['recipient']?.toString() ?? '';
      phone = item['recipient_phone']?.toString() ?? '';
    }

    if (name.isEmpty && phone.isEmpty) return const SizedBox.shrink();

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        boxShadow: AppShadows.soft,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: const [
              Icon(Icons.person_rounded,
                  color: Color(0xFF26A69A), size: 22),
              SizedBox(width: 8),
              Text('المستلم', style: AppTextStyles.h3),
            ],
          ),
          const SizedBox(height: 12),
          if (name.isNotEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Row(
                children: [
                  const Icon(Icons.badge_outlined,
                      size: 16, color: AppColors.textSecondary),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(name,
                        style: AppTextStyles.body.copyWith(fontSize: 14)),
                  ),
                ],
              ),
            ),
          if (phone.isNotEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Row(
                children: [
                  const Icon(Icons.phone_outlined,
                      size: 16, color: AppColors.textSecondary),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(phone,
                        style: AppTextStyles.body.copyWith(fontSize: 14)),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _itemsCard() {
    final items = _parseItems(_order.items);
    if (items.isEmpty) return const SizedBox.shrink();

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        boxShadow: AppShadows.soft,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: const [
              Icon(Icons.inventory_2_rounded,
                  color: Color(0xFF26A69A), size: 22),
              SizedBox(width: 8),
              Text('تفاصيل الطرد', style: AppTextStyles.h3),
            ],
          ),
          const SizedBox(height: 12),
          ...items.map(_itemRow),
        ],
      ),
    );
  }

  Widget _itemRow(Map<String, dynamic> item) {
    final name = item['name']?.toString() ?? '';
    final qty = item['qty'] ?? 1;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Container(
            padding:
                const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
              color: const Color(0xFF26A69A).withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(6),
            ),
            child: Text('×$qty',
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF26A69A),
                )),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(name,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: AppTextStyles.body.copyWith(fontSize: 13)),
          ),
        ],
      ),
    );
  }

  Widget _totalCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            const Color(0xFF26A69A).withValues(alpha: 0.1),
            const Color(0xFF26A69A).withValues(alpha: 0.02),
          ],
        ),
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(
            color: const Color(0xFF26A69A).withValues(alpha: 0.2)),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: const Color(0xFF26A69A).withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(AppRadius.md),
            ),
            child: const Icon(Icons.payments_rounded,
                color: Color(0xFF26A69A), size: 22),
          ),
          const SizedBox(width: 12),
          const Text('المبلغ الإجمالي',
              style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
          const Spacer(),
          Text(
            '${_order.totalPrice.toStringAsFixed(0)} DA',
            style: const TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w800,
              color: Color(0xFF26A69A),
            ),
          ),
        ],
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