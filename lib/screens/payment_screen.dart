import 'dart:async';
import '../core/app_strings.dart';
import 'package:flutter/material.dart';
import '../core/session_manager.dart';
import '../core/tracking_manager.dart';
import '../models/payment_account_model.dart';
import '../models/payment_field_config.dart';
import '../models/payment_request_model.dart';
import '../services/payment_service.dart';
import '../theme/app_colors.dart';
import '../theme/app_radius.dart';
import '../theme/app_shadows.dart';
import '../theme/app_text_styles.dart';
import '../widgets/payment/dynamic_field_builder.dart';
import '../widgets/payment/payment_account_card.dart';
import '../widgets/payment/purpose_picker.dart';
import '../widgets/payment/receipt_picker.dart';
import 'payment_history_screen.dart';
import '../core/localized_text.dart';

import 'package:test_flutter/widgets/common/safe_row.dart';
class PaymentScreen extends StatefulWidget {
  const PaymentScreen({super.key});

  @override
  State<PaymentScreen> createState() => _PaymentScreenState();
}

class _PaymentScreenState extends State<PaymentScreen> {
  final _scrollCtrl = ScrollController();

  // ═══════════════════════════════════════════════════════════
  // State
  // ═══════════════════════════════════════════════════════════
  String? _purpose;
  Map<String, dynamic> _fieldValues = {};
  final Map<String, TextEditingController> _controllers = {};

  int? _paymentAccountId;
  String? _paymentMethod;

  final _amountCtrl = TextEditingController();
  final _notesCtrl = TextEditingController();
  bool _amountManuallyEdited = false;
  bool _programmaticChange = false;

  Map<String, dynamic>? _receipt;

  bool _loadingLimits = true;
  bool _loadingAccounts = true;
  bool _submitting = false;

  PaymentRequestModel? _lastPendingRequest;
  Timer? _rateTimer;
  Duration? _timeUntilAllowed;

  double _minAmount = 100;
  double _maxAmount = 100000;
  bool _requireReceipt = true;
  int _maxReceiptBytes = 10 * 1024 * 1024;
  List<String> _allowedReceiptTypes = const ['image', 'pdf'];

  List<PaymentAccountModel> _accounts = [];

  Map<String, String> _errors = {};

  // ═══════════════════════════════════════════════════════════
  // Lifecycle
  // ═══════════════════════════════════════════════════════════
  @override
  void initState() {
    super.initState();
    _amountCtrl.addListener(_onAmountChanged);
    _load();
  }

  @override
  void dispose() {
    _rateTimer?.cancel();
    for (final c in _controllers.values) {
      c.dispose();
    }
    _amountCtrl.dispose();
    _notesCtrl.dispose();
    _scrollCtrl.dispose();
    super.dispose();
  }

  void _onAmountChanged() {
    if (_programmaticChange) return;
    final current = double.tryParse(_amountCtrl.text.trim()) ?? 0;
    final original = _computeAutoAmount();
    if (original > 0 && current != original) {
      _amountManuallyEdited = true;
    }
    setState(() => _errors.remove('amount'));
  }

  // ═══════════════════════════════════════════════════════════
  // Load
  // ═══════════════════════════════════════════════════════════
  Future<void> _load() async {
    await Future.wait([
      _loadLimits(),
      _loadAccounts(),
      _checkRateLimit(),
    ]);
  }

