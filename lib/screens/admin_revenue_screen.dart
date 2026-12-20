import 'package:flutter/material.dart';
import '../services/admin_service.dart';
import '../theme/app_colors.dart';
import '../core/app_locale.dart';
import '../core/localized_text.dart';

class AdminRevenueScreen extends StatefulWidget {
  const AdminRevenueScreen({super.key});

  @override
  State<AdminRevenueScreen> createState() => _AdminRevenueScreenState();
}

class _AdminRevenueScreenState extends State<AdminRevenueScreen> {
  bool _loading = true;
  List<Map<String, dynamic>> _items = [];
  double _total = 0;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    if (mounted) setState(() => _loading = true);
    final result = await AdminService.fetchRevenueTransactions();
    if (!mounted) return;
    final raw = result['transactions'];
    final items = raw is List
        ? raw.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList()
        : <Map<String, dynamic>>[];
    final totalRaw = result['total_revenue'];
    final total = totalRaw is num
        ? totalRaw.toDouble()
        : double.tryParse('$totalRaw') ?? 0;
    setState(() {
      _items = items;
      _total = total;
      _loading = false;
    });
  }

  DateTime? _date(dynamic value) {
    try {
      return DateTime.parse('$value'.replaceFirst(' ', 'T'));
    } catch (_) {
      return null;
    }
  }

  String _fmt(dynamic value) {
    final d = _date(value);
    if (d == null) return '';
    return '${d.day}/${d.month}/${d.year} • ${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';
  }

  String _type(String value) {
    return const {
      'product': 'متجر',
      'flexy': 'فليكسي',
      'delivery': 'توصيل',
      'installment': 'تقسيط',
      'repair': 'صيانة',
      'payment': 'دفع',
    }[value] ?? value;
  }

  double _amount(dynamic value) {
    return value is num ? value.toDouble() : double.tryParse('$value') ?? 0;
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: AppLocaleController.instance.direction,
      child: Scaffold(
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        appBar: AppBar(
          leading: const BackButton(),
          title: const LText('المعاملات المحتسبة للإيرادات'),
          backgroundColor: AppColors.success,
          foregroundColor: Colors.white,
        ),
        body: RefreshIndicator(
          onRefresh: _load,
          child: _loading
              ? ListView(
                  children: [
                    SizedBox(height: 220),
                    Center(child: CircularProgressIndicator()),
                  ],
                )
              : ListView(
                  padding: const EdgeInsets.all(14),
                  children: [
                    Container(
                      padding: const EdgeInsets.all(18),
                      decoration: BoxDecoration(
                        color: AppColors.success,
                        borderRadius: BorderRadius.circular(22),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.payments_rounded, color: Colors.white, size: 34),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'إجمالي الإيرادات',
                                  style: TextStyle(color: Colors.white70, fontWeight: FontWeight.w700),
                                ),
                                Text(
                                  '${_total.toStringAsFixed(0)} DA',
                                  style: const TextStyle(color: Colors.white, fontSize: 26, fontWeight: FontWeight.w900),
                                ),
                              ],
                            ),
                          ),
                          Text(
                            '${_items.length} معاملة',
                            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                    if (_items.isEmpty)
                      const Padding(
                        padding: EdgeInsets.only(top: 80),
                        child: Center(child: LText('لا توجد معاملات محتسبة حالياً')),
                      ),
                    ..._items.map((o) {
                      final amount = _amount(o['total_price']);
                      final customer = (o['user_name_full'] ?? o['user_name'] ?? 'عميل').toString();
                      return Container(
                        margin: const EdgeInsets.only(bottom: 9),
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: AppColors.surface,
                          borderRadius: BorderRadius.circular(18),
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 42,
                              height: 42,
                              decoration: BoxDecoration(
                                color: AppColors.success.withValues(alpha: .12),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: const Icon(Icons.receipt_long_rounded, color: AppColors.success),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(customer, style: const TextStyle(fontWeight: FontWeight.w900)),
                                  const SizedBox(height: 3),
                                  Text(_type(o['order_type']?.toString() ?? ''), style: const TextStyle(color: AppColors.textSecondary, fontSize: 11)),
                                  Text(_fmt(o['created_at']), style: const TextStyle(color: AppColors.textHint, fontSize: 10)),
                                ],
                              ),
                            ),
                            Text(
                              '${amount.toStringAsFixed(0)} DA',
                              style: const TextStyle(color: AppColors.success, fontWeight: FontWeight.w900),
                            ),
                          ],
                        ),
                      );
                    }),
                  ],
                ),
        ),
      ),
    );
  }
}
