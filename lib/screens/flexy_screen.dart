import 'package:flutter/material.dart';
import '../core/app_strings.dart';
import 'package:flutter/services.dart';
import '../core/tracking_manager.dart';
import '../models/network_model.dart';
import '../services/flexy_service.dart';
import '../theme/app_colors.dart';
import '../theme/app_radius.dart';
import '../theme/app_shadows.dart';
import '../theme/app_text_styles.dart';
import 'orders_screen.dart';
import '../core/session_manager.dart';

import 'package:test_flutter/widgets/common/safe_row.dart';
class FlexyScreen extends StatefulWidget {
  const FlexyScreen({super.key});

  @override
  State<FlexyScreen> createState() => _FlexyScreenState();
}

class _FlexyScreenState extends State<FlexyScreen> {
  NetworkType? _network;
  FlexyOperationType _operation = FlexyOperationType.recharge;
  final _phoneCtrl = TextEditingController();
  int? _selectedAmount;
  final _customAmountCtrl = TextEditingController();
  bool _useCustomAmount = false;
  bool _submitting = false;

  @override
  void initState() {
    super.initState();
    _phoneCtrl.addListener(_onChanged);
    _customAmountCtrl.addListener(_onChanged);
    _loadUserPhone();
  }

  Future<void> _loadUserPhone() async {
    try {
      final u = await SessionManager.getUser();
      if (u != null && u['phone'] != null) {
        final phone = u['phone'].toString();
        if (phone.isNotEmpty && mounted) {
          _phoneCtrl.text = phone;
        }
      }
    } catch (_) {}
  }