  Future<void> _loadLimits() async {
    try {
      final res = await PaymentService.fetchLimits();
      final limits = res['limits'] as Map? ?? {};
      if (!mounted) return;
      setState(() {
        _minAmount = _toDouble(limits['min_amount'], 100);
        _maxAmount = _toDouble(limits['max_amount'], 100000);
        _requireReceipt = limits['require_receipt'] == true;
        _maxReceiptBytes =
            _toInt(limits['max_receipt_bytes'], 10 * 1024 * 1024);
        _allowedReceiptTypes = ((limits['allowed_receipt_types'] as List?) ?? [])
            .map((e) => e.toString())
            .toList();
        _loadingLimits = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loadingLimits = false);
    }
  }

  Future<void> _loadAccounts() async {
    try {
      final accounts = await PaymentService.fetchActiveAccounts();
      if (!mounted) return;
      setState(() {
        _accounts = accounts;
        _loadingAccounts = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loadingAccounts = false);
    }
  }

  Future<void> _checkRateLimit() async {
    try {
      final requests = await PaymentService.fetchMyRequests();
      if (!mounted) return;

      final pending = requests.where((r) => r.isPending).toList();
      if (pending.isEmpty) {
        setState(() => _lastPendingRequest = null);
        return;
      }

      final last = pending.first;
      final createdAt = DateTime.tryParse(
        last.createdAt.replaceFirst(' ', 'T'),
      );
      if (createdAt == null) return;

      const rateMinutes = 5;
      final allowedAt = createdAt.add(const Duration(minutes: rateMinutes));
      final now = DateTime.now();

      if (now.isBefore(allowedAt)) {
        setState(() {
          _lastPendingRequest = last;
          _timeUntilAllowed = allowedAt.difference(now);
        });
        _startRateTimer();
      } else {
        setState(() => _lastPendingRequest = null);
      }
    } catch (_) {}
  }

  void _startRateTimer() {
    _rateTimer?.cancel();
    _rateTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      if (_timeUntilAllowed == null || _timeUntilAllowed!.inSeconds <= 0) {
        setState(() {
          _lastPendingRequest = null;
          _timeUntilAllowed = null;
        });
        _rateTimer?.cancel();
        return;
      }
      setState(() {
        _timeUntilAllowed = _timeUntilAllowed! - const Duration(seconds: 1);
      });
    });
  }

  // ═══════════════════════════════════════════════════════════
  // Purpose change
  // ═══════════════════════════════════════════════════════════
  void _onPurposeChanged(String newPurpose) {
    for (final c in _controllers.values) {
      c.dispose();
    }
    _controllers.clear();

    final config = purposeByKey(newPurpose);
    setState(() {
      _purpose = newPurpose;
      _fieldValues = {};
      _errors = {};
      _amountCtrl.clear();
      _amountManuallyEdited = false;
    });

    if (config != null) {
      for (final field in config.fields) {
        if (field.key == 'product_id' || field.key == 'unit_price') {
          continue;
        }
        if (field.type == PaymentFieldType.autocomplete ||
            field.type == PaymentFieldType.orderRef) {
          _controllers[field.key] = TextEditingController();
        } else if (field.type == PaymentFieldType.text ||
            field.type == PaymentFieldType.number ||
            field.type == PaymentFieldType.textarea) {
          _controllers[field.key] = TextEditingController(
            text: field.initialValue ?? '',
          );
          if (field.initialValue != null) {
            _fieldValues[field.key] = field.initialValue;
          }
        } else if (field.type == PaymentFieldType.dropdown) {
          if (field.initialValue != null) {
            _fieldValues[field.key] = field.initialValue;
          }
        }
      }
    }

    TrackingManager.trackClick(
      'payment_purpose_$newPurpose',
      newPurpose,
      'PaymentScreen',
    );
  }

  void _onFieldChanged(String key, dynamic value) {
    setState(() {
      _errors.remove(key);

      if (value is Map<String, dynamic>) {
        if (value.containsKey('id') && value.containsKey('price')) {
          _fieldValues['product_id'] = value['id'];
          _fieldValues['unit_price'] = value['price'];
          _fieldValues[key] = value['name'];
        } else {
          _fieldValues[key] = value['id'];
          _fieldValues['${key}_data'] = value;
        }
      } else {
        _fieldValues[key] = value;
      }

      if (!_amountManuallyEdited) {
        _updateAmountFromAutoFill();
      }
    });
  }

  double _computeAutoAmount() {
    if (_purpose == null) return 0;
    final config = purposeByKey(_purpose);
    if (config == null || !config.autoFillAmount) return 0;

    if (_purpose == 'store') {
      final unitPrice = _toDouble(_fieldValues['unit_price'], 0);
      final qty = _toInt(_fieldValues['quantity'], 1);
      return unitPrice * qty;
    }

    if (_purpose == 'delivery' || _purpose == 'repair') {
      final ref = _fieldValues['order_ref_data'];
      if (ref is Map) {
        return _toDouble(ref['total_price'], 0);
      }
    }

    return 0;
  }

