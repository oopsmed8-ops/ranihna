import 'package:flutter/material.dart';
import '../core/app_strings.dart';
import '../core/localized_text.dart';
import 'package:flutter/services.dart';
import '../core/tracking_manager.dart';
import '../models/delivery_model.dart';
import '../services/delivery_service.dart';
import '../theme/app_colors.dart';
import '../theme/app_radius.dart';
import '../theme/app_shadows.dart';
import '../theme/app_text_styles.dart';
import 'orders_screen.dart';

import 'package:test_flutter/widgets/common/safe_row.dart';
class DeliveryScreen extends StatefulWidget {
  const DeliveryScreen({super.key});

  @override
  State<DeliveryScreen> createState() => _DeliveryScreenState();
}

class _DeliveryScreenState extends State<DeliveryScreen> {
  DeliveryType _type = DeliveryType.normal;
  PackageSize _size = PackageSize.small;

  final _fromCtrl = TextEditingController();
  final _toCtrl = TextEditingController();
  final _nameCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _notesCtrl = TextEditingController();

  bool _submitting = false;

  @override
  void initState() {
    super.initState();
    _fromCtrl.addListener(_onChanged);
    _toCtrl.addListener(_onChanged);
    _nameCtrl.addListener(_onChanged);
    _phoneCtrl.addListener(_onChanged);
  }

  void _onChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _fromCtrl.dispose();
    _toCtrl.dispose();
    _nameCtrl.dispose();
    _phoneCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  double get _total =>
      _type.price + _size.extraCost;

  bool get _canSubmit {
    final check = DeliveryService.validate(
      fromAddress: _fromCtrl.text,
      toAddress: _toCtrl.text,
      recipientName: _nameCtrl.text,
      recipientPhone: _phoneCtrl.text,
    );
    return check['valid'] == true;
  }

  Future<void> _submit() async {
    if (_submitting) return;
    if (!_canSubmit) {
      final check = DeliveryService.validate(
        fromAddress: _fromCtrl.text,
        toAddress: _toCtrl.text,
        recipientName: _nameCtrl.text,
        recipientPhone: _phoneCtrl.text,
      );
      _snack(check['message'] ?? 'تحقق من البيانات', isError: true);
      return;
    }

    final confirmed = await _showConfirmSheet();
    if (confirmed != true) return;

    setState(() => _submitting = true);

    TrackingManager.trackClick(
      'delivery_submit',
      '${_type.label} - ${_size.label}',
      'DeliveryScreen',
    );

    final res = await DeliveryService.createDeliveryOrder(
      type: _type,
      size: _size,
      fromAddress: _fromCtrl.text,
      toAddress: _toCtrl.text,
      recipientName: _nameCtrl.text,
      recipientPhone: _phoneCtrl.text,
      notes: _notesCtrl.text,
    );

    if (!mounted) return;
    setState(() => _submitting = false);

    if (res['success'] == true) {
      await _showSuccessDialog(res);
      if (!mounted) return;
      Navigator.pop(context, true);
    } else {
      _snack(res['message'] ?? 'فشل الإرسال', isError: true);
    }
  }

