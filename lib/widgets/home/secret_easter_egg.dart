import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../core/app_strings.dart';

class SecretEasterEgg extends StatefulWidget {
  final String userName;
  final String? userAvatar;

  const SecretEasterEgg({super.key, required this.userName, this.userAvatar});

  @override
  State<SecretEasterEgg> createState() => _SecretEasterEggState();
}

class _SecretEasterEggState extends State<SecretEasterEgg>
    with TickerProviderStateMixin {
  // ============ Animations ============
  late AnimationController _bgCtrl;
  late AnimationController _logoCtrl;
  late AnimationController _nameCtrl;
  late AnimationController _messageCtrl;
  late AnimationController _copyrightCtrl;
  late AnimationController _starsCtrl;
  late AnimationController _heartCtrl;
  late AnimationController _ringCtrl;

  late Animation<double> _bgFade;
  late Animation<double> _logoScale;
  late Animation<double> _logoFade;
  late Animation<Offset> _nameSlide;
  late Animation<double> _nameFade;
  late Animation<double> _messageFade;
  late Animation<double> _copyrightFade;
  late Animation<double> _heartPulse;

  // ============ Stars ============
  late List<_Star> _stars;

  @override
  void initState() {
    super.initState();
    _initStars();
    _initAnimations();
    _runSequence();
    _hapticFeedback();
  }

  // ============================================================
  // Stars
  // ============================================================
  void _initStars() {
    final rnd = math.Random();
    _stars = List.generate(24, (i) {
      return _Star(
        x: rnd.nextDouble(),
        y: rnd.nextDouble(),
        size: 8 + rnd.nextDouble() * 16,
        delay: rnd.nextDouble() * 0.6,
        duration: 1.5 + rnd.nextDouble() * 1.5,
      );
    });
  }

  // ============================================================
  // Animations
  // ============================================================
  void _initAnimations() {
    // Background
    _bgCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 350),
    );
    _bgFade = CurvedAnimation(parent: _bgCtrl, curve: Curves.easeOut);

    // Logo
    _logoCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 700),
    );
    _logoScale = Tween<double>(
      begin: 0.4,
      end: 1.0,
    ).animate(CurvedAnimation(parent: _logoCtrl, curve: Curves.elasticOut));
    _logoFade = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _logoCtrl,
        curve: const Interval(0.0, 0.5, curve: Curves.easeIn),
      ),
    );

    // Name
    _nameCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );
    _nameSlide = Tween<Offset>(
      begin: const Offset(0, 0.4),
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: _nameCtrl, curve: Curves.easeOutCubic));
    _nameFade = CurvedAnimation(parent: _nameCtrl, curve: Curves.easeIn);

    // Message
    _messageCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 500),
    );
    _messageFade = CurvedAnimation(parent: _messageCtrl, curve: Curves.easeIn);

    // Copyright
    _copyrightCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 500),
    );
    _copyrightFade = CurvedAnimation(
      parent: _copyrightCtrl,
      curve: Curves.easeIn,
    );

    // Stars (infinite)
    _starsCtrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 3),
    )..repeat();

    // Heart (infinite pulse)
    _heartCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..repeat(reverse: true);
    _heartPulse = Tween<double>(
      begin: 1.0,
      end: 1.25,
    ).animate(CurvedAnimation(parent: _heartCtrl, curve: Curves.easeInOut));

    // Ring rotation (infinite)
    _ringCtrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 12),
    )..repeat();
  }

  void _runSequence() async {
    _bgCtrl.forward();
    await Future.delayed(const Duration(milliseconds: 150));
    if (!mounted) return;
    _logoCtrl.forward();

    await Future.delayed(const Duration(milliseconds: 250));
    if (!mounted) return;
    _nameCtrl.forward();

    await Future.delayed(const Duration(milliseconds: 300));
    if (!mounted) return;
    _messageCtrl.forward();

    await Future.delayed(const Duration(milliseconds: 250));
    if (!mounted) return;
    _copyrightCtrl.forward();
  }

  // ============================================================
  // Haptic
  // ============================================================
  void _hapticFeedback() {
    HapticFeedback.mediumImpact();
    Future.delayed(const Duration(milliseconds: 400), () {
      HapticFeedback.lightImpact();
    });
  }

  // ============================================================
  // Dispose
  // ============================================================
  @override
  void dispose() {
    _bgCtrl.dispose();
    _logoCtrl.dispose();
    _nameCtrl.dispose();
    _messageCtrl.dispose();
    _copyrightCtrl.dispose();
    _starsCtrl.dispose();
    _heartCtrl.dispose();
    _ringCtrl.dispose();
    super.dispose();
  }

  // ============================================================
  // Build
  // ============================================================
  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _bgFade,
      builder: (_, __) {
        return Opacity(
          opacity: _bgFade.value,
          child: Container(
            decoration: const BoxDecoration(
              gradient: RadialGradient(
                center: Alignment.center,
                radius: 1.0,
                colors: [Color(0xFF1A1F3A), Color(0xFF0A0E1F), Colors.black],
                stops: [0.0, 0.6, 1.0],
              ),
            ),
            child: Stack(
              children: [
                // Animated stars layer
                _buildStarsLayer(),

                // Rotating decorative rings
                _buildRotatingRings(),

                // Center content
                Center(
                  child: SingleChildScrollView(
                    physics: const NeverScrollableScrollPhysics(),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 24),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          _buildLogo(),
                          const SizedBox(height: 28),
                          _buildName(),
                          const SizedBox(height: 20),
                          _buildMessage(),
                          const SizedBox(height: 24),
                          _buildHeart(),
                          const SizedBox(height: 32),
                          _buildCopyright(),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  // ============================================================
  // Rotating Rings
  // ============================================================
  Widget _buildRotatingRings() {
    return AnimatedBuilder(
      animation: _ringCtrl,
      builder: (_, __) {
        final size = MediaQuery.of(context).size;
        final angle = _ringCtrl.value * 2 * math.pi;

        return Positioned.fill(
          child: IgnorePointer(
            child: CustomPaint(
              painter: _RingsPainter(angle: angle, size: size),
            ),
          ),
        );
      },
    );
  }

  // ============================================================
  // Stars Layer
  // ============================================================
  Widget _buildStarsLayer() {
    return AnimatedBuilder(
      animation: _starsCtrl,
      builder: (_, __) {
        return Stack(
          children: _stars.map((star) {
            final progress = (_starsCtrl.value + star.delay) % 1.0;
            final opacity = _computeOpacity(progress);
            final translateY = _computeY(progress);
            return Positioned(
              left: star.x * MediaQuery.of(context).size.width,
              top: star.y * MediaQuery.of(context).size.height + translateY,
              child: Opacity(
                opacity: opacity,
                child: Container(
                  width: star.size * 0.22,
                  height: star.size * 0.22,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: Colors.white.withValues(alpha: .6),
                        blurRadius: star.size * 0.5,
                        spreadRadius: star.size * 0.15,
                      ),
                    ],
                  ),
                ),
              ),
            );
          }).toList(),
        );
      },
    );
  }

  double _computeOpacity(double progress) {
    if (progress < 0.2) return progress / 0.2;
    if (progress < 0.6) return 1.0;
    if (progress < 0.8) return 1.0 - (progress - 0.6) / 0.2;
    return 0;
  }

  double _computeY(double progress) {
    return -progress * 30;
  }

  // ============================================================
  // Logo
  // ============================================================
  Widget _buildLogo() {
    return AnimatedBuilder(
      animation: _logoCtrl,
      builder: (_, __) {
        return FadeTransition(
          opacity: _logoFade,
          child: ScaleTransition(
            scale: _logoScale,
            child: Container(
              width: 150,
              height: 150,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    Colors.white.withValues(alpha: 0.15),
                    Colors.white.withValues(alpha: 0.05),
                  ],
                ),
                border: Border.all(
                  color: Colors.white.withValues(alpha: 0.25),
                  width: 2,
                ),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFF1E88E5).withValues(alpha: 0.45),
                    blurRadius: 40,
                    spreadRadius: 8,
                  ),
                  BoxShadow(
                    color: const Color(0xFF64B5F6).withValues(alpha: 0.25),
                    blurRadius: 60,
                    spreadRadius: 12,
                  ),
                ],
              ),
              child: Center(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(75),
                  child: Container(
                    width: 118,
                    height: 118,
                    color: Colors.white,
                    child: Image.asset(
                      'assets/images/logo.png',
                      fit: BoxFit.contain,
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  // ============================================================
  // Name
  // ============================================================
  Widget _buildName() {
    return AnimatedBuilder(
      animation: _nameCtrl,
      builder: (_, __) {
        return FadeTransition(
          opacity: _nameFade,
          child: SlideTransition(
            position: _nameSlide,
            child: Column(
              children: [
                ShaderMask(
                  shaderCallback: (bounds) => const LinearGradient(
                    colors: [Colors.white, Color(0xFF64B5F6), Colors.white],
                  ).createShader(bounds),
                  child: const Text(
                    'Rani Hna',
                    style: TextStyle(
                      fontSize: 34,
                      fontWeight: FontWeight.w900,
                      color: Colors.white,
                      letterSpacing: 3,
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  widget.userName.isEmpty
                      ? AppStrings.t('مرحباً بك', 'Welcome', 'Bienvenue')
                      : '— ${widget.userName} —',
                  style: TextStyle(
                    fontSize: 14,
                    color: Colors.white.withValues(alpha: 0.75),
                    letterSpacing: 1,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  // ============================================================
  // Message
  // ============================================================
  Widget _buildMessage() {
    return FadeTransition(
      opacity: _messageFade,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 10),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: Colors.white.withValues(alpha: 0.18)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.auto_awesome_rounded,
              size: 15,
              color: Colors.white.withValues(alpha: .85),
            ),
            const SizedBox(width: 8),
            Flexible(child: Text(
              AppStrings.t(
                'شكراً لاستخدامك',
                'Thanks for using',
                'Merci d\'utiliser',
              ), maxLines: 1, overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 13,
                color: Colors.white,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.5,
              ),
            )),
            const SizedBox(width: 8),
            Icon(
              Icons.auto_awesome_rounded,
              size: 15,
              color: Colors.white.withValues(alpha: .85),
            ),
          ],
        ),
      ),
    );
  }

  // ============================================================
  // Heart
  // ============================================================
  Widget _buildHeart() {
    return FadeTransition(
      opacity: _messageFade,
      child: AnimatedBuilder(
        animation: _heartPulse,
        builder: (_, __) {
          return Transform.scale(
            scale: _heartPulse.value,
            child: Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: const Color(0xFFE91E63).withValues(alpha: .15),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFFE91E63).withValues(alpha: .35),
                    blurRadius: 20,
                    spreadRadius: 2,
                  ),
                ],
              ),
              child: const Icon(
                Icons.favorite_rounded,
                color: Color(0xFFE91E63),
                size: 30,
              ),
            ),
          );
        },
      ),
    );
  }

  // ============================================================
  // Copyright
  // ============================================================
  Widget _buildCopyright() {
    return FadeTransition(
      opacity: _copyrightFade,
      child: Column(
        children: [
          Container(
            width: 60,
            height: 1,
            color: Colors.white.withValues(alpha: 0.2),
          ),
          const SizedBox(height: 14),
          Text(
            '© 2026  •  v1.0.0',
            style: TextStyle(
              fontSize: 11,
              color: Colors.white.withValues(alpha: 0.5),
              letterSpacing: 1.2,
            ),
          ),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
            decoration: BoxDecoration(
              color: const Color(0xFFFFD54F).withValues(alpha: .12),
              borderRadius: BorderRadius.circular(999),
              border: Border.all(
                color: const Color(0xFFFFD54F).withValues(alpha: .30),
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.auto_awesome_rounded,
                  size: 12,
                  color: Color(0xFFFFD54F),
                ),
                const SizedBox(width: 6),
                Flexible(child: Text(
                  AppStrings.t(
                    'اكتشفت الشاشة السرية',
                    'You found the secret screen',
                    'Écran secret découvert',
                  ), maxLines: 1, overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 10.5,
                    color: const Color(0xFFFFD54F).withValues(alpha: .95),
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.5,
                  ),
                )),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ============================================================
// Star Model
// ============================================================
class _Star {
  final double x;
  final double y;
  final double size;
  final double delay;
  final double duration;

  _Star({
    required this.x,
    required this.y,
    required this.size,
    required this.delay,
    required this.duration,
  });
}

// ============================================================
// Rotating Rings Painter
// ============================================================
class _RingsPainter extends CustomPainter {
  final double angle;
  final Size size;

  _RingsPainter({required this.angle, required this.size});

  @override
  void paint(Canvas canvas, Size canvasSize) {
    final center = Offset(size.width / 2, size.height / 2);

    // Ring 1 — large
    final paint1 = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2
      ..color = const Color(0xFF64B5F6).withValues(alpha: .15);

    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(angle);
    canvas.translate(-center.dx, -center.dy);

    final r1 = size.width * 0.55;
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: r1),
      0,
      math.pi * 1.4,
      false,
      paint1,
    );
    canvas.restore();

    // Ring 2 — medium
    final paint2 = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0
      ..color = const Color(0xFF1E88E5).withValues(alpha: .12);

    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(-angle * 0.7);
    canvas.translate(-center.dx, -center.dy);

    final r2 = size.width * 0.72;
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: r2),
      math.pi * 0.3,
      math.pi * 1.1,
      false,
      paint2,
    );
    canvas.restore();

    // Ring 3 — small dotted
    final paint3 = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5
      ..strokeCap = StrokeCap.round
      ..color = const Color(0xFFFFD54F).withValues(alpha: .18);

    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(angle * 1.3);
    canvas.translate(-center.dx, -center.dy);

    final r3 = size.width * 0.42;
    for (int i = 0; i < 12; i++) {
      final start = (i / 12) * 2 * math.pi;
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: r3),
        start,
        0.08,
        false,
        paint3,
      );
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _RingsPainter oldDelegate) =>
      oldDelegate.angle != angle;
}