  void _updateAmountFromAutoFill() {
    final auto = _computeAutoAmount();
    if (auto <= 0) return;
    _programmaticChange = true;
    _amountCtrl.text = auto.toStringAsFixed(0);
    _programmaticChange = false;
  }

  void _restoreAutoAmount() {
    final auto = _computeAutoAmount();
    if (auto <= 0) return;
    _programmaticChange = true;
    _amountCtrl.text = auto.toStringAsFixed(0);
    _programmaticChange = false;
    setState(() {
      _amountManuallyEdited = false;
      _errors.remove('amount');
    });
  }

  // ═══════════════════════════════════════════════════════════
  // Validation
  // ═══════════════════════════════════════════════════════════
  String? _validateAll() {
    _errors = {};

    if (_purpose == null) return AppStrings.auto('❌ اختر هدف الدفع');

    final config = purposeByKey(_purpose)!;

    for (final field in getVisibleFields(config)) {
      if (!field.required) continue;
      final val = _fieldValues[field.key];
      if (val == null || val.toString().trim().isEmpty) {
        _errors[field.key] = AppStrings.auto('هذا الحقل مطلوب');
      }
    }

    if (_paymentMethod == null) return AppStrings.auto('❌ اختر طريقة الدفع');
    if (_paymentAccountId == null) return AppStrings.auto('❌ اختر الحساب المستقبِل');

    final amount = _toDouble(_amountCtrl.text, 0);
    if (amount <= 0) {
      _errors['amount'] = AppStrings.auto('المبلغ مطلوب');
    } else if (amount < _minAmount) {
      _errors['amount'] = '${AppStrings.auto('الحد الأدنى')} ${_minAmount.toStringAsFixed(0)} DA';
    } else if (amount > _maxAmount) {
      _errors['amount'] = '${AppStrings.auto('الحد الأقصى')} ${_maxAmount.toStringAsFixed(0)} DA';
    }

    if (_requireReceipt && _receipt == null) {
      return AppStrings.auto('❌ الدليل مطلوب');
    }

    if (_lastPendingRequest != null) {
      return AppStrings.auto('⏱️ لديك طلب معلق. الرجاء الانتظار');
    }

    setState(() {});
    if (_errors.isNotEmpty) return AppStrings.auto('❌ تحقق من الحقول المطلوبة');

    return null;
  }

  // ═══════════════════════════════════════════════════════════
  // Submit
  // ═══════════════════════════════════════════════════════════
  Future<void> _submit() async {
    if (_submitting) return;

    final err = _validateAll();
    if (err != null) {
      _snack(err, isError: true);
      _scrollToFirstError();
      return;
    }

    final confirmed = await _confirmDialog();
    if (confirmed != true) return;

    setState(() => _submitting = true);

    TrackingManager.trackClick(
      'payment_submit',
      _purpose ?? '',
      'PaymentScreen',
    );

    final reference = <String, dynamic>{};
    final config = purposeByKey(_purpose)!;
    for (final field in config.fields) {
      if (field.key == 'product_id' || field.key == 'unit_price') {
        if (_fieldValues.containsKey(field.key)) {
          reference[field.key] = _fieldValues[field.key];
        }
        continue;
      }
      if (_fieldValues.containsKey(field.key)) {
        reference[field.key] = _fieldValues[field.key];
      }
    }

    final amount = _toDouble(_amountCtrl.text, 0);

    final res = await PaymentService.submitRequest(
      purpose: _purpose!,
      amount: amount,
      paymentAccountId: _paymentAccountId!,
      paymentMethod: _paymentMethod!,
      reference: reference,
      receiptUrl: _receipt?['url']?.toString(),
      receiptType: _receipt?['type']?.toString(),
      notes: _notesCtrl.text.trim().isEmpty
          ? null
          : _notesCtrl.text.trim(),
    );

    if (!mounted) return;
    setState(() => _submitting = false);

    if (res['success'] == true) {
      await _showSuccessDialog(
        res['order_id'] is int ? res['order_id'] as int : null,
      );
      if (mounted) Navigator.pop(context, true);
    } else {
      _snack(
        res['message']?.toString() ?? '❌ ${AppStrings.sendFailed}',
        isError: true,
      );
    }
  }

  void _scrollToFirstError() {
    if (_scrollCtrl.hasClients) {
      _scrollCtrl.animateTo(
        0,
        duration: const Duration(milliseconds: 400),
        curve: Curves.easeOut,
      );
    }
  }

