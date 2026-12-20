// lib/widgets/chat/typing_indicator.dart

import 'package:flutter/material.dart';
import '../../core/app_strings.dart';

class TypingIndicator extends StatefulWidget {
  final String userName;
  final double size;
  final Color? color;
  final bool showName;

  const TypingIndicator({
    super.key,
    required this.userName,
    this.size = 8,
    this.color,
    this.showName = true,
  });

  @override
  State<TypingIndicator> createState() => _TypingIndicatorState();
}

class _TypingIndicatorState extends State<TypingIndicator>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..repeat();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final dotColor = widget.color ?? cs.primary;

    return AnimatedBuilder(
      animation: _ctrl,
      builder: (_, __) => Row(
        textDirection: Directionality.of(context),
        mainAxisSize: MainAxisSize.min,
        children: [
          if (widget.showName && widget.userName.isNotEmpty) ...[
            Flexible(
              child: Text(
                AppStrings.t(
                  '${widget.userName} يكتب',
                  '${widget.userName} is typing',
                  '${widget.userName} écrit',
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 12,
                  color: dotColor,
                  fontWeight: FontWeight.w700,
                  fontStyle: FontStyle.italic,
                ),
              ),
            ),
            const SizedBox(width: 6),
          ],
          ...List.generate(3, (i) {
            // إزاحة كل نقطة بـ 0.18 (بدل 0.2) → أنعم
            final phase = (_ctrl.value + i * 0.18) % 1.0;
            // دورة ناعمة: 0.35 → 1.0 → 0.35
            final rawOpacity = phase < 0.5
                ? 0.35 + phase * 1.30
                : 0.35 + (1 - phase) * 1.30;
            final opacity = rawOpacity.clamp(0.35, 1.0);

            // حجم متغيّر خفيف (لإضافة حياة)
            final scale = 0.85 + opacity * 0.20;

            return Padding(
              padding: const EdgeInsets.symmetric(horizontal: 1.5),
              child: Transform.scale(
                scale: scale,
                child: Container(
                  width: widget.size,
                  height: widget.size,
                  decoration: BoxDecoration(
                    color: dotColor.withValues(alpha: opacity),
                    shape: BoxShape.circle,
                  ),
                ),
              ),
            );
          }),
        ],
      ),
    );
  }
}
