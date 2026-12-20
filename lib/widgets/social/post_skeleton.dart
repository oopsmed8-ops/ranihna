import 'package:flutter/material.dart';
import '../../theme/app_radius.dart';
import '../common/skeleton_box.dart';

class PostSkeleton extends StatelessWidget {
  final bool withMedia;

  const PostSkeleton({super.key, this.withMedia = true});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: cs.surface,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(
          color: cs.outlineVariant.withValues(alpha: isDark ? .35 : .55),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ─── Header ───
          Row(
            children: [
              const SkeletonBox.circle(size: 44),
              const SizedBox(width: 10),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: const [
                  SkeletonBox(width: 120, height: 14),
                  SizedBox(height: 6),
                  SkeletonBox(width: 80, height: 10),
                ],
              ),
            ],
          ),
          const SizedBox(height: 14),

          // ─── Content ───
          const SkeletonBox(height: 12),
          const SizedBox(height: 6),
          const SkeletonBox(height: 12),
          const SizedBox(height: 6),
          const SkeletonBox(width: 200, height: 12),

          // ─── Media ───
          if (withMedia) ...[
            const SizedBox(height: 12),
            ClipRRect(
              borderRadius: BorderRadius.circular(AppRadius.md),
              child: const SkeletonBox(height: 200, radius: 12),
            ),
          ],

          const SizedBox(height: 14),
          Divider(height: 1, color: cs.outlineVariant),
          const SizedBox(height: 10),

          // ─── Actions ───
          Row(
            children: const [
              Expanded(child: SkeletonBox(height: 14)),
              SizedBox(width: 20),
              Expanded(child: SkeletonBox(height: 14)),
              SizedBox(width: 20),
              Expanded(child: SkeletonBox(height: 14)),
            ],
          ),
        ],
      ),
    );
  }
}
