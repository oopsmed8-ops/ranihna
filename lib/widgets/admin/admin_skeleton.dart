import 'package:flutter/material.dart';
import '../common/shimmer_loader.dart';

class AdminSkeleton extends StatelessWidget {
  const AdminSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    return ShimmerLoader(
      child: ListView(
        physics: const NeverScrollableScrollPhysics(),
        padding: const EdgeInsets.only(bottom: 24),
        children: [
          // ═══════ Hero ═══════
          const Padding(
            padding: EdgeInsets.fromLTRB(16, 16, 16, 0),
            child: ShimmerBox(height: 96, radius: 22),
          ),
          const SizedBox(height: 20),

          // ═══════ Section: Statistics ═══════
          _sectionTitle(cs),
          const SizedBox(height: 14),

          // Stats Grid (6 cards)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: GridView(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              // ارتفاع ثابت يناسب المحتوى بدل childAspectRatio (يفيض على الشاشات الضيقة)
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
                mainAxisExtent: 140,
              ),
              children: List.generate(
                6,
                (_) => Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: cs.surface,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: cs.outlineVariant.withValues(alpha: .5),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const ShimmerBox(width: 42, height: 42, radius: 13),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: const [
                          ShimmerBox(width: 70, height: 20, radius: 4),
                          SizedBox(height: 6),
                          ShimmerBox(width: 50, height: 11, radius: 4),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),

          const SizedBox(height: 24),

          // ═══════ Section: Management ═══════
          _sectionTitle(cs),
          const SizedBox(height: 14),

          // Menu cards (7)
          ...List.generate(
            7,
            (_) => Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
              child: Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: cs.surface,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                    color: cs.outlineVariant.withValues(alpha: .5),
                  ),
                ),
                child: Row(
                  children: [
                    const ShimmerBox(width: 46, height: 46, radius: 14),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: const [
                          ShimmerBox(width: 140, height: 14, radius: 4),
                          SizedBox(height: 6),
                          ShimmerBox(width: 200, height: 11, radius: 4),
                        ],
                      ),
                    ),
                    const ShimmerBox(width: 14, height: 14, radius: 7),
                  ],
                ),
              ),
            ),
          ),

          const SizedBox(height: 12),

          // ═══════ Section: Payment ═══════
          _sectionTitle(cs),
          const SizedBox(height: 14),

          // Payment menu cards (2)
          ...List.generate(
            2,
            (_) => Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
              child: Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: cs.surface,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                    color: cs.outlineVariant.withValues(alpha: .5),
                  ),
                ),
                child: Row(
                  children: [
                    const ShimmerBox(width: 46, height: 46, radius: 14),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: const [
                          ShimmerBox(width: 160, height: 14, radius: 4),
                          SizedBox(height: 6),
                          ShimmerBox(width: 220, height: 11, radius: 4),
                        ],
                      ),
                    ),
                    const ShimmerBox(width: 14, height: 14, radius: 7),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ============================================================
  Widget _sectionTitle(ColorScheme cs) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        children: [
          ShimmerBox(width: 4, height: 20, radius: 2, color: cs.onSurface),
          const SizedBox(width: 8),
          const ShimmerBox(width: 100, height: 16, radius: 4),
        ],
      ),
    );
  }
}
