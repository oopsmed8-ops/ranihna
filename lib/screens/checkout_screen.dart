import 'package:flutter/material.dart';
import '../core/tracking_manager.dart';
import '../models/cart_item_model.dart';
import '../services/order_service.dart';
import '../services/store_service.dart';
import '../theme/app_colors.dart';
import '../theme/app_radius.dart';
import '../theme/app_shadows.dart';
import '../theme/app_text_styles.dart';
import '../widgets/common/app_button.dart';
import '../widgets/common/app_text_field.dart';

class CheckoutScreen extends StatefulWidget {
  final List<CartItemModel> items;
  final double total;

  const CheckoutScreen({
    super.key,
    required this.items,
    required this.total,
  });

  @override
  State<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends State<CheckoutScreen> {
  final _formKey = GlobalKey<FormState>();
  final _customLocation = TextEditingController();

  String _locationType = 'home'; // home | work | custom
  bool _submitting = false;

  static const _locations = [
    {'key': 'home', 'label': '🏠 المنزل', 'hint': 'توصيل إلى المنزل'},
    {'key': 'work', 'label': '🏢 العمل', 'hint': 'توصيل إلى مقر العمل'},
    {'key': 'custom', 'label': '✏️ عنوان آخر', 'hint': 'اكتب عنوانك بالتفصيل'},
  ];

  String get _finalLocation {
    switch (_locationType) {
      case 'home':
        return 'المنزل';
      case 'work':
        return 'مقر العمل';
      case 'custom':
        return _customLocation.text.trim();
      default:
        return '';
    }
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (_locationType == 'custom' && _customLocation.text.trim().isEmpty) {
      _snack('⚠️ الرجاء إدخال العنوان');
      return;
    }
    if (widget.items.isEmpty) {
      _snack('⚠️ السلة فارغة');
      return;
    }

    setState(() => _submitting = true);
    TrackingManager.trackClick('checkout_submit', 'إتمام الطلب', 'CheckoutScreen');

    final res = await OrderService.createOrder(
      items: widget.items,
      totalPrice: widget.total,
      location: _finalLocation,
    );

    if (!mounted) return;
    setState(() => _submitting = false);

    if (res['success'] == true) {
      // ✅ تفريغ السلة
      await StoreService.clearCart();

      if (!mounted) return;

      // ✅ شاشة النجاح
      await showDialog(
        context: context,
        barrierDismissible: false,
        builder: (_) => _successDialog(res['order_id']),
      );

      if (!mounted) return;
      Navigator.pop(context, true); // نرجع إلى CartScreen مع نجاح
    } else {
      _snack('❌ ${res['message'] ?? 'فشل الطلب'}');
    }
  }

  void _snack(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg)),
    );
  }

  @override
  void dispose() {
    _customLocation.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: AppBar(
        title: const Text('📋 إتمام الطلب'),
        backgroundColor: AppColors.success,
        foregroundColor: Colors.white,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // ==== Items Summary ====
                _summaryCard(),
                const SizedBox(height: 16),

                // ==== Location ====
                _locationCard(),
                const SizedBox(height: 16),

                // ==== Total ====
                _totalCard(),
                const SizedBox(height: 20),
              ],
            ),
          ),
        ),
      ),
      bottomNavigationBar: _bottomBar(),
    );
  }

  // ===== Summary Card =====
  Widget _summaryCard() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        boxShadow: AppShadows.soft,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.shopping_bag_rounded, color: AppColors.primary),
              const SizedBox(width: 8),
              Text('ملخّص الطلب', style: AppTextStyles.h3.copyWith(fontSize: 15)),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  '${widget.items.length} منتج',
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: AppColors.primary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ...widget.items.map(_itemRow),
        ],
      ),
    );
  }

  Widget _itemRow(CartItemModel item) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
              color: AppColors.success.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(6),
            ),
            child: Text(
              '×${item.quantity}',
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: AppColors.success,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              item.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTextStyles.body.copyWith(fontSize: 13),
            ),
          ),
          Text(
            '${item.lineTotal.toStringAsFixed(0)} DA',
            style: AppTextStyles.price.copyWith(fontSize: 13),
          ),
        ],
      ),
    );
  }

  // ===== Location Card =====
  Widget _locationCard() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        boxShadow: AppShadows.soft,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.location_on_rounded, color: AppColors.flexy),
              const SizedBox(width: 8),
              Text('عنوان التوصيل',
                  style: AppTextStyles.h3.copyWith(fontSize: 15)),
            ],
          ),
          const SizedBox(height: 12),
          ..._locations.map(_locationTile),
          if (_locationType == 'custom') ...[
            const SizedBox(height: 10),
            AppTextField(
              controller: _customLocation,
              label: 'العنوان بالتفصيل',
              icon: Icons.edit_location_alt_outlined,
              maxLines: 2,
            ),
          ],
        ],
      ),
    );
  }

  Widget _locationTile(Map<String, String> loc) {
    final selected = _locationType == loc['key'];
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: selected
            ? AppColors.flexy.withValues(alpha: 0.08)
            : AppColors.surfaceAlt,
        borderRadius: BorderRadius.circular(AppRadius.md),
        child: InkWell(
          borderRadius: BorderRadius.circular(AppRadius.md),
          onTap: () => setState(() => _locationType = loc['key']!),
          child: Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(AppRadius.md),
              border: Border.all(
                color: selected ? AppColors.flexy : AppColors.border,
                width: selected ? 1.5 : 1,
              ),
            ),
            child: Row(
              children: [
                Radio<String>(
                  value: loc['key']!,
                  groupValue: _locationType,
                  onChanged: (v) => setState(() => _locationType = v!),
                  activeColor: AppColors.flexy,
                  materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                const SizedBox(width: 4),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(loc['label']!,
                          style: AppTextStyles.title.copyWith(fontSize: 13)),
                      Text(loc['hint']!,
                          style: AppTextStyles.caption.copyWith(fontSize: 11)),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ===== Total Card =====
  Widget _totalCard() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            AppColors.success.withValues(alpha: 0.08),
            AppColors.success.withValues(alpha: 0.02),
          ],
        ),
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: AppColors.success.withValues(alpha: 0.2)),
      ),
      child: Column(
        children: [
          _totalRow('عدد المنتجات', '${widget.items.length}'),
          const SizedBox(height: 6),
          _totalRow('التوصيل', 'مجاني'),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 8),
            child: Divider(height: 1),
          ),
          Row(
            children: [
              Text('المجموع النهائي',
                  style: AppTextStyles.h3.copyWith(fontSize: 15)),
              const Spacer(),
              Text(
                '${widget.total.toStringAsFixed(0)} DA',
                style: AppTextStyles.h3.copyWith(
                  color: AppColors.success,
                  fontSize: 22,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _totalRow(String label, String value) {
    return Row(
      children: [
        Text(label, style: AppTextStyles.caption),
        const Spacer(),
        Text(value, style: AppTextStyles.body),
      ],
    );
  }

  // ===== Bottom Bar =====
  Widget _bottomBar() {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.08),
            blurRadius: 16,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: AppButton(
          label: 'تأكيد الطلب (${widget.total.toStringAsFixed(0)} DA)',
          icon: Icons.check_circle_rounded,
          color: AppColors.success,
          loading: _submitting,
          onPressed: _submit,
        ),
      ),
    );
  }

  // ===== Success Dialog =====
  Widget _successDialog(int? orderId) {
    return Dialog(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.xl),
      ),
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 80, height: 80,
              decoration: BoxDecoration(
                color: AppColors.success.withValues(alpha: 0.12),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.check_circle_rounded,
                  color: AppColors.success, size: 50),
            ),
            const SizedBox(height: 16),
            Text('🎉 تم الطلب بنجاح',
                style: AppTextStyles.h3, textAlign: TextAlign.center),
            const SizedBox(height: 8),
            if (orderId != null)
              Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 14, vertical: 8),
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(AppRadius.md),
                ),
                child: Text(
                  '#$orderId',
                  style: AppTextStyles.h3.copyWith(
                    color: AppColors.primary,
                    fontSize: 20,
                  ),
                ),
              ),
            const SizedBox(height: 12),
            Text(
              'سنتواصل معك قريباً لتفاصيل التوصيل',
              textAlign: TextAlign.center,
              style: AppTextStyles.caption,
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              child: AppButton(
                label: 'حسناً',
                color: AppColors.success,
                onPressed: () => Navigator.pop(context),
              ),
            ),
          ],
        ),
      ),
    );
  }
}