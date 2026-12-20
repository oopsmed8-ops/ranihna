import 'dart:io';
import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../core/app_strings.dart';
import '../core/app_locale.dart';
import '../models/payment_account_model.dart';
import '../services/admin_service.dart';
import '../services/upload_service.dart';
import '../theme/app_colors.dart';
import '../theme/app_radius.dart';
import '../widgets/admin/image_picker_field.dart';
import '../widgets/common/app_button.dart';
import '../widgets/common/app_empty.dart';
import '../widgets/common/app_loader.dart';
import '../widgets/common/app_text_field.dart';
import '../widgets/payment/qr_viewer_screen.dart';

import 'package:test_flutter/widgets/common/safe_row.dart';
class AdminPaymentAccountsScreen extends StatefulWidget {
  const AdminPaymentAccountsScreen({super.key});

  @override
  State<AdminPaymentAccountsScreen> createState() =>
      _AdminPaymentAccountsScreenState();
}

class _AdminPaymentAccountsScreenState
    extends State<AdminPaymentAccountsScreen> {
  List<PaymentAccountModel> _accounts = [];
  bool _loading = true;

  // ============================================================
  // Theme
  // ============================================================
  ColorScheme get _cs => Theme.of(context).colorScheme;
  bool get _isDark => Theme.of(context).brightness == Brightness.dark;
  Color get _surface => _cs.surface;
  Color get _surfaceAlt => _cs.surfaceContainerHighest;
  Color get _textPrimary => _cs.onSurface;
  Color get _textSecondary => _cs.onSurfaceVariant;
  Color get _textHint => _cs.onSurfaceVariant.withValues(alpha: .55);
  Color get _border => _cs.outlineVariant.withValues(alpha: .5);

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final raw = await AdminService.fetchPaymentAccounts(activeOnly: false);
    if (!mounted) return;
    setState(() {
      _accounts = raw.map((e) => PaymentAccountModel.fromJson(e)).toList();
      _loading = false;
    });
  }

  Future<void> _delete(PaymentAccountModel acc) async {
    final ok = await _confirm(
      AppStrings.t('حذف الحساب', 'Delete account', 'Supprimer le compte'),
      AppStrings.t(
        'حذف حساب "${acc.holderName}"؟\n\n'
            'لن يتمكن المستخدمون من التحويل إليه.',
        'Delete "${acc.holderName}" account?\n\n'
            'Users won\'t be able to transfer to it.',
        'Supprimer le compte de "${acc.holderName}" ?\n\n'
            'Les utilisateurs ne pourront plus y transférer.',
      ),
      confirmText: AppStrings.t('حذف', 'Delete', 'Supprimer'),
      confirmColor: _cs.error,
    );
    if (!ok) return;

    final res = await AdminService.deletePaymentAccount(acc.id);
    if (!mounted) return;
    _snack(res['message']?.toString() ?? '');
    if (res['success'] == true) await _load();
  }

  Future<void> _toggle(PaymentAccountModel acc) async {
    final res = await AdminService.updatePaymentAccount(
      id: acc.id,
      isActive: !acc.isActive,
    );
    if (!mounted) return;
    _snack(res['message']?.toString() ?? '');
    if (res['success'] == true) await _load();
  }

  void _openEditor([PaymentAccountModel? acc]) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _PaymentAccountEditor(account: acc, onSaved: _load),
    );
  }

  Future<bool> _confirm(
    String title,
    String message, {
    String confirmText = '',
    Color confirmColor = AppColors.primary,
  }) async {
    final res = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.xl),
        ),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.w900)),
        content: Text(message, style: const TextStyle(height: 1.5)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(AppStrings.t('تراجع', 'Cancel', 'Annuler')),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: confirmColor),
            child: Text(
              confirmText.isEmpty
                  ? AppStrings.t('تأكيد', 'Confirm', 'Confirmer')
                  : confirmText,
              style: const TextStyle(fontWeight: FontWeight.w800),
            ),
          ),
        ],
      ),
    );
    return res ?? false;
  }

  void _snack(String msg) {
    if (!mounted || msg.isEmpty) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg), behavior: SnackBarBehavior.floating),
    );
  }

  // ============================================================
  // Build
  // ============================================================
  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: AppLocaleController.instance.direction,
      child: Scaffold(
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        appBar: AppBar(
          leading: const BackButton(),
          title: Text(
            AppStrings.t(
              'حسابات الاستقبال',
              'Receiving accounts',
              'Comptes de réception',
            ),
          ),
          backgroundColor: _surface,
          foregroundColor: _textPrimary,
          surfaceTintColor: Colors.transparent,
          elevation: 0,
          iconTheme: IconThemeData(color: _textPrimary),
          bottom: PreferredSize(
            preferredSize: const Size.fromHeight(1),
            child: Container(
              height: 1,
              color: _cs.outlineVariant.withValues(alpha: .4),
            ),
          ),
        ),
        body: SafeArea(
          child: Stack(
            children: [
              _buildBody(),
              if (!_loading)
                Positioned(
                  bottom: 20,
                  right: 20,
                  child: FloatingActionButton.extended(
                    onPressed: () => _openEditor(),
                    backgroundColor: _cs.primary,
                    foregroundColor: _cs.onPrimary,
                    icon: const Icon(Icons.add_rounded),
                    label: Text(
                      AppStrings.t(
                        'حساب جديد',
                        'New account',
                        'Nouveau compte',
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBody() {
    if (_loading) return const AppLoader();

    if (_accounts.isEmpty) {
      return RefreshIndicator(
        color: _cs.primary,
        onRefresh: _load,
        child: ListView(
          children: [
            const SizedBox(height: 120),
            AppEmpty(
              message: AppStrings.t(
                'لا توجد حسابات استقبال بعد\n'
                    'أضف حساباً ليتمكن المستخدمون من التحويل',
                'No receiving accounts yet\n'
                    'Add one so users can transfer',
                'Aucun compte de réception\n'
                    'Ajoutez-en un pour permettre les transferts',
              ),
              icon: Icons.account_balance_wallet_outlined,
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      color: _cs.primary,
      onRefresh: _load,
      child: ListView.builder(
        padding: const EdgeInsets.fromLTRB(12, 12, 12, 100),
        itemCount: _accounts.length,
        itemBuilder: (_, i) => _accountCard(_accounts[i]),
      ),
    );
  }

  // ============================================================
  // Account Card
  // ============================================================
  Widget _accountCard(PaymentAccountModel acc) {
    final hasQr = acc.qrImageUrl != null && acc.qrImageUrl!.isNotEmpty;
    final color = _colorForType(acc.type);

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: _surface,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(
          color: acc.isActive ? color.withValues(alpha: 0.35) : _border,
          width: 1.5,
        ),
      ),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 46,
                      height: 46,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: color.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(AppRadius.md),
                      ),
                      child: Icon(
                        _iconForType(acc.type),
                        color: color,
                        size: 22,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            _typeLabel(acc.type),
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                              color: color,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            acc.holderName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w800,
                              color: _textPrimary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color:
                            (acc.isActive
                                    ? (_isDark
                                          ? const Color(0xFF81C784)
                                          : AppColors.success)
                                    : _textHint)
                                .withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        acc.isActive
                            ? AppStrings.t('مفعّل', 'Active', 'Actif')
                            : AppStrings.t('معطّل', 'Disabled', 'Désactivé'),
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                          color: acc.isActive
                              ? (_isDark
                                    ? const Color(0xFF81C784)
                                    : AppColors.success)
                              : _textHint,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: _surfaceAlt,
                    borderRadius: BorderRadius.circular(AppRadius.md),
                    border: Border.all(color: _border),
                  ),
                  child: Directionality(
                    textDirection: TextDirection.ltr,
                    child: Text(
                      acc.accountNumber,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        fontFamily: 'monospace',
                        letterSpacing: 0.5,
                        color: _textPrimary,
                      ),
                    ),
                  ),
                ),
                if (acc.notes != null && acc.notes!.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        Icons.info_outline_rounded,
                        size: 13,
                        color: _textHint,
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          acc.notes!,
                          style: TextStyle(
                            fontSize: 11.5,
                            color: _textSecondary,
                            height: 1.4,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
                if (hasQr) ...[
                  const SizedBox(height: 10),
                  GestureDetector(
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => QrViewerScreen(
                          imageUrl: acc.qrImageUrl!,
                          title: acc.holderName,
                        ),
                      ),
                    ),
                    child: Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(AppRadius.md),
                        border: Border.all(color: _border),
                      ),
                      child: Row(
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(6),
                            child: CachedNetworkImage(
                              imageUrl: acc.qrImageUrl!,
                              width: 50,
                              height: 50,
                              fit: BoxFit.cover,
                              placeholder: (_, __) => Container(
                                width: 50,
                                height: 50,
                                color: _surfaceAlt,
                              ),
                              errorWidget: (_, __, ___) => Container(
                                width: 50,
                                height: 50,
                                color: _surfaceAlt,
                                child: const Icon(Icons.qr_code_2_rounded),
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              AppStrings.t(
                                'رمز QR مرفق — اضغط للعرض',
                                'QR code attached — tap to view',
                                'Code QR joint — appuyez pour voir',
                              ),
                              style: TextStyle(
                                fontSize: 11.5,
                                color: _textSecondary,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
          Divider(height: 1, color: _cs.outlineVariant),
          Row(
            children: [
              Expanded(
                child: _action(
                  icon: acc.isActive
                      ? Icons.visibility_off_rounded
                      : Icons.visibility_rounded,
                  label: acc.isActive
                      ? AppStrings.t('تعطيل', 'Disable', 'Désactiver')
                      : AppStrings.t('تفعيل', 'Enable', 'Activer'),
                  color: acc.isActive
                      ? _textHint
                      : (_isDark ? const Color(0xFF81C784) : AppColors.success),
                  onTap: () => _toggle(acc),
                ),
              ),
              Container(width: 1, height: 40, color: _border),
              Expanded(
                child: _action(
                  icon: Icons.edit_rounded,
                  label: AppStrings.t('تعديل', 'Edit', 'Modifier'),
                  color: _isDark ? const Color(0xFF64B5F6) : AppColors.info,
                  onTap: () => _openEditor(acc),
                ),
              ),
              Container(width: 1, height: 40, color: _border),
              Expanded(
                child: _action(
                  icon: Icons.delete_rounded,
                  label: AppStrings.t('حذف', 'Delete', 'Supprimer'),
                  color: _cs.error,
                  onTap: () => _delete(acc),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _action({
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: SafeRow(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, color: color, size: 16),
              const SizedBox(width: 5),
              Text(
                label,
                style: TextStyle(
                  color: color,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ============================================================
  // Helpers
  // ============================================================
  String _typeLabel(String type) {
    switch (type) {
      case 'baridimob':
        return AppStrings.t('بريدي موب', 'BaridiMob', 'BaridiMob');
      case 'ccp':
        return 'CCP';
      case 'binance':
        return 'Binance';
      default:
        return type;
    }
  }

  IconData _iconForType(String type) {
    switch (type) {
      case 'baridimob':
        return Icons.account_balance_wallet_rounded;
      case 'ccp':
        return Icons.account_balance_rounded;
      case 'binance':
        return Icons.currency_bitcoin_rounded;
      default:
        return Icons.payment_rounded;
    }
  }

  Color _colorForType(String type) {
    switch (type) {
      case 'baridimob':
        return _isDark ? const Color(0xFF4DD0C1) : const Color(0xFF00897B);
      case 'ccp':
        return _isDark ? const Color(0xFF64B5F6) : const Color(0xFF1976D2);
      case 'binance':
        return _isDark ? const Color(0xFFFFD54F) : const Color(0xFFF0B90B);
      default:
        return _cs.primary;
    }
  }
}

// ============================================================
// Payment Account Editor
// ============================================================
class _PaymentAccountEditor extends StatefulWidget {
  final PaymentAccountModel? account;
  final VoidCallback onSaved;

  const _PaymentAccountEditor({this.account, required this.onSaved});

  @override
  State<_PaymentAccountEditor> createState() => _PaymentAccountEditorState();
}

class _PaymentAccountEditorState extends State<_PaymentAccountEditor> {
  final _formKey = GlobalKey<FormState>();

  final _holderCtrl = TextEditingController();
  final _numberCtrl = TextEditingController();
  final _notesCtrl = TextEditingController();

  String _type = 'baridimob';
  File? _pickedQr;
  String? _existingQr;
  bool _saving = false;

  ColorScheme get _cs => Theme.of(context).colorScheme;
  bool get _isDark => Theme.of(context).brightness == Brightness.dark;
  Color get _surface => _cs.surface;
  Color get _surfaceAlt => _cs.surfaceContainerHighest;
  Color get _textPrimary => _cs.onSurface;
  Color get _textSecondary => _cs.onSurfaceVariant;
  Color get _textHint => _cs.onSurfaceVariant.withValues(alpha: .55);
  Color get _border => _cs.outlineVariant.withValues(alpha: .5);

  bool get _isEdit => widget.account != null;

  @override
  void initState() {
    super.initState();
    if (_isEdit) {
      final a = widget.account!;
      _type = a.type;
      _holderCtrl.text = a.holderName;
      _numberCtrl.text = a.accountNumber;
      _notesCtrl.text = a.notes ?? '';
      _existingQr = a.qrImageUrl;
    }
  }

  @override
  void dispose() {
    _holderCtrl.dispose();
    _numberCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);

    String? qrUrl = _existingQr;
    if (_pickedQr != null) {
      final uploaded = await UploadService.uploadImage(
        file: _pickedQr!,
        type: 'ad',
      );
      if (uploaded == null) {
        if (!mounted) return;
        setState(() => _saving = false);
        _snack(AppStrings.t('فشل رفع رمز QR', 'QR upload failed', 'Échec'));
        return;
      }
      qrUrl = uploaded;
    }

    final res = _isEdit
        ? await AdminService.updatePaymentAccount(
            id: widget.account!.id,
            type: _type,
            holderName: _holderCtrl.text.trim(),
            accountNumber: _numberCtrl.text.trim(),
            qrImageUrl: qrUrl,
            notes: _notesCtrl.text.trim(),
          )
        : await AdminService.addPaymentAccount(
            type: _type,
            holderName: _holderCtrl.text.trim(),
            accountNumber: _numberCtrl.text.trim(),
            qrImageUrl: qrUrl,
            notes: _notesCtrl.text.trim(),
          );

    if (!mounted) return;
    setState(() => _saving = false);

    if (res['success'] == true) {
      Navigator.pop(context);
      widget.onSaved();
      _snack(
        res['message']?.toString() ?? AppStrings.t('تم', 'Done', 'Terminé'),
      );
    } else {
      _snack(
        res['message']?.toString() ?? AppStrings.t('فشل', 'Failed', 'Échec'),
      );
    }
  }

  void _snack(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg), behavior: SnackBarBehavior.floating),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.92,
      ),
      decoration: BoxDecoration(
        color: _surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: EdgeInsets.only(
            left: 20,
            right: 20,
            top: 16,
            bottom: MediaQuery.of(context).viewInsets.bottom + 20,
          ),
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: 44,
                    height: 4,
                    decoration: BoxDecoration(
                      color: _cs.outlineVariant,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  _isEdit
                      ? AppStrings.t(
                          'تعديل حساب',
                          'Edit account',
                          'Modifier le compte',
                        )
                      : AppStrings.t(
                          'حساب استقبال جديد',
                          'New receiving account',
                          'Nouveau compte',
                        ),
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w900,
                    color: _textPrimary,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 6),
                Text(
                  AppStrings.t(
                    'الحساب الذي سيحوّل إليه المستخدمون',
                    'The account users will transfer to',
                    'Le compte vers lequel les utilisateurs transfèrent',
                  ),
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 12, color: _textHint),
                ),
                const SizedBox(height: 20),

                // Type picker
                _sectionLabel(
                  AppStrings.t('نوع الحساب', 'Account type', 'Type de compte'),
                ),
                const SizedBox(height: 8),
                _typePicker(),

                const SizedBox(height: 16),

                AppTextField(
                  controller: _holderCtrl,
                  label: AppStrings.t(
                    'اسم صاحب الحساب',
                    'Account holder',
                    'Titulaire du compte',
                  ),
                  icon: Icons.person_outline_rounded,
                  validator: (v) => (v == null || v.trim().isEmpty)
                      ? AppStrings.t('مطلوب', 'Required', 'Requis')
                      : null,
                ),
                const SizedBox(height: 12),

                AppTextField(
                  controller: _numberCtrl,
                  label: AppStrings.t(
                    'رقم الحساب / عنوان المحفظة',
                    'Account number / wallet address',
                    'Numéro de compte / adresse',
                  ),
                  icon: Icons.numbers_rounded,
                  validator: (v) => (v == null || v.trim().length < 6)
                      ? AppStrings.t(
                          'رقم غير صالح',
                          'Invalid number',
                          'Numéro invalide',
                        )
                      : null,
                ),
                const SizedBox(height: 12),

                AppTextField(
                  controller: _notesCtrl,
                  label: AppStrings.t(
                    'ملاحظات (اختياري)',
                    'Notes (optional)',
                    'Notes (facultatif)',
                  ),
                  icon: Icons.notes_rounded,
                  maxLines: 2,
                ),

                const SizedBox(height: 16),

                _sectionLabel(
                  AppStrings.t(
                    'رمز QR (اختياري)',
                    'QR code (optional)',
                    'Code QR (facultatif)',
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  AppStrings.t(
                    'ارفع صورة QR إن كان الحساب يدعم المسح السريع',
                    'Upload a QR image if the account supports scanning',
                    'Téléchargez un QR si le compte le supporte',
                  ),
                  style: TextStyle(fontSize: 11, color: _textHint),
                ),
                const SizedBox(height: 10),
                Center(
                  child: ImagePickerField(
                    initialUrl: _existingQr,
                    size: 140,
                    circular: false,
                    onPicked: (file) => setState(() => _pickedQr = file),
                  ),
                ),

                const SizedBox(height: 24),

                AppButton(
                  label: _isEdit
                      ? AppStrings.t('تحديث', 'Update', 'Mettre à jour')
                      : AppStrings.t('إضافة', 'Add', 'Ajouter'),
                  icon: _isEdit ? Icons.save_rounded : Icons.add_rounded,
                  color: _cs.primary,
                  loading: _saving,
                  onPressed: _save,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _sectionLabel(String text) {
    return SafeRow(
      children: [
        Container(
          width: 4,
          height: 16,
          decoration: BoxDecoration(
            color: _cs.primary,
            borderRadius: BorderRadius.circular(2),
          ),
        ),
        const SizedBox(width: 8),
        Text(
          text,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w900,
            color: _textPrimary,
          ),
        ),
      ],
    );
  }

  Widget _typePicker() {
    final types = [
      {
        'key': 'baridimob',
        'label': AppStrings.t('بريدي موب', 'BaridiMob', 'BaridiMob'),
        'icon': Icons.account_balance_wallet_rounded,
        'color': _isDark ? const Color(0xFF4DD0C1) : const Color(0xFF00897B),
      },
      {
        'key': 'ccp',
        'label': 'CCP',
        'icon': Icons.account_balance_rounded,
        'color': _isDark ? const Color(0xFF64B5F6) : const Color(0xFF1976D2),
      },
      {
        'key': 'binance',
        'label': 'Binance',
        'icon': Icons.currency_bitcoin_rounded,
        'color': _isDark ? const Color(0xFFFFD54F) : const Color(0xFFF0B90B),
      },
    ];

    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: types.map((t) {
        final key = t['key'] as String;
        final selected = _type == key;
        final color = t['color'] as Color;

        return Material(
          color: selected ? color.withValues(alpha: 0.12) : _surfaceAlt,
          borderRadius: BorderRadius.circular(AppRadius.md),
          child: InkWell(
            borderRadius: BorderRadius.circular(AppRadius.md),
            onTap: () => setState(() => _type = key),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(AppRadius.md),
                border: Border.all(
                  color: selected ? color : _border,
                  width: selected ? 1.8 : 1,
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    t['icon'] as IconData,
                    color: selected ? color : _textSecondary,
                    size: 18,
                  ),
                  const SizedBox(width: 6),
                  Flexible(child: Text(
                    t['label'] as String, maxLines: 1, overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                      color: selected ? color : _textPrimary,
                    ),
                  )),
                  if (selected) ...[
                    const SizedBox(width: 6),
                    Icon(Icons.check_circle_rounded, color: color, size: 16),
                  ],
                ],
              ),
            ),
          ),
        );
      }).toList(),
    );
  }
}
