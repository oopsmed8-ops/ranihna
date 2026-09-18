import 'package:flutter/material.dart';
import '../core/session_manager.dart';
import '../core/tracking_manager.dart';
import '../models/stats_model.dart';
import '../services/admin_service.dart';
import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';
import '../widgets/admin/admin_menu_card.dart';
import '../widgets/admin/admin_skeleton.dart';
import '../widgets/admin/draggable_home_button.dart';
import '../widgets/admin/stat_card.dart';
import '../widgets/common/app_error.dart';
import '../widgets/common/section_header.dart';
import 'admin_ads_screen.dart';
import 'admin_orders_screen.dart';
import 'admin_products_screen.dart';
import 'admin_sections_screen.dart';
import 'admin_users_screen.dart';
import 'home_screen.dart';

class AdminScreen extends StatefulWidget {
  const AdminScreen({super.key});

  @override
  State<AdminScreen> createState() => _AdminScreenState();
}

class _AdminScreenState extends State<AdminScreen> {
  StatsModel? _stats;
  bool _firstLoad = true;
  bool _refreshing = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load({bool silent = false}) async {
    if (!silent) {
      setState(() {
        _firstLoad = _stats == null;
        _error = null;
      });
    }

    final isAdmin = await SessionManager.isAdmin();
    if (!mounted) return;
    if (!isAdmin) {
      setState(() {
        _firstLoad = false;
        _error = 'لا تملك صلاحيات الوصول';
      });
      return;
    }

    final stats = await AdminService.fetchStats();
    if (!mounted) return;

    setState(() {
      if (stats != null) _stats = stats;
      _firstLoad = false;
      _refreshing = false;
      if (_stats == null) _error = 'تعذّر تحميل الإحصائيات';
    });

    TrackingManager.trackScreen('AdminScreen');
  }

  Future<void> _onRefresh() async {
    if (_refreshing) return;
    setState(() => _refreshing = true);
    await _load(silent: true);
  }

  void _open(String key, String label, Widget screen) {
    TrackingManager.trackClick('admin_$key', label, 'AdminScreen');
    Navigator.push(context, MaterialPageRoute(builder: (_) => screen))
        .then((_) => _onRefresh());
  }

  void _goToHomeScreen() {
    TrackingManager.trackClick(
        'admin_to_home', 'الصفحة الرئيسية', 'AdminScreen');
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (_) => const HomeScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: AppBar(
        title: const Text('👑 لوحة التحكم'),
        backgroundColor: AppColors.primaryDark,
        foregroundColor: Colors.white,
      ),
      body: Stack(
        children: [
          RefreshIndicator(
            color: AppColors.primary,
            onRefresh: _onRefresh,
            child: _buildBody(),
          ),
          DraggableHomeButton(onTap: _goToHomeScreen),
        ],
      ),
    );
  }

  Widget _buildBody() {
    // ✅ أول تحميل → Skeleton
    if (_firstLoad) return const AdminSkeleton();

    // ✅ خطأ + لا بيانات
    if (_error != null && _stats == null) {
      return ListView(children: [
        const SizedBox(height: 100),
        AppError(message: _error!, onRetry: () => _load()),
      ]);
    }

    if (_stats == null) return const AdminSkeleton();

    final s = _stats!;

    return ListView(
      padding: const EdgeInsets.only(bottom: 24),
      children: [
        // === Hero ===
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
          child: Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFF0D47A1), Color(0xFF1E88E5)],
              ),
              borderRadius: BorderRadius.circular(20),
              boxShadow: [
                BoxShadow(
                  color: AppColors.primary.withValues(alpha: 0.30),
                  blurRadius: 20,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: Row(
              children: [
                Container(
                  width: 54,
                  height: 54,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.18),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: const Icon(Icons.insights_rounded,
                      color: Colors.white, size: 30),
                ),
                const SizedBox(width: 14),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('نظرة عامة',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                          )),
                      SizedBox(height: 2),
                      Text('إحصائيات مباشرة من الخادم',
                          style: TextStyle(
                            color: Colors.white70,
                            fontSize: 12,
                          )),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),

        // === Stats ===
        const SectionHeader(title: '📊 الإحصائيات'),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
            childAspectRatio: 1.25,
            children: [
              StatCard(
                label: 'الطلبات',
                value: s.orders.toString(),
                icon: Icons.receipt_long_rounded,
                color: AppColors.orders,
              ),
              StatCard(
                label: 'المنتجات',
                value: s.products.toString(),
                icon: Icons.inventory_2_rounded,
                color: AppColors.store,
              ),
              StatCard(
                label: 'المستخدمون',
                value: s.users.toString(),
                icon: Icons.people_alt_rounded,
                color: AppColors.flexy,
              ),
              StatCard(
                label: 'طلبات التصليح',
                value: s.repairRequests.toString(),
                icon: Icons.build_circle_rounded,
                color: AppColors.repair,
              ),
              StatCard(
                label: 'الإيرادات',
                value: '${s.revenue.toStringAsFixed(0)} DA',
                icon: Icons.payments_rounded,
                color: AppColors.success,
              ),
              StatCard(
                label: 'الحالة',
                value: 'نشط',
                icon: Icons.verified_rounded,
                color: AppColors.primary,
              ),
            ],
          ),
        ),

        // === Management ===
        const SectionHeader(title: '⚙️ الإدارة'),

        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Column(
            children: [
              AdminMenuCard(
                title: 'إدارة الطلبات',
                subtitle: 'كل الطلبات — متجر، فليكسي، توصيل، تقسيط، صيانة',
                icon: Icons.shopping_cart_rounded,
                color: AppColors.orders,
                onTap: () => _open(
                    'orders', 'إدارة الطلبات', const AdminOrdersScreen()),
              ),
              const SizedBox(height: 10),
              AdminMenuCard(
                title: 'إدارة المنتجات',
                subtitle: 'إضافة، تعديل، حذف المنتجات',
                icon: Icons.inventory_2_rounded,
                color: AppColors.store,
                onTap: () => _open(
                    'products', 'إدارة المنتجات', const AdminProductsScreen()),
              ),
              const SizedBox(height: 10),
              AdminMenuCard(
                title: 'إدارة الأقسام',
                subtitle: 'أقسام الصفحة الرئيسية',
                icon: Icons.category_rounded,
                color: AppColors.dashboard,
                onTap: () => _open(
                    'sections', 'إدارة الأقسام', const AdminSectionsScreen()),
              ),
              const SizedBox(height: 10),
              AdminMenuCard(
                title: 'إدارة الإعلانات',
                subtitle: 'إعلانات الصفحة الرئيسية',
                icon: Icons.campaign_rounded,
                color: AppColors.flexy,
                onTap: () =>
                    _open('ads', 'إدارة الإعلانات', const AdminAdsScreen()),
              ),
              const SizedBox(height: 10),
              AdminMenuCard(
                title: 'المستخدمون',
                subtitle: 'قائمة كاملة بالمستخدمين',
                icon: Icons.people_alt_rounded,
                color: AppColors.settings,
                onTap: () =>
                    _open('users', 'المستخدمون', const AdminUsersScreen()),
              ),
            ],
          ),
        ),
      ],
    );
  }
}