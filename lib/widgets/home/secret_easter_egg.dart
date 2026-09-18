import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:cached_network_image/cached_network_image.dart';

class SecretEasterEgg extends StatefulWidget {
  final String userName;
  final String? userAvatar;

  const SecretEasterEgg({
    super.key,
    required this.userName,
    this.userAvatar,
  });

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
    const symbols = ['✦', '✨', '✧', '⭐', '🌟', '💫'];
    _stars = List.generate(22, (i) {
      return _Star(
        x: rnd.nextDouble(),
        y: rnd.nextDouble(),
        size: 10 + rnd.nextDouble() * 14,
        symbol: symbols[rnd.nextInt(symbols.length)],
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
    _logoScale = Tween<double>(begin: 0.4, end: 1.0).animate(
      CurvedAnimation(parent: _logoCtrl, curve: Curves.elasticOut),
    );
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
    ).animate(
      CurvedAnimation(parent: _nameCtrl, curve: Curves.easeOutCubic),
    );
    _nameFade = CurvedAnimation(parent: _nameCtrl, curve: Curves.easeIn);

    // Message
    _messageCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 500),
    );
    _messageFade =
        CurvedAnimation(parent: _messageCtrl, curve: Curves.easeIn);

    // Copyright
    _copyrightCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 500),
    );
    _copyrightFade =
        CurvedAnimation(parent: _copyrightCtrl, curve: Curves.easeIn);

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
    _heartPulse = Tween<double>(begin: 1.0, end: 1.3).animate(
      CurvedAnimation(parent: _heartCtrl, curve: Curves.easeInOut),
    );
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
            decoration: BoxDecoration(
              gradient: RadialGradient(
                center: Alignment.center,
                radius: 1.0,
                colors: [
                  const Color(0xFF1a1f3a),
                  const Color(0xFF0a0e1f),
                  Colors.black,
                ],
                stops: const [0.0, 0.6, 1.0],
              ),
            ),
            child: Stack(
              children: [
                // Stars layer
                _buildStarsLayer(),

                // Center content
                Center(
                  child: SingleChildScrollView(
                    physics: const NeverScrollableScrollPhysics(),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        _buildLogo(),
                        const SizedBox(height: 28),
                        _buildName(),
                        const SizedBox(height: 16),
                        _buildMessage(),
                        const SizedBox(height: 24),
                        _buildHeart(),
                        const SizedBox(height: 32),
                        _buildCopyright(),
                      ],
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
              top: star.y * MediaQuery.of(context).size.height +
                  translateY,
              child: Opacity(
                opacity: opacity,
                child: Text(
                  star.symbol,
                  style: TextStyle(
                    fontSize: star.size,
                    color: Colors.white.withValues(alpha: 0.9),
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
    // Twinkle: peak at 0.5
    if (progress < 0.2) return progress / 0.2;
    if (progress < 0.6) return 1.0;
    if (progress < 0.8) return 1.0 - (progress - 0.6) / 0.2;
    return 0;
  }

  double _computeY(double progress) {
    // Slow float upward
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
              width: 140,
              height: 140,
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
                    color: const Color(0xFF1E88E5).withValues(alpha: 0.4),
                    blurRadius: 30,
                    spreadRadius: 5,
                  ),
                ],
              ),
              child: Center(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(70),
                  child: Container(
                    width: 110,
                    height: 110,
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
                    colors: [
                      Colors.white,
                      Color(0xFF64B5F6),
                      Colors.white,
                    ],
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
                const SizedBox(height: 6),
                Text(
                  '— ${widget.userName} —',
                  style: TextStyle(
                    fontSize: 14,
                    color: Colors.white.withValues(alpha: 0.7),
                    letterSpacing: 1,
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
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(999),
          border: Border.all(
            color: Colors.white.withValues(alpha: 0.15),
          ),
        ),
        child: const Text(
          '✨  شكراً لاستخدامك  ✨',
          style: TextStyle(
            fontSize: 13,
            color: Colors.white,
            fontWeight: FontWeight.w600,
            letterSpacing: 0.5,
          ),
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
            child: const Text(
              '❤️',
              style: TextStyle(fontSize: 28),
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
          const SizedBox(height: 6),
          Text(
            'اكتشفت الشاشة السرية 🌟',
            style: TextStyle(
              fontSize: 10,
              color: const Color(0xFFFFD54F).withValues(alpha: 0.9),
              fontWeight: FontWeight.w700,
              letterSpacing: 0.5,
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
  final String symbol;
  final double delay;
  final double duration;

  _Star({
    required this.x,
    required this.y,
    required this.size,
    required this.symbol,
    required this.delay,
    required this.duration,
  });
}