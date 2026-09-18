import 'package:flutter/material.dart';
import '../models/account_type_model.dart';
import '../services/auth_service.dart';
import '../theme/app_colors.dart';
import '../theme/app_radius.dart';
import '../theme/app_text_styles.dart';
import '../widgets/common/app_button.dart';
import '../widgets/common/app_text_field.dart';

class SignupScreen extends StatefulWidget {
  const SignupScreen({super.key});

  @override
  State<SignupScreen> createState() => _SignupScreenState();
}

class _SignupScreenState extends State<SignupScreen> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _phone = TextEditingController();
  final _pass = TextEditingController();
  final _confirm = TextEditingController();

  String _accountType = ''; // افتراضي: لا شيء
  bool _submitting = false;
  bool _obscure = true;
  bool _obscureConfirm = true;

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _submitting = true);

    final res = await AuthService.register(
      name: _name.text.trim(),
      phone: _phone.text.trim(),
      password: _pass.text.trim(),
      accountType: _accountType,
    );

    if (!mounted) return;
    setState(() => _submitting = false);

    if (res['success'] == true) {
      _snack('✅ تم إنشاء الحساب بنجاح');
      await Future.delayed(const Duration(milliseconds: 700));
      if (!mounted) return;
      Navigator.pop(context);
    } else {
      _snack('❌ ${res['message'] ?? 'فشل التسجيل'}');
    }
  }

  void _snack(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    _pass.dispose();
    _confirm.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: AppBar(
        title: const Text('إنشاء حساب'),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SizedBox(height: 8),
                const Text('انضم إلى Rani Hna', style: AppTextStyles.h2),
                const SizedBox(height: 6),
                const Text('أنشئ حسابك في دقيقة',
                    style: AppTextStyles.bodyMuted),
                const SizedBox(height: 24),

                // ===== الاسم =====
                AppTextField(
                  controller: _name,
                  label: 'الاسم الكامل',
                  icon: Icons.person_outline,
                  validator: (v) => (v == null || v.trim().length < 3)
                      ? 'الاسم مطلوب'
                      : null,
                ),
                const SizedBox(height: 14),

                // ===== الهاتف =====
                AppTextField(
                  controller: _phone,
                  label: 'رقم الهاتف',
                  icon: Icons.phone_android,
                  keyboardType: TextInputType.phone,
                  validator: (v) => (v == null || v.trim().length < 10)
                      ? 'رقم غير صالح'
                      : null,
                ),
                const SizedBox(height: 14),

                // ===== نوع الحساب =====
                _sectionLabel('نوع الحساب (اختياري)'),
                const SizedBox(height: 8),
                _accountTypePicker(),
                const SizedBox(height: 18),

                // ===== كلمة المرور =====
                AppTextField(
                  controller: _pass,
                  label: 'كلمة المرور',
                  icon: Icons.lock_outline,
                  obscure: _obscure,
                  suffix: IconButton(
                    icon: Icon(_obscure
                        ? Icons.visibility_off
                        : Icons.visibility),
                    onPressed: () => setState(() => _obscure = !_obscure),
                  ),
                  validator: (v) =>
                      (v == null || v.length < 6) ? 'كلمة مرور قصيرة' : null,
                ),
                const SizedBox(height: 14),

                // ===== تأكيد كلمة المرور =====
                AppTextField(
                  controller: _confirm,
                  label: 'تأكيد كلمة المرور',
                  icon: Icons.lock_outline,
                  obscure: _obscureConfirm,
                  suffix: IconButton(
                    icon: Icon(_obscureConfirm
                        ? Icons.visibility_off
                        : Icons.visibility),
                    onPressed: () => setState(
                        () => _obscureConfirm = !_obscureConfirm),
                  ),
                  validator: (v) => v != _pass.text
                      ? 'كلمتا المرور غير متطابقتين'
                      : null,
                ),
                const SizedBox(height: 26),

                // ===== زر التسجيل =====
                AppButton(
                  label: 'إنشاء الحساب',
                  icon: Icons.person_add_alt_1,
                  loading: _submitting,
                  onPressed: _submit,
                ),

                const SizedBox(height: 16),

                // ===== ملاحظة =====
                Center(
                  child: Text(
                    'بإنشاء حساب، أنت توافق على الشروط والأحكام',
                    textAlign: TextAlign.center,
                    style: AppTextStyles.caption.copyWith(fontSize: 11),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _sectionLabel(String text) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: Text(text, style: AppTextStyles.caption.copyWith(fontSize: 12)),
    );
  }

  Widget _accountTypePicker() {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: kAccountTypes.map((t) {
        final selected = _accountType == t.key;
        return GestureDetector(
          onTap: () => setState(() => _accountType = t.key),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 150),
            padding: const EdgeInsets.symmetric(
                horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: selected
                  ? AppColors.primary.withValues(alpha: 0.12)
                  : AppColors.surface,
              borderRadius: BorderRadius.circular(AppRadius.pill),
              border: Border.all(
                color: selected ? AppColors.primary : AppColors.border,
                width: selected ? 1.6 : 1,
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(t.icon, style: const TextStyle(fontSize: 16)),
                const SizedBox(width: 6),
                Text(
                  t.label,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: selected
                        ? AppColors.primary
                        : AppColors.textPrimary,
                  ),
                ),
                if (selected) ...[
                  const SizedBox(width: 4),
                  const Icon(Icons.check_circle_rounded,
                      color: AppColors.primary, size: 16),
                ],
              ],
            ),
          ),
        );
      }).toList(),
    );
  }
}