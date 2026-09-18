import 'package:flutter/material.dart';
import '../core/constants.dart';
import '../core/server_config.dart';
import '../core/session_manager.dart';
import '../services/auth_service.dart';
import '../theme/app_colors.dart';
import '../theme/app_radius.dart';
import '../theme/app_text_styles.dart';
import '../widgets/common/app_button.dart';
import '../widgets/common/app_text_field.dart';
import 'admin_screen.dart';
import 'home_screen.dart';
import 'signup_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _phone = TextEditingController();
  final _pass = TextEditingController();
  final _formKey = GlobalKey<FormState>();

  bool _loading = false;
  bool _obscure = true;
  bool _serverOk = false;
  String _status = 'جاري الاتصال بالخادم...';

  @override
  void initState() {
    super.initState();
    _initServer();
  }

  Future<void> _initServer() async {
    setState(() {
      _status = 'جاري الاتصال بالخادم...';
      _serverOk = false;
    });

    final ok = await ServerConfig.init();
    if (!mounted) return;

    setState(() {
      _serverOk = ok;
      _status = ok ? '✅ تم الاتصال بالخادم' : '⚠️ تعذّر الاتصال بالخادم';
    });
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (!_serverOk) {
      await _initServer();
      if (!_serverOk) return;
    }

    setState(() => _loading = true);

    final res = await AuthService.login(
      phone: _phone.text.trim(),
      password: _pass.text.trim(),
    );

    if (!mounted) return;
    setState(() => _loading = false);

    if (res['success'] != true) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(res['message']?.toString() ?? 'فشل تسجيل الدخول')),
      );
      return;
    }

    // ✅ حفظ أن المستخدم ليس جديداً
    await SessionManager.setFirstTimeDone();

    // ✅ قراءة الدور
    final user = await SessionManager.getUser();
    if (!mounted || user == null) return;

    final isAdmin = user['role'] == 'admin';

    // ✅ رسالة ترحيب حسب الدور
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          isAdmin
              ? '👑 مرحباً ${user['name']} — مدير النظام'
              : '👋 مرحباً ${user['name']}',
        ),
        backgroundColor: isAdmin ? AppColors.primaryDark : null,
        duration: const Duration(seconds: 2),
      ),
    );

    await Future.delayed(const Duration(milliseconds: 500));
    if (!mounted) return;

    // ✅ التوجيه حسب الدور
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (_) => isAdmin ? const AdminScreen() : const HomeScreen(),
      ),
    );
  }

  @override
  void dispose() {
    _phone.dispose();
    _pass.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Form(
              key: _formKey,
              child: Column(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(AppRadius.xl),
                    child: Container(
                      color: Colors.white,
                      padding: const EdgeInsets.all(8),
                      child: Image.asset(
                        'assets/images/logo.png',
                        width: 110,
                        fit: BoxFit.contain,
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  const Text('Rani Hna', style: AppTextStyles.h2),
                  const SizedBox(height: 4),
                  Text(
                    _status,
                    style: TextStyle(
                      fontSize: 12,
                      color: _serverOk ? AppColors.success : AppColors.warning,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 28),

                  AppTextField(
                    controller: _phone,
                    label: 'رقم الهاتف',
                    icon: Icons.phone_android,
                    keyboardType: TextInputType.phone,
                    validator: (v) =>
                        (v == null || v.trim().length < 10) ? 'رقم غير صالح' : null,
                  ),
                  const SizedBox(height: 14),

                  AppTextField(
                    controller: _pass,
                    label: 'كلمة المرور',
                    icon: Icons.lock_outline,
                    obscure: _obscure,
                    suffix: IconButton(
                      icon: Icon(
                          _obscure ? Icons.visibility_off : Icons.visibility),
                      onPressed: () => setState(() => _obscure = !_obscure),
                    ),
                    validator: (v) =>
                        (v == null || v.length < 4) ? 'كلمة مرور قصيرة' : null,
                  ),
                  const SizedBox(height: 24),

                  AppButton(
                    label: 'تسجيل الدخول',
                    icon: Icons.login_rounded,
                    loading: _loading,
                    onPressed: _submit,
                  ),
                  const SizedBox(height: 12),

                  TextButton(
                    onPressed: _loading
                        ? null
                        : () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                  builder: (_) => const SignupScreen()),
                            ),
                    child: const Text('ليس لديك حساب؟ سجّل الآن'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}