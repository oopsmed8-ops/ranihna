import 'package:flutter/material.dart';
import '../../models/payment_field_config.dart';
import '../../theme/app_radius.dart';

/// قائمة الهدف — Chips أفقية أنيقة
class PurposePicker extends StatelessWidget {
  final String? selected;
  final ValueChanged<String> onSelected;

  const PurposePicker({
    super.key,
    required this.selected,
    required this.onSelected,
  });

  IconData _iconFor(String key) {
    switch (key) {
      case 'store':
        return Icons.shopping_bag_rounded;
      case 'delivery':
        return Icons.local_shipping_rounded;
      case 'repair':
        return Icons.build_circle_rounded;
      case 'flexy':
        return Icons.phone_android_rounded;
      case 'installment':
        return Icons.account_balance_wallet_rounded;
      case 'wallet':
        return Icons.credit_card_rounded;
      case 'other':
        return Icons.more_horiz_rounded;
      default:
        return Icons.payment_rounded;
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: allPurposes.map((p) {
        final isSelected = selected == p.key;
        return _chip(context, cs, isDark, p, isSelected);
      }).toList(),
    );
  }

  Widget _chip(
    BuildContext context,
    ColorScheme cs,
    bool isDark,
    PaymentPurposeConfig p,
    bool isSelected,
  ) {
    return Material(
      color: isSelected
          ? cs.primary.withValues(alpha: isDark ? .16 : .10)
          : cs.surface,
      borderRadius: BorderRadius.circular(AppRadius.md),
      child: InkWell(
        borderRadius: BorderRadius.circular(AppRadius.md),
        onTap: () => onSelected(p.key),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppRadius.md),
            border: Border.all(
              color: isSelected ? cs.primary : cs.outlineVariant,
              width: isSelected ? 1.6 : 1,
            ),
            boxShadow: isSelected && !isDark
                ? [
                    BoxShadow(
                      color: cs.primary.withValues(alpha: 0.15),
                      blurRadius: 10,
                      offset: const Offset(0, 3),
                    ),
                  ]
                : null,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                _iconFor(p.key),
                size: 16,
                color: isSelected ? cs.primary : cs.onSurfaceVariant,
              ),
              const SizedBox(width: 6),
              Flexible(child: Text(
                p.label, maxLines: 1, overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
                  color: isSelected ? cs.primary : cs.onSurface,
                ),
              )),
              if (isSelected) ...[
                const SizedBox(width: 6),
                Icon(Icons.check_circle_rounded, color: cs.primary, size: 14),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