  void _onChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _phoneCtrl.dispose();
    _customAmountCtrl.dispose();
    super.dispose();
  }

  int get _currentAmount {
    if (_useCustomAmount) {
      return int.tryParse(_customAmountCtrl.text.trim()) ?? 0;
    }
    return _selectedAmount ?? 0;
  }

  bool get _canSubmit =>
      FlexyService.canSubmit(
        network: _network,
        phone: _phoneCtrl.text,
        amount: _currentAmount > 0 ? _currentAmount : null,
      )['can'] ==
      true;

  Future<void> _submit() async {
    if (_submitting) return;
    if (!_canSubmit) {
      final check = FlexyService.canSubmit(
        network: _network,
        phone: _phoneCtrl.text,
        amount: _currentAmount > 0 ? _currentAmount : null,
      );
      _snack(check['reason'] ?? AppStrings.checkData, isError: true);
      return;
    }

    final network = _network!;
    final phone = _phoneCtrl.text.trim();
    final amount = _currentAmount;

    final confirmed = await _showConfirmSheet(network, phone, amount);
    if (confirmed != true) return;

    setState(() => _submitting = true);

    TrackingManager.trackClick(
      'flexy_submit',
      '${network.name} $amount',
      'FlexyScreen',
    );

    final res = await FlexyService.createFlexyOrder(
      network: network,
      operationType: _operation,
      phone: phone,
      amount: amount,
      isOtherNumber: false,
    );

    if (!mounted) return;
    setState(() => _submitting = false);

    if (res['success'] == true) {
      await _showSuccessDialog(res);
      if (!mounted) return;
      Navigator.pop(context, true);
    } else {
      _snack(res['message'] ?? AppStrings.sendFailed, isError: true);
    }
  }

  Future<bool?> _showConfirmSheet(
      NetworkType network, String phone, int amount) {
    final networkInfo = kNetworks.firstWhere((n) => n.type == network);
    final calc = FlexyService.calculateCommission(amount);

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
              Text(AppStrings.confirmOperation,
                  style: AppTextStyles.h3, textAlign: TextAlign.center),
              const SizedBox(height: 20),

              _confirmRow(AppStrings.flexyChooseNetwork, '${networkInfo.logo} ${networkInfo.nameAr}'),
              _confirmRow(AppStrings.flexyOperationType, '${_operation.icon} ${_operation.label}'),
              _confirmRow(AppStrings.phoneNumber, FlexyService.formatPhone(phone)),
              const Divider(height: 24),
              _confirmRow(AppStrings.amount, '${calc['amount']} DA', bold: true),
              _confirmRow(AppStrings.flexyCommission, '${calc['commission']} DA'),
              const Divider(height: 24),
              _confirmRow(
                AppStrings.total,
                '${calc['total']} DA',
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
                      child: Text(AppStrings.cancel),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    flex: 2,
                    child: ElevatedButton.icon(
                      onPressed: () => Navigator.pop(context, true),
                      icon: const Icon(Icons.check_circle_rounded, size: 18),
                      label: Text(AppStrings.confirmShipping),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.success,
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

  Widget _confirmRow(
    String label,
    String value, {
    bool bold = false,
    Color? color,
    bool large = false,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: SafeRow(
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
                  color: AppColors.success.withValues(alpha: 0.12),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.check_circle_rounded,
                  color: AppColors.success,
                  size: 50,
                ),
              ),
              const SizedBox(height: 16),
              Text('🎉 ${AppStrings.orderSuccess}',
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
              if (data != null)
                Text(
                  '${data['network']} — ${data['operation']}\n'
                  '${data['amount']} DA',
                  textAlign: TextAlign.center,
                  style: AppTextStyles.caption,
                ),
              const SizedBox(height: 8),
              Text(
                AppStrings.processInMinutes,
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
                        foregroundColor: AppColors.primary,
                        side: const BorderSide(color: AppColors.primary),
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
                        backgroundColor: AppColors.primary,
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
    final calc = _currentAmount > 0
        ? FlexyService.calculateCommission(_currentAmount)
        : null;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        title: Text('📱 ${AppStrings.flexy}'),
        backgroundColor: Theme.of(context).colorScheme.surface,
        foregroundColor: Theme.of(context).colorScheme.onSurface,
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            _buildHero(),
            const SizedBox(height: 20),
            _sectionTitle('① ${AppStrings.flexyChooseNetwork}', '1'),
            const SizedBox(height: 10),
            _buildNetworks(),
            const SizedBox(height: 20),
            _sectionTitle('② ${AppStrings.flexyOperationType}', '2'),
            const SizedBox(height: 10),
            _buildOperationType(),
            const SizedBox(height: 20),
            _sectionTitle('③ ${AppStrings.phoneNumber}', '3'),
            const SizedBox(height: 10),
            _buildPhoneField(),
            const SizedBox(height: 20),
            _sectionTitle('④ ${AppStrings.amount}', '4'),
            const SizedBox(height: 10),
            _buildAmounts(),
            const SizedBox(height: 24),
            if (calc != null) _buildSummary(calc),
            const SizedBox(height: 16),
            _buildSubmitButton(),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  Widget _buildHero() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF45B7D1), Color(0xFF2980B9)],
        ),
        borderRadius: BorderRadius.circular(AppRadius.xl),
        boxShadow: AppShadows.colored(const Color(0xFF45B7D1)),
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
            child: const Icon(Icons.sim_card_rounded,
                color: Colors.white, size: 32),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(AppStrings.rechargeEasily,
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                    )),
                SizedBox(height: 4),
                Text(AppStrings.algerianNetworks,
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
            color: AppColors.flexy.withValues(alpha: 0.15),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Text(number,
              style: const TextStyle(
                color: AppColors.flexy,
                fontWeight: FontWeight.w800,
                fontSize: 13,
              )),
        ),
        const SizedBox(width: 10),
        Text(title, style: AppTextStyles.h3.copyWith(fontSize: 15)),
      ],
    );
  }

  Widget _buildNetworks() {
    return SafeRow(
      children: kNetworks.map((n) {
        final selected = _network == n.type;
        return Expanded(
          child: Padding(
            padding: EdgeInsets.only(
              right: n.type == NetworkType.ooredoo ? 0 : 8,
            ),
            child: GestureDetector(
              onTap: () => setState(() => _network = n.type),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                padding: const EdgeInsets.symmetric(vertical: 14),
                decoration: BoxDecoration(
                  gradient: selected
                      ? LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [n.color, n.colorDark],
                        )
                      : null,
                  color: selected ? null : Theme.of(context).colorScheme.surface,
                  borderRadius: BorderRadius.circular(AppRadius.lg),
                  border: Border.all(
                    color: selected ? Colors.transparent : AppColors.border,
                    width: 1.5,
                  ),
                  boxShadow: selected
                      ? AppShadows.colored(n.color)
                      : AppShadows.soft,
                ),
                child: Column(
                  children: [
                    Text(n.logo, style: const TextStyle(fontSize: 24)),
                    const SizedBox(height: 6),
                    Text(
                      n.name,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: selected
                            ? Colors.white
                            : AppColors.textPrimary,
                      ),
                    ),
                    if (selected) ...[
                      const SizedBox(height: 4),
                      const Icon(Icons.check_circle_rounded,
                          color: Colors.white, size: 16),
                    ],
                  ],
                ),
              ),
            ),
          ),
        );
      }).toList(),
    );
  }

  Widget _buildOperationType() {
    return SafeRow(
      children: FlexyOperationType.values.map((op) {
        final selected = _operation == op;
        return Expanded(
          child: Padding(
            padding: EdgeInsets.only(
              right: op == FlexyOperationType.bill ? 0 : 8,
            ),
            child: GestureDetector(
              onTap: () => setState(() => _operation = op),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                padding: const EdgeInsets.symmetric(vertical: 14),
                decoration: BoxDecoration(
                  color: selected
                      ? AppColors.flexy.withValues(alpha: 0.12)
                      : Theme.of(context).colorScheme.surface,
                  borderRadius: BorderRadius.circular(AppRadius.md),
                  border: Border.all(
                    color: selected ? AppColors.flexy : AppColors.border,
                    width: selected ? 1.8 : 1,
                  ),
                ),
                child: SafeRow(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(op.icon, style: const TextStyle(fontSize: 18)),
                    const SizedBox(width: 8),
                    Text(
                      op.label,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: selected
                            ? AppColors.flexy
                            : AppColors.textPrimary,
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

  Widget _buildPhoneField() {
    final phoneCheck = FlexyService.validatePhone(_phoneCtrl.text);
    final hasError =
        _phoneCtrl.text.isNotEmpty && phoneCheck['valid'] != true;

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
              color: AppColors.flexy, size: 22),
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

  Widget _buildAmounts() {
    return Column(
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: kFlexyPresetAmounts.map((amount) {
            final selected =
                !_useCustomAmount && _selectedAmount == amount;
            return GestureDetector(
              onTap: () => setState(() {
                _selectedAmount = amount;
                _useCustomAmount = false;
                _customAmountCtrl.clear();
              }),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                padding: const EdgeInsets.symmetric(
                    horizontal: 22, vertical: 14),
                decoration: BoxDecoration(
                  color: selected
                      ? AppColors.flexy.withValues(alpha: 0.12)
                      : Theme.of(context).colorScheme.surface,
                  borderRadius: BorderRadius.circular(AppRadius.md),
                  border: Border.all(
                    color: selected ? AppColors.flexy : AppColors.border,
                    width: selected ? 1.8 : 1,
                  ),
                ),
                child: Text(
                  '$amount DA',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: selected
                        ? AppColors.flexy
                        : AppColors.textPrimary,
                  ),
                ),
              ),
            );
          }).toList(),
        ),
        const SizedBox(height: 12),
        GestureDetector(
          onTap: () => setState(() {
            _useCustomAmount = !_useCustomAmount;
            if (_useCustomAmount) _selectedAmount = null;
          }),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: _useCustomAmount
                  ? AppColors.flexy.withValues(alpha: 0.12)
                  : Theme.of(context).colorScheme.surface,
              borderRadius: BorderRadius.circular(AppRadius.md),
              border: Border.all(
                color: _useCustomAmount ? AppColors.flexy : AppColors.border,
                width: _useCustomAmount ? 1.8 : 1,
              ),
            ),
            child: _useCustomAmount
                ? Row(
                    children: [
                      const Icon(Icons.edit_rounded,
                          color: AppColors.flexy, size: 20),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextField(
                          controller: _customAmountCtrl,
                          keyboardType: TextInputType.number,
                          autofocus: true,
                          inputFormatters: [
                            FilteringTextInputFormatter.digitsOnly,
                            LengthLimitingTextInputFormatter(6),
                          ],
                          decoration: InputDecoration(
                            hintText: AppStrings.enterAmount,
                            border: InputBorder.none,
                          ),
                        ),
                      ),
                      const Text('DA',
                          style: TextStyle(
                              fontWeight: FontWeight.w700,
                              color: AppColors.flexy)),
                    ],
                  )
                : SafeRow(
                    children: [
                      const Icon(Icons.add_circle_outline_rounded,
                          color: AppColors.flexy, size: 20),
                      SizedBox(width: 10),
                      Text(AppStrings.customAmount,
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: AppColors.flexy,
                          )),
                    ],
                  ),
          ),
        ),
      ],
    );
  }

  Widget _buildSummary(Map<String, int> calc) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            AppColors.flexy.withValues(alpha: 0.08),
            AppColors.flexy.withValues(alpha: 0.02),
          ],
        ),
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: AppColors.flexy.withValues(alpha: 0.2)),
      ),
      child: Column(
        children: [
          _summaryRow(AppStrings.amount, '${calc['amount']} DA'),
          const SizedBox(height: 6),
          _summaryRow(AppStrings.flexyCommission, '${calc['commission']} DA'),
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
                '${calc['total']} DA',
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

  Widget _summaryRow(String label, String value) {
    return SafeRow(
      children: [
        Text(label, style: AppTextStyles.caption),
        const Spacer(),
        Text(value,
            style: AppTextStyles.body.copyWith(fontWeight: FontWeight.w700)),
      ],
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
            : const Icon(Icons.rocket_launch_rounded),
        label: Text(
          _submitting ? AppStrings.submitting : AppStrings.shippingConfirm,
          style: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w800,
          ),
        ),
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.flexy,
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