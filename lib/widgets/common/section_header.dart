import 'package:flutter/material.dart';
import '../../core/app_locale.dart';
import '../../core/app_strings.dart';

class SectionHeader extends StatelessWidget {
  final String title;
  final String? action;
  final VoidCallback? onAction;
  final Widget? leading;
  final IconData? leadingIcon;
  final Color? leadingColor;

  const SectionHeader({
    super.key,
    required this.title,
    this.action,
    this.onAction,
    this.leading,
    this.leadingIcon,
    this.leadingColor,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final accent = leadingColor ?? cs.primary;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
      child: Row(
        children: [
          // ── Accent bar ──
          Container(
            width: 4,
            height: 20,
            decoration: BoxDecoration(
              color: accent,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(width: 10),

          // ── Leading icon (optional) ──
          if (leadingIcon != null) ...[
            Icon(leadingIcon, size: 18, color: accent),
            const SizedBox(width: 8),
          ] else if (leading != null) ...[
            leading!,
            const SizedBox(width: 8),
          ],

          // ── Title ──
          Expanded(
            child: Text(
              AppStrings.auto(title),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w900,
                color: cs.onSurface,
                letterSpacing: 0.1,
              ),
            ),
          ),

          // ── Action ──
          if (action != null)
            TextButton(
              onPressed: onAction,
              style: TextButton.styleFrom(
                foregroundColor: cs.primary,
                padding: const EdgeInsets.symmetric(horizontal: 8),
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Flexible(child: Text(
                    AppStrings.auto(action!), maxLines: 1, overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 12.5,
                    ),
                  )),
                  const SizedBox(width: 2),
                  Icon(
                    AppLocaleController.instance.isRtl
                        ? Icons.chevron_left_rounded
                        : Icons.chevron_right_rounded,
                    size: 16,
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
