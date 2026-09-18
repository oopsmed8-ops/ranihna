import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../core/tracking_manager.dart';
import '../models/installment_model.dart';
import '../services/installment_service.dart';
import '../theme/app_colors.dart';
import '../theme/app_radius.dart';
import '../theme/app_shadows.dart';
import '../theme/app_text_styles.dart';
import 'orders_screen.dart';

class InstallmentScreen extends StatefulWidget {
  const InstallmentScreen({super.key});

  @override
  State<InstallmentScreen> createState() => _InstallmentScreenState();
}

class _InstallmentScreenState extends State<InstallmentScreen> {
  final _titleCtrl = TextEditingController(text: 'طلب تقسيط');
  final _priceCtrl = TextEditingController();
  final _downCtrl = TextEditingController(text: '0');
  final _notesCtrl = TextEditingController();

  InstallmentPlan _plan = kInstallmentPlans[0];
  bool _submitting = false;

  @override
  void initState() {
    super.initState();
    _priceCtrl.addListener(_onChanged);
    _downCtrl.addListener(_onChanged);
  }

  void _onChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _priceCtrl.dispose();
    _downCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  double get _price => double.tryParse(_priceCtrl.text.trim()) ?? 0;
  double get _down => double.tryParse(_downCtrl.text.trim()) ?? 0;

  InstallmentData? get _data => _price > 0
      ? InstallmentData.compute(
          productPrice: _price,
          plan: _plan,
          downPayment: _down,
        )
      : null;

  bool get _canSubmit {
    final check = InstallmentService.validate(
      productPrice: _price,
      plan: _plan,
      downPayment: _down,
    );
    return check['valid'] == true;
  }

