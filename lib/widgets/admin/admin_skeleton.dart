import 'package:flutter/material.dart';
import '../../theme/app_colors.dart';
import '../common/shimmer_loader.dart';

class AdminSkeleton extends StatelessWidget {
  const AdminSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return ShimmerLoader(
      child: ListView(
        physics: const NeverScrollableScrollPhysics(),
        padding: const EdgeInsets.only(bottom: 24),
        children: [
          // Hero
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
            child: const ShimmerBox(height: 90, radius: 20),
          ),
          const SizedBox(height: 16),
          // Section title
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: const [
                ShimmerBox(width: 4, height: 20, radius: 2),
                SizedBox(width: 8),
                ShimmerBox(width: 100, height: 16, radius: 4),
              ],
            ),
          ),
          const SizedBox(height: 14),
          // Stats Grid (6 cards)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: GridView.count(
              crossAxisCount: 2,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              crossAxisSpacing: 12,
              mainAxisSpacing: 12,
              childAspectRatio: 1.25,
              children: List.generate(
                6,
                (_) => Container(
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: const [
                      ShimmerBox(width: 36, height: 36, radius: 10),
                      SizedBox(height: 10),
                      ShimmerBox(width: 60, height: 14, radius: 4),
                      SizedBox(height: 4),
                      ShimmerBox(width: 40, height: 10, radius: 4),
                    ],
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 24),
          // Section title
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: const [
                ShimmerBox(width: 4, height: 20, radius: 2),
                SizedBox(width: 8),
                ShimmerBox(width: 80, height: 16, radius: 4),
              ],
            ),
          ),
          const SizedBox(height: 14),
          // Menu cards (5)
          ...List.generate(
            5,
            (_) => Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
              child: Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Row(
                  children: [
                    const ShimmerBox(width: 44, height: 44, radius: 12),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: const [
                          ShimmerBox(width: 120, height: 14, radius: 4),
                          SizedBox(height: 6),
                          ShimmerBox(width: 180, height: 10, radius: 4),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}