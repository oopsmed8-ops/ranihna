import 'package:flutter/material.dart';
import '../models/onboarding_model.dart';

class OnboardingPageItem extends StatelessWidget {
  final OnboardingModel data;

  const OnboardingPageItem({super.key, required this.data});

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Stack(
      fit: StackFit.expand,
      children: [
        // ═══════ الخلفية ═══════
        Image.asset(
          data.image,
          fit: BoxFit.cover,
          errorBuilder: (_, __, ___) => Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  data.accentColor,
                  Color.lerp(data.accentColor, Colors.black, .35)!,
                ],
              ),
            ),
          ),
        ),

        // ═══════ تدرّج لوني عميق ═══════
        Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                Colors.black.withValues(alpha: 0.15),
                Colors.black.withValues(alpha: 0.35),
                Colors.black.withValues(alpha: 0.65),
                Color.lerp(
                  data.accentColor,
                  Colors.black,
                  isDark ? 0.30 : 0.10,
                )!.withValues(alpha: 0.92),
              ],
              stops: const [0.0, 0.35, 0.65, 1.0],
            ),
          ),
        ),

        // ═══════ تدرّج إضافي علوي للوضوح ═══════
        Positioned.fill(
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: RadialGradient(
                center: Alignment(0, -0.85),
                radius: 1.2,
                colors: [
                  data.accentColor.withValues(alpha: 0.30),
                  Colors.transparent,
                ],
                stops: const [0.0, 1.0],
              ),
            ),
          ),
        ),

        // ═══════ المحتوى ═══════
        SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 26, vertical: 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                const Spacer(flex: 3),

                // ─── الأيقونة ───
                _buildIconCircle(),

                const SizedBox(height: 28),

                // ─── العنوان ───
                _buildTitle(),

                const SizedBox(height: 18),

                // ─── خط زخرفي ───
                _buildDivider(),

                const SizedBox(height: 18),

                // ─── الوصف ───
                Padding(
                  padding: EdgeInsets.symmetric(horizontal: size.width * 0.05),
                  child: Text(
                    data.description,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.95),
                      fontSize: 15.5,
                      height: 1.7,
                      fontWeight: FontWeight.w500,
                      letterSpacing: 0.2,
                      shadows: const [
                        Shadow(
                          color: Colors.black45,
                          blurRadius: 10,
                          offset: Offset(0, 2),
                        ),
                      ],
                    ),
                  ),
                ),

                const Spacer(flex: 4),
              ],
            ),
          ),
        ),
      ],
    );
  }

  // ============================================================
  // أيقونة دائرية مع هالة
  // ============================================================
  Widget _buildIconCircle() {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.25),
          width: 1,
        ),
      ),
      child: Container(
        padding: const EdgeInsets.all(22),
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: Colors.white.withValues(alpha: 0.18),
          border: Border.all(
            color: Colors.white.withValues(alpha: 0.55),
            width: 1.8,
          ),
          boxShadow: [
            BoxShadow(
              color: data.accentColor.withValues(alpha: 0.55),
              blurRadius: 32,
              spreadRadius: 4,
            ),
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.25),
              blurRadius: 20,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Icon(
          data.icon,
          color: Colors.white,
          size: 48,
          shadows: const [
            Shadow(color: Colors.black45, blurRadius: 10, offset: Offset(0, 2)),
          ],
        ),
      ),
    );
  }

  // ============================================================
  // العنوان
  // ============================================================
  Widget _buildTitle() {
    return Text(
      data.title,
      textAlign: TextAlign.center,
      style: const TextStyle(
        color: Colors.white,
        fontSize: 28,
        fontWeight: FontWeight.w900,
        height: 1.25,
        letterSpacing: 0.3,
        shadows: [
          Shadow(color: Colors.black54, blurRadius: 12, offset: Offset(0, 3)),
          Shadow(color: Colors.black26, blurRadius: 24),
        ],
      ),
    );
  }

  // ============================================================
  // خط زخرفي بثلاث نقاط
  // ============================================================
  Widget _buildDivider() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        _dot(size: 4, alpha: 0.4),
        const SizedBox(width: 6),
        _dot(size: 6, alpha: 0.7),
        const SizedBox(width: 6),
        _dot(size: 8, alpha: 1.0),
        const SizedBox(width: 6),
        _dot(size: 6, alpha: 0.7),
        const SizedBox(width: 6),
        _dot(size: 4, alpha: 0.4),
      ],
    );
  }

  Widget _dot({required double size, required double alpha}) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: Colors.white.withValues(alpha: alpha),
        boxShadow: [
          BoxShadow(
            color: Colors.white.withValues(alpha: alpha * 0.5),
            blurRadius: 6,
          ),
        ],
      ),
    );
  }
}
