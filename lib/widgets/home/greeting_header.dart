import 'package:flutter/material.dart';
import '../../core/app_strings.dart';
import '../../core/app_locale.dart';
import '../../theme/app_radius.dart';

import 'package:test_flutter/widgets/common/safe_row.dart';
class GreetingHeader extends StatelessWidget {
  final String name;
  final String company;
  final bool isAdmin;
  final bool isVerified;

  const GreetingHeader({
    super.key,
    required this.name,
    required this.company,
    this.isAdmin = false,
    this.isVerified = false,
  });

  // ============================================================
  // Greeting (بدون إيموجي)
  // ============================================================
  String get _greeting {
    final h = DateTime.now().hour;
    if (h >= 5 && h < 12) return AppStrings.goodMorning;
    if (h >= 12 && h < 18) return AppStrings.goodEvening;
    if (h >= 18 && h < 23) return AppStrings.goodEveningWarm;
    return AppStrings.goodNight;
  }

  IconData get _greetingIcon {
    final h = DateTime.now().hour;
    if (h >= 5 && h < 12) return Icons.wb_twilight_rounded;
    if (h >= 12 && h < 18) return Icons.wb_sunny_rounded;
    if (h >= 18 && h < 23) return Icons.nights_stay_rounded;
    return Icons.dark_mode_rounded;
  }

  // ============================================================
  // Date
  // ============================================================
  String get _dateLabel {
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

    final now = DateTime.now();
    return '${days[now.weekday - 1]}، ${now.day} ${months[now.month - 1]}';
  }

  // ============================================================
  // Build
  // ============================================================
  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    // Gradient يتكيف مع الوضع
    final gradientColors = isDark
        ? [const Color(0xFF1A2332), const Color(0xFF0F1620)]
        : [const Color(0xFF1E88E5), const Color(0xFF0D47A1)];

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: AlignmentDirectional.topStart,
          end: AlignmentDirectional.bottomEnd,
          colors: gradientColors,
        ),
        borderRadius: BorderRadius.circular(AppRadius.xl),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ═══════ Row 1: Greeting + Admin Badge ═══════
          Row(
            children: [
              // Greeting Pill
              Flexible(
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 11,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: .16),
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: .15),
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(_greetingIcon, color: Colors.white, size: 13),
                      const SizedBox(width: 5),
                      Flexible(
                        child: Text(
                          _greeting,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              // Admin Badge
              if (isAdmin) ...[
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: isDark
                        ? const Color(0xFFFFB74D)
                        : const Color(0xFFF57C00),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.shield_rounded,
                        color: Colors.white,
                        size: 13,
                      ),
                      const SizedBox(width: 4),
                      Flexible(child: Text(
                        AppStrings.t('مدير', 'Admin', 'Admin'), maxLines: 1, overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                        ),
                      )),
                    ],
                  ),
                ),
              ],
            ],
          ),

          const SizedBox(height: 16),

          // ═══════ Row 2: Name + Verified ═══════
          Row(
            children: [
              Flexible(
                child: Text(
                  name.isEmpty ? AppStrings.user : AppStrings.welcomeUser(name),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 22,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 0.2,
                    height: 1.2,
                  ),
                ),
              ),
              if (isVerified) ...[
                const SizedBox(width: 8),
                Container(
                  width: 22,
                  height: 22,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: .22),
                    shape: BoxShape.circle,
                  ),
                  alignment: Alignment.center,
                  child: Icon(
                    Icons.verified_rounded,
                    color: isDark ? cs.primary : Colors.white,
                    size: 16,
                  ),
                ),
              ],
            ],
          ),

          const SizedBox(height: 8),

          // ═══════ Row 3: Company + Date ═══════
          SafeRow(
            children: [
              if (company.isNotEmpty) ...[
                Icon(
                  Icons.business_rounded,
                  color: Colors.white.withValues(alpha: .75),
                  size: 13,
                ),
                const SizedBox(width: 5),
                Flexible(
                  child: Text(
                    company,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: .85),
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Container(
                  width: 1,
                  height: 12,
                  color: Colors.white.withValues(alpha: .25),
                ),
                const SizedBox(width: 12),
              ],
              Icon(
                Icons.calendar_today_rounded,
                color: Colors.white.withValues(alpha: .75),
                size: 12,
              ),
              const SizedBox(width: 5),
              Text(
                _dateLabel,
                style: TextStyle(
                  color: Colors.white.withValues(alpha: .85),
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
