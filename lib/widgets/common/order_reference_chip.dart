// lib/widgets/common/order_reference_chip.dart

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/app_strings.dart';

/// شريحة عرض معرّف الطلب (order_code)
///
/// - آمنة ضد overflow
/// - تدعم Dark Mode + Light Mode
/// - تدعم الترجمة
/// - قابلة للنسخ بضغطة
/// - 3 مقاسات: mini / compact / normal
class OrderReferenceChip extends StatelessWidget {
  final String reference;
  final Color? color;
  final bool copyable;
  final bool compact;
  final bool mini;
  final IconData icon;

  const OrderReferenceChip({
    super.key,
    required this.reference,
    this.color,
    this.copyable = true,
    this.compact = false,
    this.mini = false,
    this.icon = Icons.qr_code_rounded,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final chipColor = color ?? cs.primary;
    final display = reference.isEmpty ? '—' : reference;

    final double fontSize = mini ? 9.5 : (compact ? 10.5 : 11.5);
    final double iconSize = mini ? 10 : (compact ? 11 : 13);
    final EdgeInsets padding = mini
        ? const EdgeInsets.symmetric(horizontal: 6, vertical: 2)
        : (compact
              ? const EdgeInsets.symmetric(horizontal: 8, vertical: 3)
              : const EdgeInsets.symmetric(horizontal: 10, vertical: 5));

    return Material(
      color: chipColor.withValues(alpha: 0.10),
      borderRadius: BorderRadius.circular(999),
      child: InkWell(
        borderRadius: BorderRadius.circular(999),
        onTap: copyable && reference.isNotEmpty
            ? () => _copy(context, display)
            : null,
        child: Container(
          padding: padding,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(999),
            border: Border.all(
              color: chipColor.withValues(alpha: 0.28),
              width: 1,
            ),
          ),
          child: ClipRect(
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, size: iconSize, color: chipColor),
                SizedBox(width: mini ? 3 : 5),
                Flexible(
                  child: Text(
                    display,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    softWrap: false,
                    style: TextStyle(
                      color: chipColor,
                      fontSize: fontSize,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.4,
                      height: 1.1,
                    ),
                  ),
                ),
                if (copyable && reference.isNotEmpty) ...[
                  SizedBox(width: mini ? 3 : 5),
                  Icon(
                    Icons.copy_rounded,
                    size: iconSize - 1,
                    color: chipColor.withValues(alpha: 0.7),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _copy(BuildContext context, String text) {
    Clipboard.setData(ClipboardData(text: text));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          AppStrings.t('تم النسخ: $text', 'Copied: $text', 'Copié : $text'),
        ),
        duration: const Duration(seconds: 1),
        behavior: SnackBarBehavior.floating,
        backgroundColor: Theme.of(context).colorScheme.primary,
      ),
    );
  }
}
