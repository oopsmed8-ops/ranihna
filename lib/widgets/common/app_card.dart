import 'package:flutter/material.dart';
import '../../theme/app_radius.dart';

class AppCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry? padding;
  final VoidCallback? onTap;
  final Color? color;
  final double? radius;
  final bool elevated;
  final bool bordered;
  final Color? borderColor;

  const AppCard({
    super.key,
    required this.child,
    this.padding,
    this.onTap,
    this.color,
    this.radius,
    this.elevated = false,
    this.bordered = true,
    this.borderColor,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final r = radius ?? AppRadius.lg;

    final bgColor = color ?? cs.surface;
    final border =
        borderColor ?? cs.outlineVariant.withValues(alpha: isDark ? .30 : .55);

    final content = Container(
      padding: padding ?? const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(r),
        border: bordered ? Border.all(color: border) : null,
        boxShadow: elevated && !isDark
            ? [
                BoxShadow(
                  color: Colors.black.withValues(alpha: .06),
                  blurRadius: 18,
                  offset: const Offset(0, 6),
                ),
              ]
            : (!isDark
                  ? [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: .03),
                        blurRadius: 10,
                        offset: const Offset(0, 4),
                      ),
                    ]
                  : null),
      ),
      child: child,
    );

    if (onTap == null) return content;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(r),
        onTap: onTap,
        child: content,
      ),
    );
  }
}