  Future<bool?> _showConfirmSheet() {
    return showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => Container(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surface,
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
        child: SafeArea(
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
              Text(AppStrings.confirmDelivery,
                  style: AppTextStyles.h3, textAlign: TextAlign.center),
              const SizedBox(height: 20),
              _row(AppStrings.auto('النوع'), '${_type.icon} ${_type.label}'),
              _row(AppStrings.auto('الحجم'), '${_size.icon} ${_size.label}'),
              _row(AppStrings.auto('من'), _fromCtrl.text),
              _row(AppStrings.auto('إلى'), _toCtrl.text),
              _row(AppStrings.auto('المستلم'), _nameCtrl.text),
              _row(AppStrings.auto('الهاتف'), DeliveryService.formatPhone(_phoneCtrl.text)),
              const Divider(height: 24),
              _row(AppStrings.auto('تكلفة التوصيل'), '${_type.price.toStringAsFixed(0)} DA'),
              if (_size.extraCost > 0)
                _row(AppStrings.auto('زيادة الحجم'), '+${_size.extraCost.toStringAsFixed(0)} DA'),
              const Divider(height: 24),
              _row(AppStrings.auto('المجموع'), '${_total.toStringAsFixed(0)} DA',
                  bold: true, color: AppColors.success, large: true),
              const SizedBox(height: 24),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.pop(context, false),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.textSecondary,
                        side: const BorderSide(color: AppColors.border),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(AppRadius.md),
                        ),
                        padding: const EdgeInsets.symmetric(vertical: 14),
                      ),
                      child: Text(AppStrings.cancel),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    flex: 2,
                    child: ElevatedButton.icon(
                      onPressed: () => Navigator.pop(context, true),
                      icon: const Icon(Icons.check_circle_rounded, size: 18),
                      label: Text(AppStrings.confirm),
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
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _row(String label, String value,
      {bool bold = false, Color? color, bool large = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: AppTextStyles.caption),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.left,
              style: TextStyle(
                fontSize: large ? 18 : 13,
                fontWeight: bold ? FontWeight.w800 : FontWeight.w600,
                color: color ?? AppColors.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _showSuccessDialog(Map<String, dynamic> res) async {
    final data = res['data'] as Map?;
    final orderId = res['order_id'];

    await showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => Dialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.xl),
        ),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 80,
                height: 80,
                decoration: BoxDecoration(
                  color: const Color(0xFF26A69A).withValues(alpha: 0.12),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.local_shipping_rounded,
                  color: Color(0xFF26A69A),
                  size: 50,
                ),
              ),
              const SizedBox(height: 16),
              Text('🚚 ${AppStrings.deliveryReady}',
                  style: AppTextStyles.h3, textAlign: TextAlign.center),
              const SizedBox(height: 8),
              if (orderId != null)
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 14, vertical: 8),
                  decoration: BoxDecoration(
                    color: const Color(0xFF26A69A).withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(AppRadius.md),
                  ),
                  child: Text(
                    '#$orderId',
                    style: AppTextStyles.h3.copyWith(
                      color: const Color(0xFF26A69A),
                      fontSize: 20,
                    ),
                  ),
                ),
              const SizedBox(height: 12),
              if (data != null)
                Text(
                  '${data['type']}\n'
                  '${(data['total'] as num).toStringAsFixed(0)} DA',
                  textAlign: TextAlign.center,
                  style: AppTextStyles.caption,
                ),
              const SizedBox(height: 20),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.pop(context),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: const Color(0xFF26A69A),
                        side: const BorderSide(color: Color(0xFF26A69A)),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(AppRadius.md),
                        ),
                        padding: const EdgeInsets.symmetric(vertical: 12),
                      ),
                      child: Text(AppStrings.ok),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: () {
                        Navigator.pop(context);
                        Navigator.pop(context, true);
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const OrdersScreen(),
                          ),
                        );
                      },
                      icon: const Icon(Icons.receipt_long_rounded, size: 18),
                      label: Text(AppStrings.myOrders),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF26A69A),
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(AppRadius.md),
                        ),
                        padding: const EdgeInsets.symmetric(vertical: 12),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _snack(String msg, {bool isError = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        behavior: SnackBarBehavior.floating,
        backgroundColor: isError ? AppColors.error : null,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        title: Text('🚚 ${AppStrings.delivery}'),
        backgroundColor: Theme.of(context).colorScheme.surface,
        foregroundColor: Theme.of(context).colorScheme.onSurface,
        surfaceTintColor: Colors.transparent,
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            _hero(),
            const SizedBox(height: 20),
            _sectionTitle(AppStrings.auto('① نوع التوصيل'), '1'),
            const SizedBox(height: 10),
            _buildTypes(),
            const SizedBox(height: 20),
            _sectionTitle(AppStrings.auto('② حجم الطرد'), '2'),
            const SizedBox(height: 10),
            _buildSizes(),
            const SizedBox(height: 20),
            _sectionTitle(AppStrings.auto('③ عنوان الاستلام'), '3'),
            const SizedBox(height: 10),
            _buildAddressField(
              controller: _fromCtrl,
              icon: Icons.location_on_rounded,
              hint: AppStrings.auto('من أين نستلم الطرد؟'),
            ),
            const SizedBox(height: 20),
            _sectionTitle(AppStrings.auto('④ عنوان التسليم'), '4'),
            const SizedBox(height: 10),
            _buildAddressField(
              controller: _toCtrl,
              icon: Icons.location_on_outlined,
              hint: AppStrings.auto('إلى أين نوصّل الطرد؟'),
            ),
            const SizedBox(height: 20),
            _sectionTitle(AppStrings.auto('⑤ بيانات المستلم'), '5'),
            const SizedBox(height: 10),
            _buildNameField(),
            const SizedBox(height: 10),
            _buildPhoneField(),
            const SizedBox(height: 20),
            _sectionTitle(AppStrings.auto('⑥ ملاحظات'), '6'),
            const SizedBox(height: 10),
            _buildNotesField(),
            const SizedBox(height: 24),
            _buildSummary(),
            const SizedBox(height: 16),
            _buildSubmitButton(),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  Widget _hero() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF26A69A), Color(0xFF00695C)],
        ),
        borderRadius: BorderRadius.circular(AppRadius.xl),
        boxShadow: AppShadows.colored(const Color(0xFF26A69A)),
      ),
      child: Row(
        children: [
          Container(
            width: 60,
            height: 60,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(16),
            ),
            child: const Icon(Icons.delivery_dining_rounded,
                color: Colors.white, size: 32),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(AppStrings.deliverSafely,
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                    )),
                SizedBox(height: 4),
                Text(AppStrings.fromYourPlace,
                    style: TextStyle(color: Colors.white70, fontSize: 12)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _sectionTitle(String title, String number) {
    return SafeRow(
      children: [
        Container(
          width: 28,
          height: 28,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: const Color(0xFF26A69A).withValues(alpha: 0.15),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Text(number,
              style: const TextStyle(
                color: Color(0xFF26A69A),
                fontWeight: FontWeight.w800,
                fontSize: 13,
              )),
        ),
        const SizedBox(width: 10),
        Text(title, style: AppTextStyles.h3.copyWith(fontSize: 15)),
      ],
    );
  }

  Widget _buildTypes() {
    return Column(
      children: DeliveryType.values.map((type) {
        final selected = _type == type;
        return Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: GestureDetector(
            onTap: () => setState(() => _type = type),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: selected
                    ? type.color.withValues(alpha: 0.08)
                    : AppColors.surface,
                borderRadius: BorderRadius.circular(AppRadius.lg),
                border: Border.all(
                  color: selected ? type.color : AppColors.border,
                  width: selected ? 1.8 : 1,
                ),
              ),
              child: Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: selected
                          ? type.color
                          : type.color.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(AppRadius.md),
                    ),
                    child: Text(type.icon,
                        style: const TextStyle(fontSize: 20)),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(type.label, style: AppTextStyles.title),
                        Text(type.description,
                            style: AppTextStyles.caption
                                .copyWith(fontSize: 11)),
                      ],
                    ),
                  ),
                  Text(
                    '${type.price.toStringAsFixed(0)} DA',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      color: type.color,
                    ),
                  ),
                  if (selected) ...[
                    const SizedBox(width: 8),
                    Icon(Icons.check_circle_rounded, color: type.color),
                  ],
                ],
              ),
            ),
          ),
        );
      }).toList(),
    );
  }

  Widget _buildSizes() {
    return SafeRow(
      children: PackageSize.values.map((size) {
        final selected = _size == size;
        return Expanded(
          child: Padding(
            padding: EdgeInsets.only(
              right: size == PackageSize.large ? 0 : 8,
            ),
            child: GestureDetector(
              onTap: () => setState(() => _size = size),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                padding: const EdgeInsets.symmetric(vertical: 14),
                decoration: BoxDecoration(
                  color: selected
                      ? const Color(0xFF26A69A).withValues(alpha: 0.12)
                      : AppColors.surface,
                  borderRadius: BorderRadius.circular(AppRadius.md),
                  border: Border.all(
                    color: selected
                        ? const Color(0xFF26A69A)
                        : AppColors.border,
                    width: selected ? 1.8 : 1,
                  ),
                ),
                child: Column(
                  children: [
                    Text(size.icon, style: const TextStyle(fontSize: 22)),
                    const SizedBox(height: 6),
                    Text(
                      size.label,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: selected
                            ? const Color(0xFF26A69A)
                            : AppColors.textPrimary,
                      ),
                    ),
                    Text(
                      size.description,
                      style: AppTextStyles.caption.copyWith(fontSize: 9),
                    ),
                    if (size.extraCost > 0)
                      Text(
                        '+${size.extraCost.toStringAsFixed(0)} DA',
                        style: TextStyle(
                          fontSize: 9,
                          fontWeight: FontWeight.w700,
                          color: AppColors.warning,
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        );
      }).toList(),
    );
  }

  Widget _buildAddressField({
    required TextEditingController controller,
    required IconData icon,
    required String hint,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          Icon(icon, color: const Color(0xFF26A69A), size: 22),
          const SizedBox(width: 10),
          Expanded(
            child: TextField(
              controller: controller,
              maxLines: 2,
              minLines: 1,
              decoration: InputDecoration(
                hintText: hint,
                border: InputBorder.none,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNameField() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          const Icon(Icons.person_outline_rounded,
              color: Color(0xFF26A69A), size: 22),
          const SizedBox(width: 10),
          Expanded(
            child: TextField(
              controller: _nameCtrl,
              decoration: InputDecoration(
                hintText: AppStrings.recipientName,
                border: InputBorder.none,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPhoneField() {
    final phoneCheck = DeliveryService.validate(
      fromAddress: 'ok',
      toAddress: 'ok',
      recipientName: 'ok',
      recipientPhone: _phoneCtrl.text,
    );
    final hasError = _phoneCtrl.text.isNotEmpty &&
        phoneCheck['valid'] != true;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(
          color: hasError ? AppColors.error : AppColors.border,
          width: hasError ? 1.5 : 1,
        ),
      ),
      child: Row(
        children: [
          const Icon(Icons.phone_android_rounded,
              color: Color(0xFF26A69A), size: 22),
          const SizedBox(width: 10),
          Expanded(
            child: TextField(
              controller: _phoneCtrl,
              keyboardType: TextInputType.phone,
              maxLength: 13,
              inputFormatters: [
                FilteringTextInputFormatter.allow(RegExp(r'[\d\s-]')),
              ],
              decoration: const InputDecoration(
                hintText: '0556 12 34 56',
                border: InputBorder.none,
                counterText: '',
              ),
            ),
          ),
          if (_phoneCtrl.text.isNotEmpty)
            Icon(
              phoneCheck['valid'] == true
                  ? Icons.check_circle_rounded
                  : Icons.error_rounded,
              color: phoneCheck['valid'] == true
                  ? AppColors.success
                  : AppColors.error,
              size: 20,
            ),
        ],
      ),
    );
  }

  Widget _buildNotesField() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          const Icon(Icons.notes_rounded,
              color: Color(0xFF26A69A), size: 22),
          const SizedBox(width: 10),
          Expanded(
            child: TextField(
              controller: _notesCtrl,
              maxLines: 2,
              decoration: InputDecoration(
                hintText: AppStrings.additionalNotesOptional,
                border: InputBorder.none,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSummary() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            const Color(0xFF26A69A).withValues(alpha: 0.08),
            const Color(0xFF26A69A).withValues(alpha: 0.02),
          ],
        ),
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(
            color: const Color(0xFF26A69A).withValues(alpha: 0.2)),
      ),
      child: Column(
        children: [
          _row(AppStrings.auto('التوصيل'), '${_type.price.toStringAsFixed(0)} DA'),
          if (_size.extraCost > 0) ...[
            const SizedBox(height: 6),
            _row(AppStrings.auto('الحجم (${_size.label})'),
                '+${_size.extraCost.toStringAsFixed(0)} DA',
                color: AppColors.warning),
          ],
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 10),
            child: Divider(height: 1),
          ),
          SafeRow(
            children: [
              Text(AppStrings.total,
                  style: AppTextStyles.h3.copyWith(fontSize: 15)),
              const Spacer(),
              Text(
                '${_total.toStringAsFixed(0)} DA',
                style: AppTextStyles.h3.copyWith(
                  color: const Color(0xFF26A69A),
                  fontSize: 22,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSubmitButton() {
    return SizedBox(
      height: 54,
      child: ElevatedButton.icon(
        onPressed: _canSubmit && !_submitting ? _submit : null,
        icon: _submitting
            ? const SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(
                  color: Colors.white,
                  strokeWidth: 2.5,
                ),
              )
            : const Icon(Icons.local_shipping_rounded),
        label: Text(
          _submitting ? AppStrings.auto('جاري الإرسال...') : AppStrings.auto('🚚 تأكيد التوصيل'),
          style: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w800,
          ),
        ),
        style: ElevatedButton.styleFrom(
          backgroundColor: const Color(0xFF26A69A),
          foregroundColor: Colors.white,
          disabledBackgroundColor: AppColors.border,
          disabledForegroundColor: AppColors.textHint,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.md),
          ),
        ),
      ),
    );
  }
}