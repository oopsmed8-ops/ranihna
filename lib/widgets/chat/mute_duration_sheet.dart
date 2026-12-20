// lib/widgets/chat/mute_duration_sheet.dart

import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../core/app_strings.dart';
import '../../theme/app_radius.dart';

import 'package:test_flutter/widgets/common/safe_row.dart';
enum MuteChoiceType { forever, unmute, temporary }

class MuteChoice {
  final MuteChoiceType type;
  final int? seconds;
  const MuteChoice({required this.type, this.seconds});
}

class MuteDurationSheet extends StatefulWidget {
  final bool isCurrentlyMuted;
  final String? mutedUntil;

  const MuteDurationSheet({
    super.key,
    this.isCurrentlyMuted = false,
    this.mutedUntil,
  });

  static Future<MuteChoice?> show(
    BuildContext context, {
    bool isCurrentlyMuted = false,
    String? mutedUntil,
  }) {
    return showModalBottomSheet<MuteChoice>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (_) => MuteDurationSheet(
        isCurrentlyMuted: isCurrentlyMuted,
        mutedUntil: mutedUntil,
      ),
    );
  }

  @override
  State<MuteDurationSheet> createState() => _MuteDurationSheetState();
}

class _MuteDurationSheetState extends State<MuteDurationSheet> {
  Timer? _ticker;
  Duration _remaining = Duration.zero;

  // ============================================================
  ColorScheme get _cs => Theme.of(context).colorScheme;

