import 'package:flutter/material.dart';

class CartFab extends StatelessWidget {
  final int count;
  final VoidCallback onTap;

  const CartFab({super.key, required this.count, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Stack(
      clipBehavior: Clip.none,
      children: [
        FloatingActionButton(
          onPressed: onTap,
          backgroundColor: cs.primary,
          foregroundColor: cs.onPrimary,
          elevation: isDark ? 2 : 6,
          highlightElevation: isDark ? 4 : 10,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
          child: const Icon(Icons.shopping_cart_rounded, size: 26),
        ),
        if (count > 0)
          Positioned(
            top: -4,
            right: -4,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
              constraints: const BoxConstraints(minWidth: 22),
              decoration: BoxDecoration(
                color: cs.error,
                borderRadius: BorderRadius.circular(11),
                border: Border.all(color: cs.surface, width: 2),
                boxShadow: [
                  BoxShadow(
                    color: cs.error.withValues(alpha: .45),
                    blurRadius: 8,
                    offset: const Offset(0, 3),
                  ),
                ],
              ),
              alignment: Alignment.center,
              child: Text(
                count > 99 ? '99+' : '$count',
                style: TextStyle(
                  color: cs.onError,
                  fontSize: 10,
                  fontWeight: FontWeight.w800,
                  letterSpacing: .3,
                ),
              ),
            ),
          ),
      ],
    );
  }
}