  Future<void> _submit() async {
    if (_submitting) return;
    if (!_canSubmit) {
      final check = InstallmentService.validate(
        productPrice: _price,
        plan: _plan,
        downPayment: _down,
      );
      _snack(check['message'] ?? 'تحقق من البيانات', isError: true);
      return;
    }

    final confirmed = await _showConfirmSheet();
    if (confirmed != true) return;

    setState(() => _submitting = true);

    TrackingManager.trackClick(
      'installment_submit',
      '${_plan.months} months',
      'InstallmentScreen',
    );

    final res = await InstallmentService.createInstallmentOrder(
      title: _titleCtrl.text.trim(),
      productPrice: _price,
      plan: _plan,
      downPayment: _down,
      notes: _notesCtrl.text.trim(),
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
    final data = _data!;

    return showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => Container(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
        decoration: const BoxDecoration(
          color: AppColors.surface,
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
              Text('تأكيد التقسيط',
                  style: AppTextStyles.h3, textAlign: TextAlign.center),
              const SizedBox(height: 20),
              _row('السعر الأصلي', '${data.productPrice.toStringAsFixed(0)} DA'),
              _row('الدفعة الأولى', '${data.downPayment.toStringAsFixed(0)} DA'),
              _row('الخطة', data.plan.labelAr),
              if (data.interestAmount > 0)
                _row('الفوائد', '+${data.interestAmount.toStringAsFixed(0)} DA',
                    color: AppColors.warning),
              const Divider(height: 24),
              _row('المجموع', '${data.totalWithInterest.toStringAsFixed(0)} DA',
                  bold: true),
              _row(
                'القسط الشهري',
                '${data.monthlyPayment.toStringAsFixed(0)} DA × ${_plan.months}',
                bold: true,
                color: AppColors.success,
                large: true,
              ),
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
                      child: const Text('إلغاء'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    flex: 2,
                    child: ElevatedButton.icon(
                      onPressed: () => Navigator.pop(context, true),
                      icon: const Icon(Icons.check_circle_rounded, size: 18),
                      label: const Text('تأكيد الطلب'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFFBA68C8),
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
        children: [
          Text(label, style: AppTextStyles.caption),
          const Spacer(),
          Text(
            value,
            style: TextStyle(
              fontSize: large ? 18 : 14,
              fontWeight: bold ? FontWeight.w800 : FontWeight.w600,
              color: color ?? AppColors.textPrimary,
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
                  color: const Color(0xFFBA68C8).withValues(alpha: 0.12),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.check_circle_rounded,
                  color: Color(0xFFBA68C8),
                  size: 50,
                ),
              ),
              const SizedBox(height: 16),
              Text('🎉 تم الطلب',
                  style: AppTextStyles.h3, textAlign: TextAlign.center),
              const SizedBox(height: 8),
              if (orderId != null)
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 14, vertical: 8),
                  decoration: BoxDecoration(
                    color: const Color(0xFFBA68C8).withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(AppRadius.md),
                  ),
                  child: Text(
                    '#$orderId',
                    style: AppTextStyles.h3.copyWith(
                      color: const Color(0xFFBA68C8),
                      fontSize: 20,
                    ),
                  ),
                ),
              const SizedBox(height: 12),
              if (data != null)
                Text(
                  '${data['plan']}\n'
                  '${(data['monthly'] as num).toStringAsFixed(0)} DA × ${data['months']}',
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
                        foregroundColor: const Color(0xFFBA68C8),
                        side: const BorderSide(color: Color(0xFFBA68C8)),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(AppRadius.md),
                        ),
                        padding: const EdgeInsets.symmetric(vertical: 12),
                      ),
                      child: const Text('حسناً'),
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
                      label: const Text('طلباتي'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFFBA68C8),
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
    final data = _data;

    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: AppBar(
        title: const Text('💰 التقسيط'),
        backgroundColor: const Color(0xFFBA68C8),
        foregroundColor: Colors.white,
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            _hero(),
            const SizedBox(height: 20),
            _sectionTitle('① السعر', '1'),
            const SizedBox(height: 10),
            _buildPriceField(),
            const SizedBox(height: 20),
            _sectionTitle('② الدفعة الأولى', '2'),
            const SizedBox(height: 10),
            _buildDownPaymentField(),
            const SizedBox(height: 20),
            _sectionTitle('③ خطة التقسيط', '3'),
            const SizedBox(height: 10),
            _buildPlans(),
            const SizedBox(height: 20),
            _sectionTitle('④ ملاحظات', '4'),
            const SizedBox(height: 10),
            _buildNotesField(),
            const SizedBox(height: 24),
            if (data != null && data.isValid) _buildSummary(data),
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
          colors: [Color(0xFFBA68C8), Color(0xFF7B1FA2)],
        ),
        borderRadius: BorderRadius.circular(AppRadius.xl),
        boxShadow: AppShadows.colored(const Color(0xFFBA68C8)),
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
            child: const Icon(Icons.calendar_month_rounded,
                color: Colors.white, size: 32),
          ),
          const SizedBox(width: 14),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('قسّم مشترياتك',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                    )),
                SizedBox(height: 4),
                Text('خطط مرنة تصل إلى 12 شهر',
                    style: TextStyle(color: Colors.white70, fontSize: 12)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _sectionTitle(String title, String number) {
    return Row(
      children: [
        Container(
          width: 28,
          height: 28,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: const Color(0xFFBA68C8).withValues(alpha: 0.15),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Text(number,
              style: const TextStyle(
                color: Color(0xFFBA68C8),
                fontWeight: FontWeight.w800,
                fontSize: 13,
              )),
        ),
        const SizedBox(width: 10),
        Text(title, style: AppTextStyles.h3.copyWith(fontSize: 15)),
      ],
    );
  }

  Widget _buildPriceField() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          const Icon(Icons.attach_money_rounded,
              color: Color(0xFFBA68C8), size: 22),
          const SizedBox(width: 10),
          Expanded(
            child: TextField(
              controller: _priceCtrl,
              keyboardType: TextInputType.number,
              inputFormatters: [
                FilteringTextInputFormatter.digitsOnly,
                LengthLimitingTextInputFormatter(7),
              ],
              decoration: const InputDecoration(
                hintText: 'مثال: 50000',
                border: InputBorder.none,
              ),
            ),
          ),
          const Text('DA',
              style: TextStyle(
                fontWeight: FontWeight.w800,
                color: Color(0xFFBA68C8),
              )),
        ],
      ),
    );
  }

  Widget _buildDownPaymentField() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          const Icon(Icons.payments_outlined,
              color: Color(0xFFBA68C8), size: 22),
          const SizedBox(width: 10),
          Expanded(
            child: TextField(
              controller: _downCtrl,
              keyboardType: TextInputType.number,
              inputFormatters: [
                FilteringTextInputFormatter.digitsOnly,
                LengthLimitingTextInputFormatter(7),
              ],
              decoration: const InputDecoration(
                hintText: '0',
                border: InputBorder.none,
              ),
            ),
          ),
          const Text('DA',
              style: TextStyle(
                fontWeight: FontWeight.w800,
                color: Color(0xFFBA68C8),
              )),
        ],
      ),
    );
  }

  Widget _buildPlans() {
    return Column(
      children: kInstallmentPlans.map((plan) {
        final selected = _plan.months == plan.months;
        return Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: GestureDetector(
            onTap: () => setState(() => _plan = plan),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: selected
                    ? const Color(0xFFBA68C8).withValues(alpha: 0.08)
                    : AppColors.surface,
                borderRadius: BorderRadius.circular(AppRadius.lg),
                border: Border.all(
                  color: selected ? const Color(0xFFBA68C8) : AppColors.border,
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
                          ? const Color(0xFFBA68C8)
                          : const Color(0xFFBA68C8).withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(AppRadius.md),
                    ),
                    child: Text(
                      '${plan.months}',
                      style: TextStyle(
                        color: selected ? Colors.white : const Color(0xFFBA68C8),
                        fontWeight: FontWeight.w800,
                        fontSize: 16,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Row(
                          children: [
                            Text(plan.labelAr,
                                style: AppTextStyles.title),
                            if (plan.badge.isNotEmpty) ...[
                              const SizedBox(width: 6),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 6, vertical: 2),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFBA68C8)
                                      .withValues(alpha: 0.15),
                                  borderRadius: BorderRadius.circular(999),
                                ),
                                child: Text(
                                  plan.badge,
                                  style: const TextStyle(
                                    fontSize: 9,
                                    fontWeight: FontWeight.w800,
                                    color: Color(0xFFBA68C8),
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                        Text(
                          plan.interestRate == 0
                              ? 'بدون فوائد'
                              : 'فائدة ${(plan.interestRate * 100).toStringAsFixed(0)}%',
                          style: AppTextStyles.caption.copyWith(fontSize: 11),
                        ),
                      ],
                    ),
                  ),
                  if (selected)
                    const Icon(Icons.check_circle_rounded,
                        color: Color(0xFFBA68C8)),
                ],
              ),
            ),
          ),
        );
      }).toList(),
    );
  }

  Widget _buildNotesField() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          const Icon(Icons.notes_rounded,
              color: Color(0xFFBA68C8), size: 22),
          const SizedBox(width: 10),
          Expanded(
            child: TextField(
              controller: _notesCtrl,
              maxLines: 2,
              decoration: const InputDecoration(
                hintText: 'ملاحظات إضافية (اختياري)',
                border: InputBorder.none,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSummary(InstallmentData data) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            const Color(0xFFBA68C8).withValues(alpha: 0.08),
            const Color(0xFFBA68C8).withValues(alpha: 0.02),
          ],
        ),
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(
            color: const Color(0xFFBA68C8).withValues(alpha: 0.2)),
      ),
      child: Column(
        children: [
          _row('السعر الأصلي', '${data.productPrice.toStringAsFixed(0)} DA'),
          const SizedBox(height: 6),
          _row('الدفعة الأولى', '${data.downPayment.toStringAsFixed(0)} DA'),
          if (data.interestAmount > 0) ...[
            const SizedBox(height: 6),
            _row('الفوائد',
                '+${data.interestAmount.toStringAsFixed(0)} DA',
                color: AppColors.warning),
          ],
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 10),
            child: Divider(height: 1),
          ),
          Row(
            children: [
              Text('القسط الشهري',
                  style: AppTextStyles.h3.copyWith(fontSize: 15)),
              const Spacer(),
              Text(
                '${data.monthlyPayment.toStringAsFixed(0)} DA',
                style: AppTextStyles.h3.copyWith(
                  color: const Color(0xFFBA68C8),
                  fontSize: 22,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            '× ${data.plan.months} شهر = ${data.totalWithInterest.toStringAsFixed(0)} DA',
            style: AppTextStyles.caption.copyWith(fontSize: 11),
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
            : const Icon(Icons.calendar_month_rounded),
        label: Text(
          _submitting ? 'جاري الإرسال...' : '💰 تأكيد التقسيط',
          style: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w800,
          ),
        ),
        style: ElevatedButton.styleFrom(
          backgroundColor: const Color(0xFFBA68C8),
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