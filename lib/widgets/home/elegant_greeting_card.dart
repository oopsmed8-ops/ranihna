import 'dart:async';
import 'dart:math' as math;
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../../theme/app_radius.dart';
import '../../screens/admin_screen.dart';
import '../../core/app_strings.dart';
import '../../core/app_locale.dart';

import 'package:test_flutter/widgets/common/safe_row.dart';
class ElegantGreetingCard extends StatefulWidget {
  final String name;
  final String? avatarUrl;
  final bool isVerified;
  final bool isAdmin;
  final VoidCallback onProfileTap;
  final VoidCallback onImageTap;
  final VoidCallback onVideoTap;
  final VoidCallback onPostTap;

  const ElegantGreetingCard({
    super.key,
    required this.name,
    this.avatarUrl,
    this.isVerified = false,
    this.isAdmin = false,
    required this.onProfileTap,
    required this.onImageTap,
    required this.onVideoTap,
    required this.onPostTap,
  });

  @override
  State<ElegantGreetingCard> createState() => _ElegantGreetingCardState();
}

class _ElegantGreetingCardState extends State<ElegantGreetingCard>
    with TickerProviderStateMixin {
  late AnimationController _paletteCtrl;
  late AnimationController _starsCtrl;
  late AnimationController _adminBadgeCtrl;
  Timer? _greetingTimer;
  late String _greeting;
  late List<_Star> _stars;
  late _DayPhase _phase;

  static const double _cardHeight = 200;

  static const Map<_DayPhase, List<List<Color>>> _palettes = {
    _DayPhase.morning: [
      [Color(0xFFB85C38), Color(0xFFD68B5C), Color(0xFF7A9BB8)],
      [Color(0xFFC06A42), Color(0xFFDDA06A), Color(0xFF85A6C2)],
      [Color(0xFFAB5533), Color(0xFFCF7E50), Color(0xFF6D8FAC)],
    ],
    _DayPhase.afternoon: [
      [Color(0xFF3A7BC8), Color(0xFF5FA3DD), Color(0xFF8FC4E8)],
      [Color(0xFF4285D0), Color(0xFF6AAEE0), Color(0xFF9DCCEB)],
      [Color(0xFF3572BC), Color(0xFF5A9CD6), Color(0xFF87BCE3)],
    ],
    _DayPhase.evening: [
      [Color(0xFF7B3F8F), Color(0xFFB8547E), Color(0xFFE08B5F)],
      [Color(0xFF854594), Color(0xFFC25B85), Color(0xFFE89665)],
      [Color(0xFF703A85), Color(0xFFAF4F77), Color(0xFFDA8157)],
    ],
    _DayPhase.night: [
      [Color(0xFF0F1729), Color(0xFF1A2440), Color(0xFF243356)],
      [Color(0xFF141232), Color(0xFF1F1A46), Color(0xFF2A2855)],
      [Color(0xFF0F1E29), Color(0xFF1A2D40), Color(0xFF244156)],
    ],
  };

  static const Map<_DayPhase, String> _backgroundImages = {
    _DayPhase.morning: 'assets/images/backgrounds/morning.jpg',
    _DayPhase.afternoon: 'assets/images/backgrounds/afternoon.jpg',
    _DayPhase.evening: 'assets/images/backgrounds/evening.jpg',
    _DayPhase.night: 'assets/images/backgrounds/night.jpg',
  };

  @override
  void initState() {
    super.initState();
    _phase = _computePhase();
    _greeting = _computeGreeting();
    _stars = _generateStars(18);

    _paletteCtrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 30),
    )..repeat();

    _starsCtrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 3),
    )..repeat();

    _adminBadgeCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2500),
    )..repeat(reverse: true);

    _greetingTimer = Timer.periodic(const Duration(minutes: 15), (_) {
      if (!mounted) return;
      final newPhase = _computePhase();
      final newGreeting = _computeGreeting();
      if (newPhase != _phase || newGreeting != _greeting) {
        setState(() {
          _phase = newPhase;
          _greeting = newGreeting;
        });
      }
    });
  }

  @override
  void dispose() {
    _paletteCtrl.dispose();
    _starsCtrl.dispose();
    _adminBadgeCtrl.dispose();
    _greetingTimer?.cancel();
    super.dispose();
  }

  _DayPhase _computePhase() {
    final h = DateTime.now().hour;
    if (h >= 5 && h < 12) return _DayPhase.morning;
    if (h >= 12 && h < 17) return _DayPhase.afternoon;
    if (h >= 17 && h < 21) return _DayPhase.evening;
    return _DayPhase.night;
  }

  String _computeGreeting() {
    switch (_phase) {
      case _DayPhase.morning:
        return AppStrings.goodMorning;
      case _DayPhase.afternoon:
        return AppStrings.goodEvening;
      case _DayPhase.evening:
        return AppStrings.goodEveningWarm;
      case _DayPhase.night:
        return AppStrings.goodNight;
    }
  }

  String get _dateLabel {
    final now = DateTime.now();
    const arDays = [
      'الاثنين',
      'الثلاثاء',
      'الأربعاء',
      'الخميس',
      'الجمعة',
      'السبت',
      'الأحد',
    ];
    const enDays = [
      'Monday',
      'Tuesday',
      'Wednesday',
      'Thursday',
      'Friday',
      'Saturday',
      'Sunday',
    ];
    const frDays = [
      'Lundi',
      'Mardi',
      'Mercredi',
      'Jeudi',
      'Vendredi',
      'Samedi',
      'Dimanche',
    ];
    const arMonths = [
      'جانفي',
      'فيفري',
      'مارس',
      'أفريل',
      'ماي',
      'جوان',
      'جويلية',
      'أوت',
      'سبتمبر',
      'أكتوبر',
      'نوفمبر',
      'ديسمبر',
    ];
    const enMonths = [
      'January',
      'February',
      'March',
      'April',
      'May',
      'June',
      'July',
      'August',
      'September',
      'October',
      'November',
      'December',
    ];
    const frMonths = [
      'janvier',
      'février',
      'mars',
      'avril',
      'mai',
      'juin',
      'juillet',
      'août',
      'septembre',
      'octobre',
      'novembre',
      'décembre',
    ];
    final code = AppLocaleController.instance.languageCode;
    final days = code == 'en'
        ? enDays
        : code == 'fr'
        ? frDays
        : arDays;
    final months = code == 'en'
        ? enMonths
        : code == 'fr'
        ? frMonths
        : arMonths;
    return '${days[now.weekday - 1]} ${now.day} ${months[now.month - 1]}';
  }

  String get _firstName {
    final n = widget.name.trim();
    if (n.isEmpty) return AppStrings.friend;
    return n.split(' ').first;
  }

  List<Color> _currentColors() {
    final palettes = _palettes[_phase]!;
    final t = _paletteCtrl.value * palettes.length;
    final i1 = t.floor() % palettes.length;
    final i2 = (i1 + 1) % palettes.length;
    final blend = t - t.floor();

    return List.generate(
      3,
      (i) => Color.lerp(palettes[i1][i], palettes[i2][i], blend)!,
    );
  }

  List<_Star> _generateStars(int count) {
    final rnd = math.Random(42);
    return List.generate(count, (i) {
      return _Star(
        x: rnd.nextDouble(),
        y: rnd.nextDouble(),
        size: 0.8 + rnd.nextDouble() * 1.0,
        delay: rnd.nextDouble(),
        baseOpacity: 0.15 + rnd.nextDouble() * 0.35,
        hasCross: rnd.nextDouble() > 0.6,
      );
    });
  }

  Color get _accentColor {
    switch (_phase) {
      case _DayPhase.morning:
        return const Color(0xFFF4C38C);
      case _DayPhase.afternoon:
        return const Color(0xFFE8F4FB);
      case _DayPhase.evening:
        return const Color(0xFFF4B8C8);
      case _DayPhase.night:
        return const Color(0xFF8FB8E8);
    }
  }

  Color get _textColor => Colors.white;

  String get _greetingEmoji {
    switch (_phase) {
      case _DayPhase.morning:
        return '☀️';
      case _DayPhase.afternoon:
        return '🌤️';
      case _DayPhase.evening:
        return '🌇';
      case _DayPhase.night:
        return '🌙';
    }
  }

  bool get _showStars =>
      _phase == _DayPhase.night || _phase == _DayPhase.evening;

  void _openAdminScreen() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const AdminScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: Listenable.merge([_paletteCtrl, _starsCtrl, _adminBadgeCtrl]),
      builder: (_, __) {
        final colors = _currentColors();

        return Container(
          margin: const EdgeInsets.symmetric(horizontal: 16),
          height: _cardHeight,
          width: double.infinity,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: colors,
              stops: const [0.0, 0.6, 1.0],
            ),
            borderRadius: BorderRadius.circular(AppRadius.xxl),
            boxShadow: [
              BoxShadow(
                color: colors[0].withValues(alpha: 0.35),
                blurRadius: 24,
                offset: const Offset(0, 12),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(AppRadius.xxl),
            child: Stack(
              fit: StackFit.expand,
              children: [
                // ① صورة الخلفية
                Image.asset(
                  _backgroundImages[_phase]!,
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) => const SizedBox.shrink(),
                ),

                // ② طبقة تظليل
                DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Colors.black.withValues(alpha: 0.15),
                        Colors.black.withValues(alpha: 0.35),
                        Colors.black.withValues(alpha: 0.65),
                      ],
                      stops: const [0.0, 0.5, 1.0],
                    ),
                  ),
                ),

                // ③ النجوم
                if (_showStars)
                  Positioned.fill(
                    child: CustomPaint(
                      painter: _StarsPainter(
                        stars: _stars,
                        progress: _starsCtrl.value,
                        isEvening: _phase == _DayPhase.evening,
                      ),
                    ),
                  ),

                // ④ الخط السفلي
                Positioned(
                  bottom: 0,
                  left: 0,
                  right: 0,
                  child: Container(
                    height: 3,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          _accentColor,
                          _accentColor.withValues(alpha: 0.6),
                          Colors.white.withValues(alpha: 0.4),
                        ],
                        stops: const [0.0, 0.5, 1.0],
                      ),
                    ),
                  ),
                ),

                // ⑤ المحتوى
                Material(
                  color: Colors.transparent,
                  child: InkWell(
                    onTap: widget.onPostTap,
                    splashColor: _accentColor.withValues(alpha: 0.1),
                    highlightColor: _accentColor.withValues(alpha: 0.05),
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(20, 18, 20, 20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          _topRow(colors),
                          _middleRow(),
                          _actionsRow(),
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

  Widget _topRow(List<Color> colors) {
    final hasAvatar = widget.avatarUrl != null && widget.avatarUrl!.isNotEmpty;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          child: Material(
            color: Colors.transparent,
            borderRadius: BorderRadius.circular(AppRadius.md),
            child: InkWell(
              borderRadius: BorderRadius.circular(AppRadius.md),
              onTap: widget.onProfileTap,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
                child: Row(
                  children: [
                    Stack(
                      children: [
                        Container(
                          width: 52,
                          height: 52,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: _accentColor.withValues(alpha: 0.75),
                              width: 2,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: _accentColor.withValues(alpha: 0.3),
                                blurRadius: 14,
                                spreadRadius: 1,
                              ),
                            ],
                          ),
                          child: ClipOval(
                            child: hasAvatar
                                ? CachedNetworkImage(
                                    imageUrl: widget.avatarUrl!,
                                    fit: BoxFit.cover,
                                    placeholder: (_, __) => _avatarFallback(),
                                    errorWidget: (_, __, ___) =>
                                        _avatarFallback(),
                                  )
                                : _avatarFallback(),
                          ),
                        ),
                        if (widget.isVerified)
                          Positioned(
                            bottom: 0,
                            right: 0,
                            child: Container(
                              padding: const EdgeInsets.all(2),
                              decoration: BoxDecoration(
                                color: colors[0],
                                shape: BoxShape.circle,
                              ),
                              child: Icon(
                                Icons.verified_rounded,
                                color: _accentColor,
                                size: 13,
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Row(
                            children: [
                              Text(
                                '$_greetingEmoji $_greeting',
                                style: TextStyle(
                                  color: _accentColor,
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: 0.3,
                                  shadows: const [
                                    Shadow(
                                      color: Colors.black54,
                                      blurRadius: 6,
                                      offset: Offset(0, 1),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 5),
                              Container(
                                width: 3,
                                height: 3,
                                decoration: BoxDecoration(
                                  color: _accentColor.withValues(alpha: 0.7),
                                  shape: BoxShape.circle,
                                ),
                              ),
                              const SizedBox(width: 5),
                              Flexible(
                                child: Text(
                                  _dateLabel,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color: _textColor.withValues(alpha: 0.7),
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w500,
                                    shadows: const [
                                      Shadow(
                                        color: Colors.black54,
                                        blurRadius: 4,
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Text(
                            _firstName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: _textColor,
                              fontSize: 20,
                              fontWeight: FontWeight.w800,
                              letterSpacing: -0.3,
                              height: 1.1,
                              shadows: const [
                                Shadow(
                                  color: Colors.black87,
                                  blurRadius: 8,
                                  offset: Offset(0, 2),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),

        if (widget.isAdmin) _adminBadge(),
      ],
    );
  }

  Widget _adminBadge() {
    const goldColor = Color(0xFFE8C878);
    final pulse = 0.85 + (_adminBadgeCtrl.value * 0.15);

    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(999),
      child: InkWell(
        borderRadius: BorderRadius.circular(999),
        onTap: _openAdminScreen,
        splashColor: goldColor.withValues(alpha: 0.25),
        highlightColor: goldColor.withValues(alpha: 0.1),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(999),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: const Color(0xFFD4A73C).withValues(alpha: 0.22),
                borderRadius: BorderRadius.circular(999),
                border: Border.all(
                  color: goldColor.withValues(alpha: 0.55),
                  width: 1,
                ),
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    Colors.white.withValues(alpha: 0.28),
                    Colors.white.withValues(alpha: 0.02),
                    goldColor.withValues(alpha: 0.12),
                  ],
                  stops: const [0.0, 0.55, 1.0],
                ),
                boxShadow: [
                  BoxShadow(
                    color: goldColor.withValues(alpha: 0.35 * pulse),
                    blurRadius: 8 * pulse,
                    spreadRadius: 0.5,
                  ),
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.12),
                    blurRadius: 4,
                    offset: const Offset(0, 1),
                  ),
                ],
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.workspace_premium_rounded,
                    color: Colors.white,
                    size: 12,
                    shadows: const [
                      Shadow(color: Colors.black38, blurRadius: 3),
                    ],
                  ),
                  const SizedBox(width: 4),
                  Flexible(child: Text(
                    AppStrings.t('مدير', 'Admin', 'Admin'), maxLines: 1, overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.4,
                      shadows: [Shadow(color: Colors.black38, blurRadius: 3)],
                    ),
                  )),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _middleRow() {
    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(AppRadius.md),
      child: InkWell(
        borderRadius: BorderRadius.circular(AppRadius.md),
        onTap: widget.onPostTap,
        child: Container(
          height: 38,
          padding: const EdgeInsets.symmetric(horizontal: 14),
          decoration: BoxDecoration(
            color: Colors.black.withValues(alpha: 0.25),
            borderRadius: BorderRadius.circular(AppRadius.md),
            border: Border.all(color: Colors.white.withValues(alpha: 0.2)),
          ),
          child: Row(
            children: [
              Icon(Icons.edit_rounded, size: 14, color: _accentColor),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  AppStrings.thinkingPrompt(_firstName),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12,
                    color: _textColor.withValues(alpha: 0.85),
                    fontWeight: FontWeight.w500,
                    shadows: const [
                      Shadow(color: Colors.black54, blurRadius: 4),
                    ],
                  ),
                ),
              ),
              Icon(
                Icons.arrow_forward_ios_rounded,
                size: 11,
                color: _accentColor,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _actionsRow() {
    return Row(
      children: [
        Expanded(
          child: _actionBtn(
            icon: Icons.photo_library_rounded,
            label: AppStrings.photo,
            onTap: widget.onImageTap,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _actionBtn(
            icon: Icons.videocam_rounded,
            label: AppStrings.video,
            onTap: widget.onVideoTap,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _actionBtn(
            icon: Icons.edit_note_rounded,
            label: AppStrings.post,
            onTap: widget.onPostTap,
          ),
        ),
      ],
    );
  }

  Widget _actionBtn({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(AppRadius.md),
      child: InkWell(
        borderRadius: BorderRadius.circular(AppRadius.md),
        onTap: onTap,
        child: Container(
          height: 36,
          decoration: BoxDecoration(
            color: Colors.black.withValues(alpha: 0.25),
            borderRadius: BorderRadius.circular(AppRadius.md),
            border: Border.all(color: Colors.white.withValues(alpha: 0.2)),
          ),
          child: SafeRow(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 14, color: _textColor),
              const SizedBox(width: 5),
              Text(
                label,
                style: TextStyle(
                  color: _textColor,
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.2,
                  shadows: const [Shadow(color: Colors.black54, blurRadius: 4)],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _avatarFallback() {
    return Container(
      color: const Color(0xFF243356),
      alignment: Alignment.center,
      child: Text(
        widget.name.isNotEmpty ? widget.name[0].toUpperCase() : '?',
        style: const TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.w800,
          fontSize: 20,
        ),
      ),
    );
  }
}

enum _DayPhase { morning, afternoon, evening, night }

class _Star {
  final double x;
  final double y;
  final double size;
  final double delay;
  final double baseOpacity;
  final bool hasCross;

  const _Star({
    required this.x,
    required this.y,
    required this.size,
    required this.delay,
    required this.baseOpacity,
    required this.hasCross,
  });
}

class _StarsPainter extends CustomPainter {
  final List<_Star> stars;
  final double progress;
  final bool isEvening;

  _StarsPainter({
    required this.stars,
    required this.progress,
    this.isEvening = false,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final effectiveStars = isEvening
        ? stars.take((stars.length * 0.5).round()).toList()
        : stars;

    final starColor = isEvening ? const Color(0xFFFFE0B2) : Colors.white;

    for (final star in effectiveStars) {
      final t = (progress + star.delay) % 1.0;
      final twinkle = (math.sin(t * 2 * math.pi) + 1) / 2;
      final bodyOpacity = star.baseOpacity;
      final glowPulse = twinkle * twinkle;

      final center = Offset(star.x * size.width, star.y * size.height);

      final glowPaint = Paint()
        ..color = starColor.withValues(alpha: bodyOpacity * 0.1)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2);
      canvas.drawCircle(center, star.size * 1.5, glowPaint);

      final starPaint = Paint()
        ..color = starColor.withValues(alpha: bodyOpacity * 0.7)
        ..style = PaintingStyle.fill;
      canvas.drawCircle(center, star.size, starPaint);

      if (star.hasCross && glowPulse > 0.5) {
        final intensity = (glowPulse - 0.5) * 2;
        final crossOpacity = intensity * bodyOpacity * 1.8;

        final crossPaint = Paint()
          ..color = starColor.withValues(alpha: crossOpacity)
          ..strokeWidth = 0.9
          ..strokeCap = StrokeCap.round;

        final crossLen = star.size * 4.5;
        canvas.drawLine(
          Offset(center.dx - crossLen, center.dy),
          Offset(center.dx + crossLen, center.dy),
          crossPaint,
        );
        canvas.drawLine(
          Offset(center.dx, center.dy - crossLen),
          Offset(center.dx, center.dy + crossLen),
          crossPaint,
        );

        final centerPaint = Paint()
          ..color = starColor.withValues(alpha: intensity * 0.9)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4);
        canvas.drawCircle(center, star.size * 2.2, centerPaint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _StarsPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.isEvening != isEvening;
  }
}
