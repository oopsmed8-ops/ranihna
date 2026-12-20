// lib/screens/login_screen.dart
//
// Rani Hna — Authentication UI
// ملاحظة: تم تغيير الواجهة فقط. منطق الاتصال، المصادقة، الحظر، الجلسة
// والتنقل بعد تسجيل الدخول بقي كما هو.

import 'package:flutter/material.dart';

import '../core/server_config.dart';
import '../core/session_manager.dart';
import '../services/auth_service.dart';
import '../theme/app_colors.dart';
import '../theme/app_radius.dart';
import 'admin_screen.dart';
import 'home_screen.dart';
import 'signup_screen.dart';

import 'package:test_flutter/widgets/common/safe_row.dart';
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  static const Color _navy = Color(0xFF031421);
  static const Color _navySoft = Color(0xFF071D2D);
  static const Color _gold = Color(0xFFFFC400);
  static const Color _goldDeep = Color(0xFFE6A900);
  static const Color _white = Color(0xFFF8FAFC);
  static const Color _muted = Color(0xFF9AA8B5);

  final _phone = TextEditingController();
  final _pass = TextEditingController();
  final _formKey = GlobalKey<FormState>();

  bool _loading = false;
  bool _obscure = true;
  bool _serverOk = false;
  String _status = 'جاري الاتصال بالخادم...';
  int _remainingAttempts = -1;
  bool _isBlocked = false;
  int _blockSeconds = 0;

  @override
  void initState() {
    super.initState();
    _initServer();
  }

  Future<void> _initServer() async {
    if (mounted) {
      setState(() {
        _status = 'جاري الاتصال بالخادم...';
        _serverOk = false;
      });
    }

    final ok = await ServerConfig.init();
    if (!mounted) return;

    setState(() {
      _serverOk = ok;
      _status = ok ? 'تم الاتصال بالخادم' : 'تعذّر الاتصال بالخادم';
    });
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (_isBlocked) return;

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

    if (res['success'] == true) {
      await SessionManager.setFirstTimeDone();

      final user = await SessionManager.getUser();
      if (!mounted || user == null) return;

      final isAdmin = user['role'] == 'admin';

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

      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) =>
              isAdmin ? const AdminScreen() : const HomeScreen(),
        ),
      );
      return;
    }

    if (res['blocked'] == true) {
      final retry = res['retry_after_seconds'] ?? 0;

      setState(() {
        _isBlocked = true;
        _blockSeconds = retry;
      });

      _showBlockDialog(
        res['message']?.toString() ?? 'تم الحظر مؤقتاً',
        retry,
      );
      return;
    }

    final remaining = res['remaining_attempts'];
    if (remaining is int) {
      setState(() => _remainingAttempts = remaining);
    }

    _snack(
      res['message']?.toString() ?? 'فشل تسجيل الدخول',
      error: true,
    );
  }

  void _showBlockDialog(String message, int retrySeconds) {
    final minutes = (retrySeconds / 60).ceil();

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
              _statusIcon(
                icon: Icons.lock_clock_rounded,
                color: AppColors.error,
              ),
              const SizedBox(height: 16),
              const Text(
                'محاولات كثيرة',
                style: TextStyle(
                  color: _white,
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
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
              style: TextStyle(color: _gold, fontWeight: FontWeight.w800),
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
    _phone.dispose();
    _pass.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);

    return Scaffold(
      backgroundColor: _navy,
      resizeToAvoidBottomInset: true,
      body: Directionality(
        textDirection: Directionality.of(context),
        child: Stack(
          children: [
            const Positioned.fill(child: _AuthBackground()),
            SafeArea(
              child: SingleChildScrollView(
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                padding: const EdgeInsets.fromLTRB(22, 18, 22, 24),
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    minHeight: size.height -
                        MediaQuery.paddingOf(context).vertical -
                        42,
                  ),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      children: [
                        _buildTopBar(),
                        SizedBox(height: size.height < 700 ? 18 : 28),
                        _buildBrand(),
                        const SizedBox(height: 24),
                        _buildLoginPanel(),
                        const SizedBox(height: 18),
                        _buildSignupLink(),
                        const SizedBox(height: 16),
                        _buildFooter(),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTopBar() {
    return Row(
      children: [
        const Spacer(),
        _serverPill(),
      ],
    );
  }

  Widget _serverPill() {
    final color = _serverOk ? const Color(0xFF55D68A) : const Color(0xFFFFB74D);

    return AnimatedContainer(
      duration: const Duration(milliseconds: 250),
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(AppRadius.pill),
        border: Border.all(color: color.withValues(alpha: 0.24)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 7,
            height: 7,
            decoration: BoxDecoration(
              color: color,
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: color.withValues(alpha: 0.45),
                  blurRadius: 7,
                ),
              ],
            ),
          ),
          const SizedBox(width: 7),
          Flexible(child: Text(
            _status, maxLines: 1, overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: color,
              fontSize: 10.5,
              fontWeight: FontWeight.w700,
            ),
          )),
        ],
      ),
    );
  }

  Widget _buildBrand() {
    return Column(
      children: [
        Container(
          width: 116,
          height: 116,
          padding: const EdgeInsets.all(13),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(32),
            border: Border.all(
              color: _gold.withValues(alpha: 0.95),
              width: 2,
            ),
            boxShadow: [
              BoxShadow(
                color: _gold.withValues(alpha: 0.17),
                blurRadius: 30,
                spreadRadius: 5,
              ),
            ],
          ),
          child: Image.asset(
            'assets/images/logo.png',
            fit: BoxFit.contain,
            filterQuality: FilterQuality.high,
          ),
        ),
        const SizedBox(height: 15),
        const Text(
          'Rani Hna',
          style: TextStyle(
            color: _white,
            fontSize: 31,
            fontWeight: FontWeight.w900,
            letterSpacing: 0.2,
          ),
        ),
        const SizedBox(height: 4),
        RichText(
          text: const TextSpan(
            children: [
              TextSpan(
                text: 'خدماتك ',
                style: TextStyle(
                  color: _white,
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                ),
              ),
              TextSpan(
                text: 'بين يديك',
                style: TextStyle(
                  color: _gold,
                  fontSize: 15,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildLoginPanel() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(18, 20, 18, 18),
      decoration: BoxDecoration(
        color: _navySoft.withValues(alpha: 0.93),
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: Colors.white.withValues(alpha: 0.07)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.24),
            blurRadius: 26,
            offset: const Offset(0, 14),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'تسجيل الدخول',
            textAlign: TextAlign.right,
            style: TextStyle(
              color: _white,
              fontSize: 22,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 5),
          const Text(
            'أهلاً بعودتك، سجّل دخولك للوصول إلى خدماتك',
            textAlign: TextAlign.right,
            style: TextStyle(
              color: _muted,
              fontSize: 12.5,
              height: 1.5,
            ),
          ),
          const SizedBox(height: 19),

          if (_remainingAttempts >= 0 &&
              _remainingAttempts <= 3 &&
              !_isBlocked) ...[
            _warningBanner(
              Icons.warning_amber_rounded,
              _remainingAttempts == 0
                  ? 'لا توجد محاولات متبقية — قد يُحظر حسابك قريباً'
                  : 'تبقّى لك $_remainingAttempts محاولة فقط',
            ),
            const SizedBox(height: 12),
          ],

          if (_isBlocked) ...[
            _warningBanner(
              Icons.block_rounded,
              'الحساب محظور مؤقتاً. حاول لاحقاً.',
              error: true,
            ),
            const SizedBox(height: 12),
          ],

          _AuthField(
            controller: _phone,
            label: 'رقم الهاتف',
            hint: '0556 12 34 56',
            icon: Icons.phone_android_rounded,
            keyboardType: TextInputType.phone,
            validator: (v) => (v == null || v.trim().length < 10)
                ? 'رقم غير صالح'
                : null,
          ),
          const SizedBox(height: 12),
          _AuthField(
            controller: _pass,
            label: 'كلمة المرور',
            hint: 'أدخل كلمة المرور',
            icon: Icons.lock_outline_rounded,
            obscure: _obscure,
            suffix: IconButton(
              tooltip: _obscure ? 'إظهار كلمة المرور' : 'إخفاء كلمة المرور',
              onPressed: () => setState(() => _obscure = !_obscure),
              icon: Icon(
                _obscure
                    ? Icons.visibility_off_outlined
                    : Icons.visibility_outlined,
                color: _muted,
                size: 20,
              ),
            ),
            validator: (v) =>
                (v == null || v.length < 4) ? 'كلمة مرور قصيرة' : null,
          ),
          const SizedBox(height: 18),

          _GoldButton(
            label: _isBlocked ? 'محظور مؤقتاً' : 'تسجيل الدخول',
            icon: _isBlocked
                ? Icons.block_rounded
                : Icons.login_rounded,
            loading: _loading,
            onPressed: _isBlocked ? null : _submit,
          ),
        ],
      ),
    );
  }

  Widget _warningBanner(
    IconData icon,
    String message, {
    bool error = false,
  }) {
    final color = error ? AppColors.error : const Color(0xFFFFB74D);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color.withValues(alpha: 0.20)),
      ),
      child: Row(
        children: [
          Icon(icon, color: color, size: 19),
          const SizedBox(width: 9),
          Expanded(
            child: Text(
              message,
              style: TextStyle(
                color: color,
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
                height: 1.45,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSignupLink() {
    return Column(
      children: [
        const Text(
          'ليس لديك حساب؟',
          style: TextStyle(
            color: _muted,
            fontSize: 12.5,
          ),
        ),
        const SizedBox(height: 6),
        TextButton(
          onPressed: _loading || _isBlocked
              ? null
              : () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const SignupScreen(),
                    ),
                  ),
          style: TextButton.styleFrom(
            foregroundColor: _gold,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
          ),
          child: const Text(
            'إنشاء حساب جديد',
            style: TextStyle(
              color: _gold,
              fontSize: 14,
              fontWeight: FontWeight.w900,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildFooter() {
    return const Text(
      'كل احتياجاتك في مكان واحد',
      style: TextStyle(
        color: Color(0xFF617382),
        fontSize: 11,
        fontWeight: FontWeight.w600,
      ),
    );
  }

  static Widget _statusIcon({
    required IconData icon,
    required Color color,
  }) {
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
    final background = Paint()..color = navy;
    canvas.drawRect(Offset.zero & size, background);

    final glow = Paint()
      ..shader = RadialGradient(
        colors: [
          gold.withValues(alpha: 0.08),
          Colors.transparent,
        ],
      ).createShader(
        Rect.fromCircle(
          center: Offset(size.width * 0.76, size.height * 0.18),
          radius: size.width * 0.60,
        ),
      );

    canvas.drawCircle(
      Offset(size.width * 0.76, size.height * 0.18),
      size.width * 0.60,
      glow,
    );

    final line = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0
      ..color = gold.withValues(alpha: 0.30);

    final arcRect = Rect.fromLTWH(
      -size.width * 0.42,
      size.height * 0.73,
      size.width * 1.84,
      size.height * 0.37,
    );

    canvas.drawArc(arcRect, mathPi * 1.03, mathPi * 0.91, false, line);

    final thinLine = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.8
      ..color = gold.withValues(alpha: 0.12);

    final secondRect = Rect.fromLTWH(
      -size.width * 0.34,
      size.height * 0.76,
      size.width * 1.68,
      size.height * 0.32,
    );

    canvas.drawArc(
      secondRect,
      mathPi * 1.04,
      mathPi * 0.87,
      false,
      thinLine,
    );

    final dotPaint = Paint()..color = gold.withValues(alpha: 0.18);
    for (final point in [
      Offset(size.width * 0.10, size.height * 0.22),
      Offset(size.width * 0.88, size.height * 0.30),
      Offset(size.width * 0.18, size.height * 0.61),
      Offset(size.width * 0.84, size.height * 0.67),
    ]) {
      canvas.drawCircle(point, 2.2, dotPaint);
    }
  }

  static const double mathPi = 3.141592653589793;

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
