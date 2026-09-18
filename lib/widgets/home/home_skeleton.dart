import 'package:flutter/material.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_radius.dart';
import '../common/shimmer_loader.dart';

// ============================================================
// Home Skeleton — Shimmer للصفحة الرئيسية
// ============================================================
class HomeSkeleton extends StatelessWidget {
  const HomeSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return ShimmerLoader(
      child: ListView(
        physics: const NeverScrollableScrollPhysics(),
        padding: const EdgeInsets.only(bottom: 24),
        children: [
          _buildTopBar(),
          const SizedBox(height: 16),
          _buildGreeting(),
          const SizedBox(height: 20),
          _buildSearch(),
          const SizedBox(height: 24),
          _buildBanner(),
          const SizedBox(height: 24),
          _buildServices(),
          const SizedBox(height: 24),
          _buildFeaturedHeader(),
          const SizedBox(height: 14),
          _buildFeaturedProducts(),
        ],
      ),
    );
  }

  // ============================================================
  // Top Bar Skeleton
  // ============================================================
  Widget _buildTopBar() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
      child: Row(
        children: [
          const ShimmerBox(width: 46, height: 46, radius: 12),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: const [
                ShimmerBox(width: 100, height: 14, radius: 4),
                SizedBox(height: 6),
                ShimmerBox(width: 150, height: 10, radius: 4),
              ],
            ),
          ),
          const SizedBox(width: 6),
          const ShimmerBox(width: 40, height: 40, radius: 12),
          const SizedBox(width: 6),
          const ShimmerBox(width: 40, height: 40, radius: 12),
          const SizedBox(width: 8),
          const ShimmerCircle(size: 42),
        ],
      ),
    );
  }

  // ============================================================
  // Greeting Skeleton
  // ============================================================
  Widget _buildGreeting() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        children: [
          const ShimmerCircle(size: 54),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: const [
                ShimmerBox(width: 160, height: 16, radius: 4),
                SizedBox(height: 8),
                ShimmerBox(width: 120, height: 12, radius: 4),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // Search Skeleton
  // ============================================================
  Widget _buildSearch() {
    return const Padding(
      padding: EdgeInsets.symmetric(horizontal: 16),
      child: ShimmerBox(height: 52, radius: 16),
    );
  }

  // ============================================================
  // Banner Skeleton
  // ============================================================
  Widget _buildBanner() {
    return const Padding(
      padding: EdgeInsets.symmetric(horizontal: 16),
      child: ShimmerBox(height: 130, radius: 20),
    );
  }

  // ============================================================
  // Services Grid Skeleton
  // ============================================================
  Widget _buildServices() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: const [
              ShimmerBox(width: 4, height: 20, radius: 2),
              SizedBox(width: 8),
              ShimmerBox(width: 100, height: 16, radius: 4),
            ],
          ),
          const SizedBox(height: 14),
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
            childAspectRatio: 1.25,
            children: List.generate(
              8,
              (_) => Container(
                decoration: BoxDecoration(
                  color: const Color(0xFFE9EEF5),
                  borderRadius: BorderRadius.circular(AppRadius.lg),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // Featured Header Skeleton
  // ============================================================
  Widget _buildFeaturedHeader() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        children: const [
          ShimmerBox(width: 4, height: 22, radius: 2),
          SizedBox(width: 10),
          ShimmerBox(width: 140, height: 18, radius: 4),
          Spacer(),
          ShimmerBox(width: 60, height: 14, radius: 4),
        ],
      ),
    );
  }

  // ============================================================
  // Featured Products Skeleton
  // ============================================================
  Widget _buildFeaturedProducts() {
    return SizedBox(
      height: 290,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        physics: const NeverScrollableScrollPhysics(),
        padding: const EdgeInsets.symmetric(horizontal: 16),
        itemCount: 3,
        separatorBuilder: (_, __) => const SizedBox(width: 12),
        itemBuilder: (_, __) => Container(
          width: 180,
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(AppRadius.xl),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ClipRRect(
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(AppRadius.xl),
                ),
                child: const AspectRatio(
                  aspectRatio: 1.1,
                  child: ColoredBox(color: Color(0xFFE9EEF5)),
                ),
              ),
              const Padding(
                padding: EdgeInsets.all(10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ShimmerBox(width: 140, height: 12, radius: 4),
                    SizedBox(height: 6),
                    ShimmerBox(width: 100, height: 12, radius: 4),
                    SizedBox(height: 10),
                    ShimmerBox(width: 70, height: 16, radius: 4),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}