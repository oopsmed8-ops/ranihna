// lib/screens/repair_screen.dart

import 'package:flutter/material.dart';
import '../core/app_strings.dart';
import '../core/localized_text.dart';
import '../core/tracking_manager.dart';
import '../models/repair_service_model.dart';
import '../services/repair_service.dart';
import '../theme/app_colors.dart';
import '../theme/app_radius.dart';
import '../theme/app_shadows.dart';
import '../theme/app_text_styles.dart';
import '../widgets/common/app_empty.dart';
import '../widgets/common/app_error.dart';
import '../widgets/common/store_card_skeleton.dart';
import '../widgets/repair/repair_service_card.dart';
import '../widgets/repair/request_dialog.dart';
import '../widgets/repair/service_details_sheet.dart';
import 'orders_screen.dart';

import 'package:test_flutter/widgets/common/safe_row.dart';
class RepairScreen extends StatefulWidget {
  const RepairScreen({super.key});

  @override
  State<RepairScreen> createState() => _RepairScreenState();
}

class _RepairScreenState extends State<RepairScreen> {
  List<RepairServiceModel> _services = [];
  bool _loading = true;
  bool _isOffline = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  // ============================================================
  // Load
  // ============================================================
  Future<void> _load() async {
    setState(() {
      _loading = true;
      _isOffline = false;
    });

    try {
      final services = await RepairService.fetchServices();
      if (!mounted) return;
      setState(() {
        _services = services;
        _loading = false;
      });
      TrackingManager.trackScreen('RepairScreen');
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _isOffline = true;
      });
    }
  }

  Future<void> _refresh() async {
    await _load();
  }

  // ============================================================
  // Navigation
  // ============================================================
  void _openDetails(RepairServiceModel service) {
    TrackingManager.trackClick(
      'repair_service_${service.id}',
      service.name,
      'RepairScreen',
    );

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => ServiceDetailsSheet(
        service: service,
        onRequest: () {
          Navigator.pop(context);
          _openRequestDialog(initialServiceId: service.id);
        },
      ),
    );
  }

  Future<void> _openRequestDialog({int? initialServiceId}) async {
    if (_services.isEmpty) {
      _snack('⚠️ لا توجد خدمات متاحة');
      return;
    }

    final result = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => RepairRequestDialog(
        services: _services,
        initialServiceId: initialServiceId,
      ),
    );

    if (result == true && mounted) _showSuccessDialog();
  }

  void _openMyOrders() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const OrdersScreen()),
    );
  }

  void _showSuccessDialog() {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.xl),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 70,
              height: 70,
              decoration: BoxDecoration(
                color: AppColors.success.withValues(alpha: 0.12),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.check_circle_rounded,
                color: AppColors.success,
                size: 44,
              ),
            ),
            const SizedBox(height: 14),
            Text('🎉 ${AppStrings.repairSent}', style: AppTextStyles.h3),
            const SizedBox(height: 6),
            LText(
              'سنتواصل معك قريباً',
              style: AppTextStyles.caption,
              textAlign: TextAlign.center,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(AppStrings.ok),
          ),
          TextButton.icon(
            onPressed: () {
              Navigator.pop(context);
              _openMyOrders();
            },
            icon: const Icon(Icons.receipt_long_rounded, size: 16),
            label: Text(AppStrings.myOrders),
          ),
        ],
      ),
    );
  }

  void _snack(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  // ============================================================
  // Build
  // ============================================================
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        title: Text('🔧 ${AppStrings.repair}'),
        backgroundColor: Theme.of(context).colorScheme.surface,
        foregroundColor: Theme.of(context).colorScheme.onSurface,
        surfaceTintColor: Colors.transparent,
        actions: [
          IconButton(
            icon: const Icon(Icons.receipt_long_rounded),
            tooltip: AppStrings.myOrders,
            onPressed: _openMyOrders,
          ),
        ],
      ),
      body: SafeArea(child: _buildBody()),
    );
  }

  Widget _buildBody() {
    // Skeleton
    if (_loading) return _buildSkeletons();

    // Offline
    if (_isOffline) return _buildOffline();

    // Empty
    if (_services.isEmpty) {
      return RefreshIndicator(
        color: AppColors.repair,
        onRefresh: _refresh,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          children: [
            const SizedBox(height: 100),
            AppEmpty(
              message: AppStrings.repairServicesEmpty,
              icon: Icons.build_outlined,
            ),
          ],
        ),
      );
    }

    // List
    return RefreshIndicator(
      color: AppColors.repair,
      onRefresh: _refresh,
      child: CustomScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: [
          // Hero
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
              child: _buildHero(),
            ),
          ),

          // Section Header
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 24, 16, 12),
              child: _sectionTitle(
                AppStrings.t('الخدمات المتاحة', 'Available services', 'Services disponibles'),
                subtitle: AppStrings.t('${_services.length} خدمة', '${_services.length} services', '${_services.length} services'),
              ),
            ),
          ),

          // Services
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 100),
            sliver: SliverList(
              delegate: SliverChildBuilderDelegate(
                (_, i) {
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 14),
                    child: RepairServiceCard(
                      service: _services[i],
                      onTap: () => _openDetails(_services[i]),
                    ),
                  );
                },
                childCount: _services.length,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // Hero
  // ============================================================
  Widget _buildHero() {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF4ECDC4), Color(0xFF2AA89F)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(AppRadius.xl),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF4ECDC4).withValues(alpha: 0.35),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 58,
            height: 58,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.22),
              borderRadius: BorderRadius.circular(16),
            ),
            child: const Icon(
              Icons.build_circle_rounded,
              color: Colors.white,
              size: 32,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                LText(
                  'تصليح احترافي',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                SizedBox(height: 4),
                LText(
                  'اختر الخدمة التي تحتاجها وسنتواصل معك',
                  style: TextStyle(color: Colors.white70, fontSize: 12),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // Section Title
  // ============================================================
  Widget _sectionTitle(String text, {String? subtitle}) {
    return SafeRow(
      children: [
        Container(
          width: 4,
          height: 20,
          decoration: BoxDecoration(
            color: AppColors.repair,
            borderRadius: BorderRadius.circular(2),
          ),
        ),
        const SizedBox(width: 8),
        Text(text, style: AppTextStyles.h3.copyWith(fontSize: 16)),
        if (subtitle != null) ...[
          const Spacer(),
          Container(
            padding:
                const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: AppColors.repair.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(999),
            ),
            child: Text(
              subtitle,
              style: const TextStyle(
                fontSize: 10.5,
                fontWeight: FontWeight.w800,
                color: AppColors.repair,
              ),
            ),
          ),
        ],
      ],
    );
  }

  // ============================================================
  // Skeletons
  // ============================================================
  Widget _buildSkeletons() {
    return ListView(
      physics: const NeverScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
      children: const [
        SizedBox(height: 100),
        SizedBox(height: 24),
        StoreCardSkeleton(),
        StoreCardSkeleton(),
        StoreCardSkeleton(),
      ],
    );
  }

  // ============================================================
  // Offline
  // ============================================================
  Widget _buildOffline() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 100,
              height: 100,
              decoration: BoxDecoration(
                color: AppColors.error.withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.wifi_off_rounded,
                size: 48,
                color: AppColors.error,
              ),
            ),
            const SizedBox(height: 20),
            Text(AppStrings.noConnection, style: AppTextStyles.h3),
            const SizedBox(height: 8),
            Text(
              'تحقّق من اتصالك بالإنترنت وحاول مجدداً',
              style: AppTextStyles.bodyMuted,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            ElevatedButton.icon(
              onPressed: _refresh,
              icon: const Icon(Icons.refresh_rounded, size: 18),
              label: Text(AppStrings.retry),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.repair,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(
                    horizontal: 24, vertical: 12),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppRadius.md),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}