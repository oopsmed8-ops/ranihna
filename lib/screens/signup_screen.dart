// lib/screens/signup_screen.dart
//
// Rani Hna — Registration UI
// ملاحظة: تم تغيير الواجهة فقط. منطق جلب إعدادات التسجيل، التحقق الديناميكي،
// التسجيل، rate-limit والعودة إلى صفحة الدخول بقي كما هو.

import 'package:flutter/material.dart';

import '../models/account_type_model.dart';
import '../services/auth_service.dart';
import '../theme/app_colors.dart';
import '../theme/app_radius.dart';

import 'package:test_flutter/widgets/common/safe_row.dart';
class SignupScreen extends StatefulWidget {
  const SignupScreen({super.key});

  @override
  State<SignupScreen> createState() => _SignupScreenState();
}

class _SignupScreenState extends State<SignupScreen> {
  static const Color _navy = Color(0xFF031421);
  static const Color _navySoft = Color(0xFF071D2D);
  static const Color _gold = Color(0xFFFFC400);
  static const Color _white = Color(0xFFF8FAFC);
  static const Color _muted = Color(0xFF9AA8B5);

  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _phone = TextEditingController();
  final _pass = TextEditingController();
  final _confirm = TextEditingController();

  Map<String, dynamic> _config = const {
    'name_limits': {'min': 3, 'max': 50},
    'phone_config': {
      'pattern': r'^(0|\+213|213)[5-7][0-9]{8}$',
      'hint': 'مثال: 0556123456',
      'example': '0556123456',
      'allowed_prefixes': ['05', '06', '07'],
    },
    'password_config': {
      'min': 6,
      'max': 32,
      'require_digit': false,
      'require_letter': false,
      'require_special': false,
    },
    'account_types': ['employee', 'student', 'freelancer', 'other'],
    'registration_allowed': true,
  };

  String _accountType = '';
  bool _submitting = false;
  bool _obscure = true;
  bool _obscureConfirm = true;
  bool _loadingConfig = true;

  @override
  void initState() {
    super.initState();
    _loadConfig();
  }

