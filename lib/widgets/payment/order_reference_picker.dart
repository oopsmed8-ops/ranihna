import 'package:flutter/material.dart';
import '../../core/api_client.dart';
import '../../core/constants.dart';
import '../../core/session_manager.dart';
import '../../core/app_strings.dart';
import '../../theme/app_radius.dart';

import 'package:test_flutter/widgets/common/safe_row.dart';
/// قائمة منسدلة ذكية — تجلب طلبات المستخدم من نوع معيّن
class OrderReferencePicker extends StatefulWidget {
  final String orderTypeFilter;
  final String hint;
  final String? initialValue;
  final ValueChanged<Map<String, dynamic>?> onSelected;

  const OrderReferencePicker({
    super.key,
    required this.orderTypeFilter,
    required this.hint,
    this.initialValue,
    required this.onSelected,
  });

  @override
  State<OrderReferencePicker> createState() => _OrderReferencePickerState();
}

class _OrderReferencePickerState extends State<OrderReferencePicker> {
  List<Map<String, dynamic>> _orders = [];
  bool _loading = true;
  int? _selectedId;

  @override
  void initState() {
    super.initState();
    _selectedId = int.tryParse(widget.initialValue ?? '');
    _load();
  }

  // ============================================================
  Future<void> _load() async {
    final u = await SessionManager.getUser();
    if (u == null) {
      if (mounted) setState(() => _loading = false);
      return;
    }

    try {
      final endpoint = widget.orderTypeFilter == 'repair'
          ? '/api/repair/requests/${u['id']}'
          : '/api/orders/user/${u['id']}?type=${widget.orderTypeFilter}';

      final res = await ApiClient.get(AppConstants.full(endpoint));

      if (!mounted) return;

      List<Map<String, dynamic>> items = [];

      if (widget.orderTypeFilter == 'repair') {
        final raw = (res['requests'] as List?) ?? [];
        items = raw.map((e) => Map<String, dynamic>.from(e as Map)).where((o) {
          final s = o['status']?.toString() ?? '';
          return s != 'completed' && s != 'cancelled';
        }).toList();
      } else {
        final raw = (res['orders'] as List?) ?? [];
        items = raw.map((e) => Map<String, dynamic>.from(e as Map)).where((o) {
          final s = o['status']?.toString() ?? '';
          return s != 'delivered' && s != 'cancelled';
        }).toList();
      }

      setState(() {
        _orders = items;
        _loading = false;
      });
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  // ============================================================
  String _label(Map<String, dynamic> o) {
    if (widget.orderTypeFilter == 'repair') {
      final device = o['device_type']?.toString().trim() ?? '';
      final code = o['order_code']?.toString() ?? '';
      return device.isEmpty
          ? (code.isNotEmpty ? code : AppStrings.orderTypeRepair)
          : device;
    }
    final total = o['total_price'];
    final t = (total is num) ? total.toStringAsFixed(0) : '0';
    return '${AppStrings.orderType(widget.orderTypeFilter)} • $t DA';
  }

  String _subtitle(Map<String, dynamic> o) {
    final status = o['status']?.toString() ?? '';
    final code = o['order_code']?.toString() ?? '';
    final statusLabel = AppStrings.orderStatus(status);
    if (code.isNotEmpty) {
      return '$statusLabel • $code';
    }
    return statusLabel;
  }

  // ============================================================
  IconData get _typeIcon {
    switch (widget.orderTypeFilter) {
      case 'repair':
        return Icons.build_circle_rounded;
      case 'delivery':
        return Icons.local_shipping_rounded;
      case 'flexy':
        return Icons.phone_android_rounded;
      case 'installment':
        return Icons.account_balance_wallet_rounded;
      default:
        return Icons.receipt_long_rounded;
    }
  }

  // ============================================================
  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    if (_loading) {
      return Container(
        height: 56,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: cs.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(AppRadius.md),
          border: Border.all(color: cs.outlineVariant),
        ),
        child: const SizedBox(
          width: 20,
          height: 20,
          child: CircularProgressIndicator(strokeWidth: 2),
        ),
      );
    }

    if (_orders.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: cs.errorContainer.withValues(alpha: isDark ? .25 : .55),
          borderRadius: BorderRadius.circular(AppRadius.md),
          border: Border.all(
            color: cs.error.withValues(alpha: isDark ? .45 : .30),
          ),
        ),
        child: Row(
          children: [
            Icon(
              Icons.info_outline_rounded,
              color: cs.onErrorContainer,
              size: 18,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                widget.orderTypeFilter == 'repair'
                    ? AppStrings.noActiveRepairOrders
                    : AppStrings.noActiveOrders,
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: cs.onErrorContainer,
                ),
              ),
            ),
          ],
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
      decoration: BoxDecoration(
        color: cs.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: cs.outlineVariant),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<int>(
          value: _selectedId,
          isExpanded: true,
          dropdownColor: cs.surface,
          borderRadius: BorderRadius.circular(AppRadius.md),
          hint: SafeRow(
            children: [
              Icon(_typeIcon, size: 16, color: cs.onSurfaceVariant),
              const SizedBox(width: 6),
              Text(widget.hint, style: TextStyle(color: cs.onSurfaceVariant)),
            ],
          ),
          items: _orders.map((o) {
            final id = (o['id'] is num)
                ? (o['id'] as num).toInt()
                : int.tryParse(o['id'].toString()) ?? 0;
            return DropdownMenuItem<int>(
              value: id,
              child: Row(
                children: [
                  Container(
                    width: 32,
                    height: 32,
                    decoration: BoxDecoration(
                      color: cs.primary.withValues(alpha: .10),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(_typeIcon, size: 16, color: cs.primary),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          _label(o),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w700,
                            color: cs.onSurface,
                          ),
                        ),
                        Text(
                          _subtitle(o),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 10.5,
                            color: cs.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            );
          }).toList(),
          onChanged: (id) {
            if (id == null) return;
            setState(() => _selectedId = id);
            final order = _orders.firstWhere(
              (o) => o['id'] == id,
              orElse: () => {},
            );
            widget.onSelected(order.isNotEmpty ? order : null);
          },
        ),
      ),
    );
  }
}
