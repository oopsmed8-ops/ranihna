import 'package:flutter/material.dart';
import '../../theme/app_radius.dart';
import 'shimmer_loader.dart';

class StoreCardSkeleton extends StatelessWidget {
  const StoreCardSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    return ShimmerLoader(
      child: Container(
        margin: const EdgeInsets.only(bottom: 14),
        decoration: BoxDecoration(
          color: cs.surface,
          borderRadius: BorderRadius.circular(AppRadius.xl),
          border: Border.all(color: cs.outlineVariant.withValues(alpha: .4)),
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // ─── Header ───
            Container(
              height: 180,
              color: cs.surfaceContainerHighest.withValues(alpha: .35),
              padding: const EdgeInsets.all(16),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.end,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: const [
                  Row(
                    children: [
                      ShimmerCircle(size: 58),
                      SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            ShimmerBox(width: 140, height: 16, radius: 4),
                            SizedBox(height: 8),
                            ShimmerBox(width: 220, height: 11, radius: 4),
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            // ─── Keywords ───
            const Padding(
              padding: EdgeInsets.fromLTRB(12, 10, 12, 0),
              child: Row(
                children: [
                  ShimmerBox(width: 50, height: 18, radius: 999),
                  SizedBox(width: 6),
                  ShimmerBox(width: 60, height: 18, radius: 999),
                  SizedBox(width: 6),
                  ShimmerBox(width: 45, height: 18, radius: 999),
                ],
              ),
            ),

            // ─── Bottom ───
            const Padding(
              padding: EdgeInsets.fromLTRB(14, 12, 14, 12),
              child: Row(
                children: [
                  ShimmerBox(width: 90, height: 24, radius: 999),
                  Spacer(),
                  ShimmerBox(width: 80, height: 30, radius: 999),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