  // ============================================================
  @override
  void initState() {
    super.initState();
    _computeRemaining();
    if (widget.isCurrentlyMuted &&
        widget.mutedUntil != null &&
        widget.mutedUntil!.isNotEmpty) {
      _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
        if (!mounted) return;
        setState(_computeRemaining);
      });
    }
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  void _computeRemaining() {
    if (widget.mutedUntil == null || widget.mutedUntil!.isEmpty) {
      _remaining = Duration.zero;
      return;
    }
    try {
      final dt = DateTime.parse(widget.mutedUntil!.replaceFirst(' ', 'T'));
      final diff = dt.difference(DateTime.now());
      _remaining = diff.isNegative ? Duration.zero : diff;
    } catch (_) {
      _remaining = Duration.zero;
    }
  }

  // ============================================================
  @override
  Widget build(BuildContext context) {
    final cs = _cs;
    final hasTimer =
        widget.mutedUntil != null &&
        widget.mutedUntil!.isNotEmpty &&
        _remaining > Duration.zero;

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12),
      decoration: BoxDecoration(
        color: cs.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _handle(cs),
            _header(context),

            if (widget.isCurrentlyMuted) _statusCard(context, hasTimer),

            const SizedBox(height: 4),
            _divider(cs),

            // ═══ مجموعة مؤقت ═══
            _groupLabel(
              context,
              AppStrings.t('مؤقت', 'Temporary', 'Temporaire'),
              Icons.timer_outlined,
            ),
            _option(
              context,
              icon: Icons.schedule_rounded,
              label: AppStrings.t('8 ساعات', '8 hours', '8 heures'),
              color: cs.tertiary,
              seconds: 28800,
            ),
            _option(
              context,
              icon: Icons.nightlight_round,
              label: AppStrings.t('يوم واحد', '1 day', '1 jour'),
              color: cs.primary,
              seconds: 86400,
            ),
            _option(
              context,
              icon: Icons.calendar_today_rounded,
              label: AppStrings.t('أسبوع', '1 week', '1 semaine'),
              color: const Color(0xFF45B7D1),
              seconds: 604800,
            ),
            _option(
              context,
              icon: Icons.calendar_month_rounded,
              label: AppStrings.t('شهر', '1 month', '1 mois'),
              color: const Color(0xFFBA68C8),
              seconds: 2592000,
            ),

            const SizedBox(height: 8),
            _divider(cs),

            // ═══ مجموعة دائم ═══
            _groupLabel(
              context,
              AppStrings.t('دائم', 'Permanent', 'Permanent'),
              Icons.volume_off_rounded,
            ),
            _option(
              context,
              icon: Icons.volume_off_rounded,
              label: AppStrings.t(
                'كتم دائماً',
                'Mute forever',
                'Muet pour toujours',
              ),
              subtitle: AppStrings.t(
                'حتى تقوم بإلغاء الكتم يدوياً',
                'Until you manually unmute',
                'Jusqu\'à ce que vous désactiviez',
              ),
              color: cs.onSurfaceVariant,
              isForever: true,
            ),

            if (widget.isCurrentlyMuted) ...[
              const SizedBox(height: 8),
              _divider(cs),
              const SizedBox(height: 4),
              _option(
                context,
                icon: Icons.notifications_active_rounded,
                label: AppStrings.t('إلغاء الكتم', 'Unmute', 'Réactiver'),
                subtitle: AppStrings.t(
                  'استقبال الإشعارات مجدداً',
                  'Receive notifications again',
                  'Recevoir les notifications',
                ),
                color: cs.primary,
                isUnmute: true,
              ),
            ],
          ],
        ),
      ),
    );
  }

  // ============================================================
  Widget _handle(ColorScheme cs) => Container(
    width: 44,
    height: 4,
    margin: const EdgeInsets.only(bottom: 14),
    decoration: BoxDecoration(
      color: cs.outlineVariant,
      borderRadius: BorderRadius.circular(2),
    ),
  );

  Widget _divider(ColorScheme cs) =>
      Divider(height: 1, color: cs.outlineVariant.withValues(alpha: .5));

  // ============================================================
  Widget _header(BuildContext context) {
    final cs = _cs;
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: cs.tertiary.withValues(alpha: .12),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              Icons.notifications_off_rounded,
              color: cs.tertiary,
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
                  AppStrings.t('كتم الإشعارات', 'Mute notifications', 'Muet'),
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w900,
                    color: cs.onSurface,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  AppStrings.t(
                    'لن تصلك تنبيهات من هذه المحادثة',
                    'You won\'t receive alerts from this chat',
                    'Aucune alerte de cette discussion',
                  ),
                  style: TextStyle(fontSize: 11.5, color: cs.onSurfaceVariant),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ============================================================
  Widget _statusCard(BuildContext context, bool hasTimer) {
    final cs = _cs;
    final label = hasTimer
        ? AppStrings.t('الوقت المتبقي', 'Time remaining', 'Temps restant')
        : (widget.mutedUntil == null || widget.mutedUntil!.isEmpty
              ? AppStrings.t(
                  'مكتوم دائماً',
                  'Muted forever',
                  'Muet pour toujours',
                )
              : AppStrings.t('انتهى الكتم', 'Mute expired', 'Muet expiré'));

    return Container(
      margin: const EdgeInsets.fromLTRB(20, 0, 20, 12),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: cs.tertiary.withValues(alpha: .08),
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: cs.tertiary.withValues(alpha: .25)),
      ),
      child: Row(
        children: [
          Icon(
            hasTimer ? Icons.timer_outlined : Icons.volume_off_rounded,
            color: cs.tertiary,
            size: 20,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: cs.onSurfaceVariant,
                  ),
                ),
                if (hasTimer) ...[
                  const SizedBox(height: 2),
                  Text(
                    _formatDuration(_remaining),
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w900,
                      color: cs.tertiary,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ============================================================
  Widget _groupLabel(BuildContext context, String text, IconData icon) {
    final cs = _cs;
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 6),
      child: SafeRow(
        children: [
          Icon(icon, size: 14, color: cs.onSurfaceVariant),
          const SizedBox(width: 6),
          Text(
            text,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w800,
              color: cs.onSurfaceVariant,
              letterSpacing: 0.5,
            ),
          ),
        ],
      ),
    );
  }

  // ============================================================
  Widget _option(
    BuildContext context, {
    required IconData icon,
    required String label,
    required Color color,
    String? subtitle,
    int? seconds,
    bool isForever = false,
    bool isUnmute = false,
  }) {
    final cs = _cs;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () {
          HapticFeedback.selectionClick();
          if (isForever) {
            Navigator.pop(
              context,
              const MuteChoice(type: MuteChoiceType.forever),
            );
          } else if (isUnmute) {
            Navigator.pop(
              context,
              const MuteChoice(type: MuteChoiceType.unmute),
            );
          } else if (seconds != null) {
            Navigator.pop(
              context,
              MuteChoice(type: MuteChoiceType.temporary, seconds: seconds),
            );
          }
        },
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: .12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: color, size: 20),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      label,
                      style: TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w700,
                        color: cs.onSurface,
                      ),
                    ),
                    if (subtitle != null) ...[
                      const SizedBox(height: 2),
                      Text(
                        subtitle,
                        style: TextStyle(
                          fontSize: 11.5,
                          color: cs.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              Icon(
                Icons.chevron_left_rounded,
                size: 18,
                color: cs.onSurfaceVariant.withValues(alpha: .5),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ============================================================
  static String _formatDuration(Duration d) {
    final h = d.inHours;
    final m = d.inMinutes % 60;
    final s = d.inSeconds % 60;
    if (h > 0) {
      return '${h.toString().padLeft(2, '0')}:'
          '${m.toString().padLeft(2, '0')}:'
          '${s.toString().padLeft(2, '0')}';
    }
    return '${m.toString().padLeft(2, '0')}:'
        '${s.toString().padLeft(2, '0')}';
  }
}