  Future<void> _loadConfig() async {
    final cfg = await AuthService.fetchSignupConfig();
    if (!mounted) return;

    setState(() {
      if (cfg != null) _config = cfg;
      _loadingConfig = false;
    });

    if (_config['registration_allowed'] != true) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _showRegistrationClosed();
      });
    }
  }

  void _showRegistrationClosed() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => AlertDialog(
        backgroundColor: _navySoft,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.xl),
          side: BorderSide(color: _gold.withValues(alpha: 0.18)),
        ),
        content: Directionality(
          textDirection: Directionality.of(context),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _roundIcon(
                Icons.lock_clock_rounded,
                const Color(0xFFFFB74D),
              ),
              const SizedBox(height: 16),
              const Text(
                'التسجيل مغلق حالياً',
                style: TextStyle(
                  color: _white,
                  fontSize: 20,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'يرجى المحاولة لاحقاً أو التواصل مع الدعم',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: _muted,
                  fontSize: 13,
                  height: 1.6,
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              Navigator.pop(context);
            },
            child: const Text(
              'حسناً',
              style: TextStyle(
                color: _gold,
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    if (_config['registration_allowed'] != true) {
      _showRegistrationClosed();
      return;
    }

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
      _snack('تم إنشاء الحساب بنجاح');
      await Future.delayed(const Duration(milliseconds: 700));
      if (!mounted) return;
      Navigator.pop(context);
    } else {
      final blocked = res['blocked'] == true;

      if (blocked) {
        final retry = res['retry_after_seconds'] ?? 0;
        final minutes = (retry / 60).ceil();

        _showBlockDialog(
          res['message']?.toString() ?? 'تم الحظر مؤقتاً',
          minutes,
        );
      } else {
        _snack(
          res['message']?.toString() ?? 'فشل التسجيل',
          error: true,
        );
      }
    }
  }

  void _showBlockDialog(String message, int minutes) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: _navySoft,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.xl),
          side: BorderSide(color: AppColors.error.withValues(alpha: 0.18)),
        ),
        content: Directionality(
          textDirection: Directionality.of(context),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _roundIcon(Icons.block_rounded, AppColors.error),
              const SizedBox(height: 16),
              const Text(
                'محاولات كثيرة',
                style: TextStyle(
                  color: _white,
                  fontSize: 20,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                message,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: _muted,
                  fontSize: 13,
                  height: 1.6,
                ),
              ),
              if (minutes > 0) ...[
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 9,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.error.withValues(alpha: 0.10),
                    borderRadius: BorderRadius.circular(AppRadius.pill),
                  ),
                  child: Text(
                    'حاول بعد حوالي $minutes دقيقة',
                    style: const TextStyle(
                      color: AppColors.error,
                      fontWeight: FontWeight.w800,
                      fontSize: 12,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text(
              'حسناً',
              style: TextStyle(
                color: _gold,
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _snack(String message, {bool error = false}) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        behavior: SnackBarBehavior.floating,
        backgroundColor: error ? AppColors.error : _navySoft,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
        ),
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

  String? _validateName(String? v) {
    if (v == null || v.trim().isEmpty) return 'الاسم مطلوب';

    final limits = _config['name_limits'] as Map? ?? {};
    final min = limits['min'] ?? 3;
    final max = limits['max'] ?? 50;
    final len = v.trim().length;

    if (len < min) return 'الاسم قصير جداً (الحد الأدنى $min)';
    if (len > max) return 'الاسم طويل جداً (الحد الأقصى $max)';

    return null;
  }

  String? _validatePhone(String? v) {
    if (v == null || v.trim().isEmpty) return 'رقم الهاتف مطلوب';

    final phoneConfig = _config['phone_config'] as Map? ?? {};
    final pattern = phoneConfig['pattern']?.toString() ??
        r'^(0|\+213|213)[5-7][0-9]{8}$';

    final clean = v.trim().replaceAll(' ', '').replaceAll('-', '');

    try {
      final regex = RegExp(pattern);

      if (!regex.hasMatch(clean)) {
        return phoneConfig['hint']?.toString() ?? 'رقم غير صالح';
      }
    } catch (_) {
      if (clean.length < 9) return 'رقم غير صالح';
    }

    return null;
  }

  String? _validatePassword(String? v) {
    if (v == null || v.isEmpty) return 'كلمة المرور مطلوبة';

    final pwd = _config['password_config'] as Map? ?? {};
    final min = pwd['min'] ?? 6;
    final max = pwd['max'] ?? 32;

    if (v.length < min) return 'كلمة مرور قصيرة (الحد الأدنى $min)';
    if (v.length > max) return 'كلمة مرور طويلة (الحد الأقصى $max)';

    if (pwd['require_digit'] == true && !RegExp(r'\d').hasMatch(v)) {
      return 'يجب أن تحتوي على رقم';
    }

    if (pwd['require_letter'] == true &&
        !RegExp(r'[a-zA-Z\u0600-\u06FF]').hasMatch(v)) {
      return 'يجب أن تحتوي على حرف';
    }

    if (pwd['require_special'] == true &&
        !RegExp(r'[!@#$%^&*(),.?":{}|<>_\-]').hasMatch(v)) {
      return 'يجب أن تحتوي على رمز خاص';
    }

    return null;
  }

  String? _validateConfirm(String? v) {
    if (v != _pass.text) return 'كلمتا المرور غير متطابقتين';
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final typesRaw = _config['account_types'] as List? ?? [];

    final types = <AccountType>[
      const AccountType(key: '', label: 'لا شيء', icon: '🚫'),
      ...typesRaw.map((k) {
        final found = kAccountTypes.firstWhere(
          (t) => t.key == k,
          orElse: () => AccountType(
            key: k.toString(),
            label: k.toString(),
            icon: '🔷',
          ),
        );
        return found;
      }),
    ];

    final phoneHint =
        _config['phone_config']?['hint']?.toString() ?? 'مثال: 0556123456';

    final pwdConfig = _config['password_config'] as Map? ?? {};
    final pwdMin = pwdConfig['min'] ?? 6;
    final pwdMax = pwdConfig['max'] ?? 32;

    return Scaffold(
      backgroundColor: _navy,
      resizeToAvoidBottomInset: true,
      body: Directionality(
        textDirection: Directionality.of(context),
        child: Stack(
          children: [
            const Positioned.fill(child: _AuthBackground()),
            SafeArea(
              child: _loadingConfig
                  ? const Center(
                      child: CircularProgressIndicator(color: _gold),
                    )
                  : SingleChildScrollView(
                      keyboardDismissBehavior:
                          ScrollViewKeyboardDismissBehavior.onDrag,
                      padding: const EdgeInsets.fromLTRB(18, 14, 18, 28),
                      child: Form(
                        key: _formKey,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            _buildHeader(),
                            const SizedBox(height: 18),
                            _buildPanel(
                              phoneHint: phoneHint,
                              pwdMin: pwdMin,
                              pwdMax: pwdMax,
                              types: types,
                            ),
                            const SizedBox(height: 16),
                            const Text(
                              'بإنشاء حساب، أنت توافق على الشروط والأحكام',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: Color(0xFF617382),
                                fontSize: 10.5,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Material(
          color: Colors.white.withValues(alpha: 0.055),
          borderRadius: BorderRadius.circular(14),
          child: InkWell(
            borderRadius: BorderRadius.circular(14),
            onTap: () => Navigator.pop(context),
            child: const SizedBox(
              width: 44,
              height: 44,
              child: Icon(
                Icons.arrow_forward_rounded,
                color: _white,
                size: 21,
              ),
            ),
          ),
        ),
        const Spacer(),
        Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            SafeRow(
              children: [
                const Text(
                  'Rani Hna',
                  style: TextStyle(
                    color: _white,
                    fontSize: 19,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  width: 34,
                  height: 34,
                  padding: const EdgeInsets.all(5),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: _gold, width: 1.1),
                  ),
                  child: Image.asset(
                    'assets/images/logo.png',
                    fit: BoxFit.contain,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 2),
            const Text(
              'خدماتك بين يديك',
              style: TextStyle(
                color: _gold,
                fontSize: 10.5,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildPanel({
    required String phoneHint,
    required dynamic pwdMin,
    required dynamic pwdMax,
    required List<AccountType> types,
  }) {
    return Container(
      padding: const EdgeInsets.fromLTRB(17, 20, 17, 18),
      decoration: BoxDecoration(
        color: _navySoft.withValues(alpha: 0.94),
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: Colors.white.withValues(alpha: 0.07)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.25),
            blurRadius: 28,
            offset: const Offset(0, 14),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'إنشاء حساب جديد',
            style: TextStyle(
              color: _white,
              fontSize: 23,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 5),
          const Text(
            'أنشئ حسابك وابدأ باستخدام خدمات Rani Hna',
            style: TextStyle(
              color: _muted,
              fontSize: 12.5,
              height: 1.5,
            ),
          ),
          const SizedBox(height: 20),

          _AuthField(
            controller: _name,
            label: 'الاسم الكامل',
            hint: 'اكتب اسمك الكامل',
            icon: Icons.person_outline_rounded,
            validator: _validateName,
          ),
          const SizedBox(height: 12),

          _AuthField(
            controller: _phone,
            label: 'رقم الهاتف',
            hint: phoneHint.replaceFirst('مثال: ', ''),
            icon: Icons.phone_android_rounded,
            keyboardType: TextInputType.phone,
            validator: _validatePhone,
          ),
          const SizedBox(height: 7),
          _hintRow(Icons.info_outline_rounded, phoneHint),
          const SizedBox(height: 15),

          if (types.length > 1) ...[
            _sectionTitle('نوع الحساب', 'اختياري'),
            const SizedBox(height: 9),
            _accountTypePicker(types),
            const SizedBox(height: 17),
          ],

          _AuthField(
            controller: _pass,
            label: 'كلمة المرور',
            hint: 'اختر كلمة مرور قوية',
            icon: Icons.lock_outline_rounded,
            obscure: _obscure,
            suffix: IconButton(
              onPressed: () => setState(() => _obscure = !_obscure),
              icon: Icon(
                _obscure
                    ? Icons.visibility_off_outlined
                    : Icons.visibility_outlined,
                color: _muted,
                size: 20,
              ),
            ),
            validator: _validatePassword,
          ),
          const SizedBox(height: 7),
          _hintRow(
            Icons.security_rounded,
            '$pwdMin - $pwdMax حرف',
          ),
          const SizedBox(height: 12),

          _AuthField(
            controller: _confirm,
            label: 'تأكيد كلمة المرور',
            hint: 'أعد كتابة كلمة المرور',
            icon: Icons.verified_user_outlined,
            obscure: _obscureConfirm,
            suffix: IconButton(
              onPressed: () =>
                  setState(() => _obscureConfirm = !_obscureConfirm),
              icon: Icon(
                _obscureConfirm
                    ? Icons.visibility_off_outlined
                    : Icons.visibility_outlined,
                color: _muted,
                size: 20,
              ),
            ),
            validator: _validateConfirm,
          ),
          const SizedBox(height: 20),

          _GoldButton(
            label: 'إنشاء الحساب',
            icon: Icons.person_add_alt_1_rounded,
            loading: _submitting,
            onPressed: _config['registration_allowed'] == true
                ? _submit
                : null,
          ),
        ],
      ),
    );
  }

  Widget _sectionTitle(String title, String small) {
    return SafeRow(
      children: [
        Text(
          title,
          style: const TextStyle(
            color: _white,
            fontSize: 12,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(width: 7),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
          decoration: BoxDecoration(
            color: _gold.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(AppRadius.pill),
            border: Border.all(color: _gold.withValues(alpha: 0.14)),
          ),
          child: Text(
            small,
            style: const TextStyle(
              color: _gold,
              fontSize: 9,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ],
    );
  }

  Widget _hintRow(IconData icon, String text) {
    return Row(
      children: [
        Icon(icon, color: const Color(0xFF647887), size: 13),
        const SizedBox(width: 5),
        Expanded(
          child: Text(
            text,
            style: const TextStyle(
              color: Color(0xFF718391),
              fontSize: 10,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }

  Widget _accountTypePicker(List<AccountType> types) {
    return Wrap(
      spacing: 7,
      runSpacing: 7,
      children: types.map((t) {
        final selected = _accountType == t.key;

        return GestureDetector(
          onTap: () => setState(() => _accountType = t.key),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            padding: const EdgeInsets.symmetric(
              horizontal: 11,
              vertical: 9,
            ),
            decoration: BoxDecoration(
              color: selected
                  ? _gold.withValues(alpha: 0.10)
                  : _navy.withValues(alpha: 0.70),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: selected
                    ? _gold
                    : Colors.white.withValues(alpha: 0.10),
                width: selected ? 1.2 : 1,
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Flexible(child: Text(
                  t.icon, maxLines: 1, overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 15),
                )),
                const SizedBox(width: 5),
                Flexible(child: Text(
                  t.label, maxLines: 1, overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: selected ? _gold : _white,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                  ),
                )),
                if (selected) ...[
                  const SizedBox(width: 4),
                  const Icon(
                    Icons.check_circle_rounded,
                    color: _gold,
                    size: 15,
                  ),
                ],
              ],
            ),
          ),
        );
      }).toList(),
    );
  }

  static Widget _roundIcon(IconData icon, Color color) {
    return Container(
      width: 68,
      height: 68,
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.10),
        shape: BoxShape.circle,
        border: Border.all(color: color.withValues(alpha: 0.18)),
      ),
      child: Icon(icon, color: color, size: 34),
    );
  }
}

class _AuthField extends StatelessWidget {
  const _AuthField({
    required this.controller,
    required this.label,
    required this.hint,
    required this.icon,
    this.obscure = false,
    this.suffix,
    this.keyboardType,
    this.validator,
  });

  final TextEditingController controller;
  final String label;
  final String hint;
  final IconData icon;
  final bool obscure;
  final Widget? suffix;
  final TextInputType? keyboardType;
  final String? Function(String?)? validator;

  static const Color _navy = Color(0xFF031421);
  static const Color _gold = Color(0xFFFFC400);
  static const Color _white = Color(0xFFF8FAFC);
  static const Color _muted = Color(0xFF8FA0AE);

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: controller,
      obscureText: obscure,
      keyboardType: keyboardType,
      validator: validator,
      textDirection: Directionality.of(context),
      style: const TextStyle(
        color: _white,
        fontSize: 14,
        fontWeight: FontWeight.w600,
      ),
      cursorColor: _gold,
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        labelStyle: const TextStyle(
          color: _muted,
          fontSize: 12,
          fontWeight: FontWeight.w600,
        ),
        floatingLabelStyle: const TextStyle(
          color: _gold,
          fontSize: 12,
          fontWeight: FontWeight.w800,
        ),
        hintStyle: const TextStyle(
          color: Color(0xFF526675),
          fontSize: 12,
        ),
        prefixIcon: Icon(icon, color: _muted, size: 20),
        suffixIcon: suffix,
        filled: true,
        fillColor: _navy.withValues(alpha: 0.82),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 16,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: Color(0xFF203746)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: _gold, width: 1.35),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(
            color: AppColors.error.withValues(alpha: 0.8),
          ),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(
            color: AppColors.error,
            width: 1.25,
          ),
        ),
        errorStyle: const TextStyle(
          color: Color(0xFFFF8A80),
          fontSize: 10.5,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

class _GoldButton extends StatelessWidget {
  const _GoldButton({
    required this.label,
    required this.icon,
    required this.onPressed,
    this.loading = false,
  });

  final String label;
  final IconData icon;
  final VoidCallback? onPressed;
  final bool loading;

  static const Color _gold = Color(0xFFFFC400);
  static const Color _navy = Color(0xFF031421);

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 56,
      child: ElevatedButton(
        onPressed: loading ? null : onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: _gold,
          foregroundColor: _navy,
          disabledBackgroundColor: _gold.withValues(alpha: 0.42),
          disabledForegroundColor: _navy.withValues(alpha: 0.55),
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(17),
          ),
        ),
        child: loading
            ? const SizedBox(
                width: 23,
                height: 23,
                child: CircularProgressIndicator(
                  strokeWidth: 2.5,
                  color: _navy,
                ),
              )
            : SafeRow(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    label,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(width: 9),
                  Icon(icon, size: 21),
                ],
              ),
      ),
    );
  }
}

class _AuthBackground extends StatelessWidget {
  const _AuthBackground();

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: _AuthBackgroundPainter(),
    );
  }
}

class _AuthBackgroundPainter extends CustomPainter {
  static const Color navy = Color(0xFF031421);
  static const Color gold = Color(0xFFFFC400);

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(
      Offset.zero & size,
      Paint()..color = navy,
    );

    final glow = Paint()
      ..shader = RadialGradient(
        colors: [
          gold.withValues(alpha: 0.08),
          Colors.transparent,
        ],
      ).createShader(
        Rect.fromCircle(
          center: Offset(size.width * 0.78, size.height * 0.15),
          radius: size.width * 0.62,
        ),
      );

    canvas.drawCircle(
      Offset(size.width * 0.78, size.height * 0.15),
      size.width * 0.62,
      glow,
    );

    final line = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..color = gold.withValues(alpha: 0.26);

    final rect = Rect.fromLTWH(
      -size.width * 0.45,
      size.height * 0.78,
      size.width * 1.90,
      size.height * 0.30,
    );

    canvas.drawArc(rect, 3.24, 2.78, false, line);

    final thin = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.8
      ..color = gold.withValues(alpha: 0.11);

    final rect2 = Rect.fromLTWH(
      -size.width * 0.36,
      size.height * 0.80,
      size.width * 1.72,
      size.height * 0.26,
    );

    canvas.drawArc(rect2, 3.26, 2.68, false, thin);

    final dot = Paint()..color = gold.withValues(alpha: 0.16);

    for (final point in [
      Offset(size.width * 0.08, size.height * 0.19),
      Offset(size.width * 0.91, size.height * 0.25),
      Offset(size.width * 0.14, size.height * 0.62),
      Offset(size.width * 0.87, size.height * 0.68),
    ]) {
      canvas.drawCircle(point, 2.1, dot);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