  Future<bool?> _confirmDialog() {
    final config = purposeByKey(_purpose);
    final amount = _toDouble(_amountCtrl.text, 0);

    return showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.xl),
        ),
        title: Text(AppStrings.confirmPayment),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _confirmRow(AppStrings.auto('الهدف'), config?.label ?? ''),
            _confirmRow(AppStrings.amount, '${amount.toStringAsFixed(0)} DA'),
            _confirmRow(
              '${AppStrings.paymentMethod}',
              _paymentMethodLabel(_paymentMethod ?? ''),
            ),
            if (_receipt != null) _confirmRow(AppStrings.auto('الدليل'), 'مرفق ✓'),
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: AppColors.warning.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(AppRadius.md),
                border: Border.all(
                  color: AppColors.warning.withValues(alpha: 0.3),
                ),
              ),
              child: Row(
                children: [
                  Icon(Icons.info_outline_rounded,
                      color: AppColors.warning, size: 16),
                  SizedBox(width: 6),
                  Expanded(
                    child: LText(AppStrings.auto('تأكد أنك حوّلت المبلغ للحساب الصحيح قبل الإرسال'),
                      style: TextStyle(
                        fontSize: 11.5,
                        color: AppColors.warning,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(AppStrings.back),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(
              foregroundColor: AppColors.primary,
            ),
            child: Text(AppStrings.confirm, style: const TextStyle(fontWeight: FontWeight.w700)),
          ),
        ],
      ),
    );
  }

  Widget _confirmRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        children: [
          Text(
            '$label:',
            style: const TextStyle(
              fontSize: 12,
              color: AppColors.textSecondary,
            ),
          ),
          const Spacer(),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.left,
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
                color: Theme.of(context).colorScheme.onSurface,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _showSuccessDialog(int? orderId) async {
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
              LText(
                AppStrings.repairSent,
                style: AppTextStyles.h3,
                textAlign: TextAlign.center,
              ),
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
              LText(
                AppStrings.auto('سيتم مراجعة طلبك من قبل الإدارة\nوإشعارك بالنتيجة قريباً'),
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 12,
                  color: AppColors.textSecondary,
                  height: 1.6,
                ),
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () => Navigator.pop(context),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.success,
                    foregroundColor: Colors.white,
                    minimumSize: const Size.fromHeight(48),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(AppRadius.md),
                    ),
                  ),
                  child: Text(AppStrings.ok, style: const TextStyle(fontWeight: FontWeight.w700)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════
  // Helpers
  // ═══════════════════════════════════════════════════════════
  String _paymentMethodLabel(String key) {
    switch (key) {
      case 'baridimob':
        return '📱 بريدي موب';
      case 'ccp':
        return '📄 CCP';
      case 'binance':
        return '💰 Binance';
      default:
        return key;
    }
  }

  List<PaymentAccountModel> get _filteredAccounts {
    if (_paymentMethod == null) return [];
    return _accounts.where((a) => a.type == _paymentMethod).toList();
  }

  void _snack(String msg, {bool isError = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        behavior: SnackBarBehavior.floating,
        backgroundColor: isError ? AppColors.error : null,
        duration: const Duration(seconds: 3),
      ),
    );
  }

  double _toDouble(dynamic v, double fallback) {
    if (v == null) return fallback;
    if (v is num) return v.toDouble();
    return double.tryParse(v.toString()) ?? fallback;
  }

  int _toInt(dynamic v, int fallback) {
    if (v == null) return fallback;
    if (v is int) return v;
    if (v is num) return v.toInt();
    return int.tryParse(v.toString()) ?? fallback;
  }

  // ═══════════════════════════════════════════════════════════
  // Build
  // ═══════════════════════════════════════════════════════════
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        title: LText(AppStrings.onlinePayment),
        backgroundColor: Theme.of(context).colorScheme.surface,
        foregroundColor: Theme.of(context).colorScheme.onSurface,
        actions: [
          IconButton(
            icon: const Icon(Icons.history_rounded),
            tooltip: AppStrings.auto('طلباتي'),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const PaymentHistoryScreen(),
                ),
              ).then((_) => _checkRateLimit());
            },
          ),
        ],
      ),
      body: SafeArea(
        child: _loadingLimits || _loadingAccounts
            ? const Center(
                child: CircularProgressIndicator(color: AppColors.primary),
              )
            : RefreshIndicator(
                color: AppColors.primary,
                onRefresh: _load,
                child: ListView(
                  controller: _scrollCtrl,
                  padding: const EdgeInsets.all(16),
                  children: [
                    if (_lastPendingRequest != null) _rateLimitBanner(),
                    _infoBanner(),
                    const SizedBox(height: 16),

                    // ① الهدف
                    _sectionHeader('① ${AppStrings.choosePaymentPurpose}', Icons.flag_rounded),
                    const SizedBox(height: 10),
                    PurposePicker(
                      selected: _purpose,
                      onSelected: _onPurposeChanged,
                    ),

                    // ② الحقول الديناميكية
                    if (_purpose != null) ...[
                      const SizedBox(height: 20),
                      _sectionHeader('② ${AppStrings.operationDetails}', Icons.edit_note_rounded),
                      const SizedBox(height: 10),
                      ..._buildDynamicFields(),
                    ],

                    // ③ طريقة الدفع
                    if (_purpose != null && _hasValidFields()) ...[
                      const SizedBox(height: 20),
                      _sectionHeader('③ ${AppStrings.paymentMethod}', Icons.payment_rounded),
                      const SizedBox(height: 10),
                      _paymentMethodPicker(),
                    ],

                    // ④ الحساب المستقبِل
                    if (_paymentMethod != null) ...[
                      const SizedBox(height: 20),
                      _sectionHeader(
                          '④ ${AppStrings.receivingAccount}', Icons.account_balance_rounded),
                      const SizedBox(height: 10),
                      if (_filteredAccounts.isEmpty)
                        _noAccountsBanner()
                      else
                        ..._filteredAccounts.map((a) => Padding(
                              padding: const EdgeInsets.only(bottom: 10),
                              child: PaymentAccountCard(
                                account: a,
                                selected: _paymentAccountId == a.id,
                                onSelect: () => setState(() {
                                  _paymentAccountId = a.id;
                                }),
                              ),
                            )),
                    ],

                    // ⑤ المبلغ
                    if (_paymentAccountId != null) ...[
                      const SizedBox(height: 20),
                      _sectionHeader('⑤ ${AppStrings.amount}', Icons.attach_money_rounded),
                      const SizedBox(height: 10),
                      _amountField(),
                    ],

                    // ⑥ الدليل
                    if (_paymentAccountId != null) ...[
                      const SizedBox(height: 20),
                      _sectionHeader('⑥ ${AppStrings.transferProof}', Icons.receipt_long_rounded),
                      const SizedBox(height: 4),
                      Text(
                        _requireReceipt
                            ? AppStrings.paymentProofRequired
                            : AppStrings.optional,
                        style: TextStyle(
                          fontSize: 11.5,
                          color: _requireReceipt
                              ? AppColors.error
                              : AppColors.textSecondary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 10),
                      ReceiptPicker(
                        initialUrl: _receipt?['url']?.toString(),
                        initialType: _receipt?['type']?.toString(),
                        maxBytes: _maxReceiptBytes,
                        allowedTypes: _allowedReceiptTypes,
                        onUploaded: (data) {
                          setState(() {
                            _receipt = data;
                            _errors.remove('receipt');
                          });
                        },
                      ),
                    ],

                    // ⑦ ملاحظات
                    if (_paymentAccountId != null) ...[
                      const SizedBox(height: 20),
                      _sectionHeader('⑦ ${AppStrings.notes}', Icons.notes_rounded),
                      const SizedBox(height: 10),
                      TextField(
                        controller: _notesCtrl,
                        maxLines: 3,
                        maxLength: 300,
                        decoration: InputDecoration(
                          hintText: AppStrings.additionalNotesOptional,
                          filled: true,
                          fillColor: Theme.of(context).colorScheme.surfaceContainerHighest,
                          counterText: '',
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(AppRadius.md),
                            borderSide:
                                const BorderSide(color: AppColors.border),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(AppRadius.md),
                            borderSide:
                                const BorderSide(color: AppColors.border),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(AppRadius.md),
                            borderSide: const BorderSide(
                              color: AppColors.primary,
                              width: 1.5,
                            ),
                          ),
                        ),
                      ),
                    ],

                    const SizedBox(height: 100),
                  ],
                ),
              ),
      ),
      bottomNavigationBar: _buildBottomBar(),
    );
  }

  // ═══════════════════════════════════════════════════════════
  // Widgets
  // ═══════════════════════════════════════════════════════════
  Widget _sectionHeader(String title, IconData icon) {
    return SafeRow(
      children: [
        Container(
          width: 4,
          height: 18,
          decoration: BoxDecoration(
            color: AppColors.primary,
            borderRadius: BorderRadius.circular(2),
          ),
        ),
        const SizedBox(width: 8),
        Icon(icon, size: 15, color: AppColors.primary),
        const SizedBox(width: 6),
        Text(
          title,
          style: AppTextStyles.h3.copyWith(fontSize: 14.5),
        ),
      ],
    );
  }

  Widget _infoBanner() {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.info.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: AppColors.info.withValues(alpha: 0.25)),
      ),
      child: Row(
        children: [
          const Icon(Icons.info_outline_rounded, color: AppColors.info, size: 18),
          const SizedBox(width: 10),
          Expanded(
            child: LText(AppStrings.transferInstruction,
              style: TextStyle(
                fontSize: 12,
                color: AppColors.info,
                fontWeight: FontWeight.w600,
                height: 1.4,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _rateLimitBanner() {
    final secs = _timeUntilAllowed?.inSeconds ?? 0;
    final mins = (secs / 60).ceil();

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.warning.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(
            color: AppColors.warning.withValues(alpha: 0.4), width: 1.5),
      ),
      child: Row(
        children: [
          const Icon(Icons.timer_outlined,
              color: AppColors.warning, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                LText(AppStrings.pendingRequest,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    color: AppColors.warning,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  secs > 0
                      ? AppStrings.sendAfterMinutes.replaceAll('{minutes}', mins.toString())
                      : AppStrings.sendNow,
                  style: const TextStyle(
                    fontSize: 11,
                    color: AppColors.warning,
                  ),
                ),
              ],
            ),
          ),
          TextButton(
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const PaymentHistoryScreen(),
                ),
              ).then((_) => _checkRateLimit());
            },
            style: TextButton.styleFrom(
              foregroundColor: AppColors.warning,
              padding: const EdgeInsets.symmetric(horizontal: 8),
              minimumSize: Size.zero,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            child: Text(
              AppStrings.view,
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }

  List<Widget> _buildDynamicFields() {
    final config = purposeByKey(_purpose);
    if (config == null) return [];

    final visibleFields = getVisibleFields(config);
    return visibleFields.map((field) {
      return Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: DynamicFieldBuilder(
          config: field,
          controller: _controllers[field.key],
          value: _fieldValues[field.key],
          onChanged: (v) => _onFieldChanged(field.key, v),
          errorText: _errors[field.key],
        ),
      );
    }).toList();
  }

  bool _hasValidFields() {
    final config = purposeByKey(_purpose);
    if (config == null) return false;
    for (final field in getVisibleFields(config)) {
      if (!field.required) continue;
      final val = _fieldValues[field.key];
      if (val == null || val.toString().trim().isEmpty) return false;
    }
    return true;
  }

  Widget _paymentMethodPicker() {
    const methods = [
      {'key': 'baridimob', 'label': '📱 بريدي موب', 'color': Color(0xFF00897B)},
      {'key': 'ccp', 'label': '📄 CCP', 'color': Color(0xFF1976D2)},
      {'key': 'binance', 'label': '💰 Binance', 'color': Color(0xFFF0B90B)},
    ];

    final available = methods
        .where((m) => _accounts.any((a) => a.type == m['key']))
        .toList();

    if (available.isEmpty) return _noAccountsBanner();

    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: available.map((m) {
        final key = m['key'] as String;
        final selected = _paymentMethod == key;
        final color = m['color'] as Color;

        return Material(
          color: selected
              ? color.withValues(alpha: 0.12)
              : Theme.of(context).colorScheme.surface,
          borderRadius: BorderRadius.circular(AppRadius.md),
          child: InkWell(
            borderRadius: BorderRadius.circular(AppRadius.md),
            onTap: () {
              setState(() {
                _paymentMethod = key;
                _paymentAccountId = null;
              });
            },
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              padding: const EdgeInsets.symmetric(
                  horizontal: 14, vertical: 12),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(AppRadius.md),
                border: Border.all(
                  color: selected ? color : AppColors.border,
                  width: selected ? 1.8 : 1,
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Flexible(child: Text(
                    m['label'] as String, maxLines: 1, overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight:
                          selected ? FontWeight.w800 : FontWeight.w600,
                      color: selected ? color : AppColors.textPrimary,
                    ),
                  )),
                  if (selected) ...[
                    const SizedBox(width: 6),
                    Icon(Icons.check_circle_rounded,
                        color: color, size: 16),
                  ],
                ],
              ),
            ),
          ),
        );
      }).toList(),
    );
  }

  Widget _noAccountsBanner() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.warning.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(
            color: AppColors.warning.withValues(alpha: 0.3)),
      ),
      child: Row(
        children: [
          Icon(Icons.warning_amber_rounded,
              color: AppColors.warning, size: 22),
          SizedBox(width: 10),
          Expanded(
            child: LText(
              AppStrings.auto('لا توجد حسابات استقبال متاحة حالياً.\nالرجاء التواصل مع الإدارة.'),
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: AppColors.warning,
                height: 1.5,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _amountField() {
    final auto = _computeAutoAmount();
    final showRestore = _amountManuallyEdited && auto > 0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextField(
          controller: _amountCtrl,
          keyboardType: TextInputType.number,
          decoration: InputDecoration(
            hintText: AppStrings.paymentAmountDinar,
            prefixIcon: const Icon(Icons.attach_money_rounded),
            suffixText: 'DA',
            suffixStyle: const TextStyle(
              fontWeight: FontWeight.w800,
              color: AppColors.primary,
            ),
            filled: true,
            fillColor: Theme.of(context).colorScheme.surfaceContainerHighest,
            errorText: _errors['amount'],
            helperText:
                AppStrings.auto('الحد الأدنى ${_minAmount.toStringAsFixed(0)} — الحد الأقصى ${_maxAmount.toStringAsFixed(0)} DA'),
            helperStyle: const TextStyle(fontSize: 10.5),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(AppRadius.md),
              borderSide: const BorderSide(color: AppColors.border),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(AppRadius.md),
              borderSide: BorderSide(
                color: _errors.containsKey('amount')
                    ? AppColors.error
                    : AppColors.border,
                width: _errors.containsKey('amount') ? 1.5 : 1,
              ),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(AppRadius.md),
              borderSide: const BorderSide(
                color: AppColors.primary,
                width: 1.5,
              ),
            ),
          ),
        ),
        if (showRestore) ...[
          const SizedBox(height: 6),
          Row(
            children: [
              const Icon(Icons.lightbulb_outline_rounded,
                  size: 14, color: AppColors.info),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  'السعر المقترح: ${auto.toStringAsFixed(0)} DA',
                  style: const TextStyle(
                    fontSize: 11.5,
                    color: AppColors.info,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              TextButton.icon(
                onPressed: _restoreAutoAmount,
                icon: const Icon(Icons.refresh_rounded, size: 14),
                label: Text(AppStrings.restore, style: const TextStyle(fontSize: 11.5)),
                style: TextButton.styleFrom(
                  foregroundColor: AppColors.primary,
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
              ),
            ],
          ),
        ],
      ],
    );
  }

  Widget _buildBottomBar() {
    final canSubmit = _purpose != null &&
        _paymentAccountId != null &&
        _paymentMethod != null &&
        !_submitting &&
        _lastPendingRequest == null;

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(AppRadius.xl),
        ),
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
        child: SizedBox(
          width: double.infinity,
          height: 54,
          child: ElevatedButton.icon(
            onPressed: canSubmit ? _submit : null,
            icon: _submitting
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      color: Colors.white,
                      strokeWidth: 2,
                    ),
                  )
                : const Icon(Icons.send_rounded, size: 20),
            label: Text(
              _submitting ? AppStrings.submitting : AppStrings.submitPaymentRequest,
              style: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w800,
              ),
            ),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
              disabledBackgroundColor: AppColors.border,
              disabledForegroundColor: AppColors.textHint,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppRadius.md),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
