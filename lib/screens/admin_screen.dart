import 'package:flutter/material.dart';
import '../core/app_strings.dart';
import '../core/app_locale.dart';
import '../core/session_manager.dart';
import '../core/tracking_manager.dart';
import '../models/stats_model.dart';
import '../services/admin_service.dart';
import '../theme/app_colors.dart';
import '../theme/app_radius.dart';
import '../widgets/common/app_error.dart';
import '../widgets/common/app_loader.dart';
import 'admin_ads_screen.dart';
import 'admin_orders_screen.dart';
import 'admin_revenue_screen.dart';
import 'admin_payment_accounts_screen.dart';
import 'admin_payments_screen.dart';
import 'admin_products_screen.dart';
import 'admin_repair_services_screen.dart';
import 'admin_stores_screen.dart';
import 'admin_users_screen.dart';
import 'home_screen.dart';
import 'admin_product_filters_screen.dart';

import 'package:test_flutter/widgets/common/safe_row.dart';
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

  // ============================================================
  ColorScheme get _cs => Theme.of(context).colorScheme;
  bool get _isDark => Theme.of(context).brightness == Brightness.dark;

  // ============================================================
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
        _error = AppStrings.t(
          'لا تملك صلاحيات الوصول',
          'You do not have access',
          'Accès refusé',
        );
      });
      return;
    }

    final stats = await AdminService.fetchStats();
    if (!mounted) return;

    setState(() {
      if (stats != null) _stats = stats;
      _firstLoad = false;
      _refreshing = false;
      if (_stats == null) {
        _error = AppStrings.t(
          'تعذّر تحميل الإحصائيات',
          'Could not load statistics',
          'Impossible de charger les statistiques',
        );
      }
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
    Navigator.push(
      context,
      MaterialPageRoute(
        settings: RouteSettings(name: '/admin/$key'),
        builder: (_) => screen,
      ),
    ).then((_) => _onRefresh());
  }

  void _goToHomeScreen() {
    TrackingManager.trackClick('admin_to_home', 'Home', 'AdminScreen');
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        settings: const RouteSettings(name: '/home'),
        builder: (_) => const HomeScreen(),
      ),
    );
  }

  // ============================================================
  // Build
  // ============================================================
  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: AppLocaleController.instance.direction,
      child: Scaffold(
        backgroundColor: _cs.surface,
        appBar: AppBar(
          leading: IconButton(
            tooltip: AppStrings.t('رجوع', 'Back', 'Retour'),
            icon: const Icon(Icons.home_rounded),
            onPressed: _goToHomeScreen,
          ),
          title: Text(
            AppStrings.t('لوحة التحكم', 'Dashboard', 'Tableau de bord'),
          ),
          backgroundColor: _cs.surface,
          foregroundColor: _cs.onSurface,
          surfaceTintColor: Colors.transparent,
          elevation: 0,
          iconTheme: IconThemeData(color: _cs.onSurface),
          bottom: PreferredSize(
            preferredSize: const Size.fromHeight(1),
            child: Container(
              height: 1,
              color: _cs.outlineVariant.withValues(alpha: .4),
            ),
          ),
        ),
        body: _buildBody(),
      ),
    );
  }

  Widget _buildBody() {
    if (_firstLoad) return const AppLoader();

    if (_error != null && _stats == null) {
      return ListView(
        children: [
          const SizedBox(height: 100),
          AppError(message: _error!, onRetry: () => _load()),
        ],
      );
    }

    if (_stats == null) return const AppLoader();

    final s = _stats!;

    return RefreshIndicator(
      color: _cs.primary,
      onRefresh: _onRefresh,
      child: ListView(
        padding: const EdgeInsets.only(bottom: 32),
        physics: const AlwaysScrollableScrollPhysics(),
        children: [
          _buildHeroSection(),
          const SizedBox(height: 8),
          _buildStatsSection(s),
          const SizedBox(height: 8),
          _buildManagementSection(),
          const SizedBox(height: 8),
          _buildPaymentSection(),
          const SizedBox(height: 24),
        ],
      ),
    );
  }

  // ============================================================
  // Hero Section
  // ============================================================
  Widget _buildHeroSection() {
    final cs = _cs;
    final isDark = _isDark;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: AlignmentDirectional.topStart,
            end: AlignmentDirectional.bottomEnd,
            colors: isDark
                ? [const Color(0xFF1A2332), const Color(0xFF0F1620)]
                : [const Color(0xFF0D47A1), const Color(0xFF1E88E5)],
          ),
          borderRadius: BorderRadius.circular(22),
        ),
        child: Row(
          children: [
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: .18),
                borderRadius: BorderRadius.circular(16),
              ),
              child: const Icon(
                Icons.insights_rounded,
                color: Colors.white,
                size: 30,
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    AppStrings.t('نظرة عامة', 'Overview', 'Aperçu'),
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 19,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    AppStrings.t(
                      'إحصائيات مباشرة من الخادم',
                      'Live statistics from server',
                      'Statistiques en direct du serveur',
                    ),
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: .75),
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
            if (_refreshing)
              const SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(
                  strokeWidth: 2.4,
                  color: Colors.white,
                ),
              ),
          ],
        ),
      ),
    );
  }

  // ============================================================
  // Stats Section
  // ============================================================
  Widget _buildStatsSection(StatsModel s) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _sectionTitle(
          icon: Icons.bar_chart_rounded,
          title: AppStrings.t('الإحصائيات', 'Statistics', 'Statistiques'),
        ),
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
            children: [
              _statCard(
                label: AppStrings.t('الطلبات', 'Orders', 'Commandes'),
                value: '${s.orders}',
                icon: Icons.receipt_long_rounded,
                color: _isDark ? const Color(0xFFFF8A8A) : AppColors.orders,
                onTap: () => _open(
                  'orders',
                  AppStrings.t('الطلبات', 'Orders', 'Commandes'),
                  const AdminOrdersScreen(),
                ),
              ),
              _statCard(
                label: AppStrings.t('المنتجات', 'Products', 'Produits'),
                value: '${s.products}',
                icon: Icons.inventory_2_rounded,
                color: _isDark ? const Color(0xFFFFB74D) : AppColors.store,
                onTap: () => _open(
                  'products',
                  AppStrings.t('المنتجات', 'Products', 'Produits'),
                  const AdminProductsScreen(),
                ),
              ),
              _statCard(
                label: AppStrings.t('المستخدمون', 'Users', 'Utilisateurs'),
                value: '${s.users}',
                icon: Icons.people_alt_rounded,
                color: _cs.primary,
                onTap: () => _open(
                  'users',
                  AppStrings.t('المستخدمون', 'Users', 'Utilisateurs'),
                  const AdminUsersScreen(),
                ),
              ),
              _statCard(
                label: AppStrings.t('طلبات الصيانة', 'Repairs', 'Réparations'),
                value: '${s.repairRequests}',
                icon: Icons.build_circle_rounded,
                color: _isDark ? const Color(0xFF72DED4) : AppColors.repair,
                onTap: () => _open(
                  'repairs',
                  AppStrings.t('طلبات الصيانة', 'Repairs', 'Réparations'),
                  const AdminRepairServicesScreen(),
                ),
              ),
              _statCard(
                label: AppStrings.t('الإيرادات', 'Revenue', 'Revenus'),
                value: '${s.revenue.toStringAsFixed(0)} DA',
                icon: Icons.payments_rounded,
                color: _isDark ? const Color(0xFF81C784) : AppColors.success,
                onTap: () => _open(
                  'revenue',
                  AppStrings.t('الإيرادات', 'Revenue', 'Revenus'),
                  const AdminRevenueScreen(),
                ),
                highlight: true,
              ),
              _statCard(
                label: AppStrings.t('الحالة', 'Status', 'Statut'),
                value: AppStrings.t('نشط', 'Active', 'Actif'),
                icon: Icons.check_circle_rounded,
                color: _cs.tertiary,
                onTap: null,
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _statCard({
    required String label,
    required String value,
    required IconData icon,
    required Color color,
    VoidCallback? onTap,
    bool highlight = false,
  }) {
    final cs = _cs;
    return Material(
      color: cs.surface,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: color.withValues(alpha: highlight ? .35 : .20),
              width: highlight ? 1.5 : 1,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: .12),
                  borderRadius: BorderRadius.circular(13),
                ),
                child: Icon(icon, color: color, size: 22),
              ),
              const SizedBox(height: 8),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    value,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w900,
                      color: color,
                      height: 1.1,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                      color: cs.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ============================================================
  // Management Section
  // ============================================================
  Widget _buildManagementSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _sectionTitle(
          icon: Icons.settings_rounded,
          title: AppStrings.t('الإدارة', 'Management', 'Gestion'),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Column(
            children: [
              _menuItem(
                title: AppStrings.t(
                  'إدارة الطلبات',
                  'Orders management',
                  'Gestion des commandes',
                ),
                subtitle: AppStrings.t(
                  'كل الطلبات في مكان واحد',
                  'All orders in one place',
                  'Toutes les commandes en un seul endroit',
                ),
                icon: Icons.shopping_cart_rounded,
                color: _isDark ? const Color(0xFFFF8A8A) : AppColors.orders,
                onTap: () => _open(
                  'orders',
                  AppStrings.t(
                    'إدارة الطلبات',
                    'Orders management',
                    'Gestion des commandes',
                  ),
                  const AdminOrdersScreen(),
                ),
              ),
              const SizedBox(height: 10),
              _menuItem(
                title: AppStrings.t(
                  'إدارة المنتجات',
                  'Products management',
                  'Gestion des produits',
                ),
                subtitle: AppStrings.t(
                  'إضافة، تعديل، حذف المنتجات',
                  'Add, edit, delete products',
                  'Ajouter, modifier, supprimer',
                ),
                icon: Icons.inventory_2_rounded,
                color: _isDark ? const Color(0xFFFFB74D) : AppColors.store,
                onTap: () => _open(
                  'products',
                  AppStrings.t(
                    'إدارة المنتجات',
                    'Products management',
                    'Gestion des produits',
                  ),
                  const AdminProductsScreen(),
                ),
              ),
              const SizedBox(height: 10),
              _menuItem(
                title: AppStrings.t(
                  'فئات المنتجات',
                  'Product filters',
                  'Filtres produits',
                ),
                subtitle: AppStrings.t(
                  'أزرار الترتيب في صفحة المتجر',
                  'Sort buttons in store page',
                  'Boutons de tri dans la boutique',
                ),
                icon: Icons.tune_rounded,
                color: _cs.primary,
                onTap: () => _open(
                  'product_filters',
                  AppStrings.t(
                    'فئات المنتجات',
                    'Product filters',
                    'Filtres produits',
                  ),
                  const AdminProductFiltersScreen(),
                ),
              ),
              const SizedBox(height: 10),
              _menuItem(
                title: AppStrings.t(
                  'إدارة المتاجر',
                  'Stores management',
                  'Gestion des boutiques',
                ),
                subtitle: AppStrings.t(
                  'المتاجر المتاحة للعملاء',
                  'Available stores for customers',
                  'Boutiques disponibles',
                ),
                icon: Icons.storefront_rounded,
                color: _isDark
                    ? const Color(0xFFFFB74D)
                    : const Color(0xFFFFB74D),
                onTap: () => _open(
                  'stores',
                  AppStrings.t(
                    'إدارة المتاجر',
                    'Stores management',
                    'Gestion des boutiques',
                  ),
                  const AdminStoresScreen(),
                ),
              ),
              const SizedBox(height: 10),
              _menuItem(
                title: AppStrings.t(
                  'خدمات التصليح',
                  'Repair services',
                  'Services de réparation',
                ),
                subtitle: AppStrings.t(
                  'الخدمات، الصور، الأسعار',
                  'Services, images, prices',
                  'Services, images, prix',
                ),
                icon: Icons.build_circle_rounded,
                color: _isDark ? const Color(0xFF72DED4) : AppColors.repair,
                onTap: () => _open(
                  'repair_services',
                  AppStrings.t(
                    'خدمات التصليح',
                    'Repair services',
                    'Services de réparation',
                  ),
                  const AdminRepairServicesScreen(),
                ),
              ),
              const SizedBox(height: 10),
              _menuItem(
                title: AppStrings.t(
                  'إدارة الإعلانات',
                  'Ads management',
                  'Gestion des publicités',
                ),
                subtitle: AppStrings.t(
                  'إعلانات الصفحة الرئيسية',
                  'Home page advertisements',
                  'Publicités de la page d\'accueil',
                ),
                icon: Icons.campaign_rounded,
                color: _isDark ? const Color(0xFF6CD3EC) : AppColors.flexy,
                onTap: () => _open(
                  'ads',
                  AppStrings.t(
                    'إدارة الإعلانات',
                    'Ads management',
                    'Gestion des publicités',
                  ),
                  const AdminAdsScreen(),
                ),
              ),
              const SizedBox(height: 10),
              _menuItem(
                title: AppStrings.t('المستخدمون', 'Users', 'Utilisateurs'),
                subtitle: AppStrings.t(
                  'قائمة كاملة بالمستخدمين',
                  'Full users list',
                  'Liste complète des utilisateurs',
                ),
                icon: Icons.people_alt_rounded,
                color: _cs.primary,
                onTap: () => _open(
                  'users',
                  AppStrings.t('المستخدمون', 'Users', 'Utilisateurs'),
                  const AdminUsersScreen(),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  // ============================================================
  // Payment Section
  // ============================================================
  Widget _buildPaymentSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _sectionTitle(
          icon: Icons.credit_card_rounded,
          title: AppStrings.t(
            'الدفع الإلكتروني',
            'Online payment',
            'Paiement en ligne',
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Column(
            children: [
              _menuItem(
                title: AppStrings.t(
                  'حسابات الاستقبال',
                  'Receiving accounts',
                  'Comptes de réception',
                ),
                subtitle: AppStrings.t(
                  'BaridiMob / CCP / Binance',
                  'BaridiMob / CCP / Binance',
                  'BaridiMob / CCP / Binance',
                ),
                icon: Icons.account_balance_wallet_rounded,
                color: _cs.primary,
                onTap: () => _open(
                  'payment_accounts',
                  AppStrings.t(
                    'حسابات الاستقبال',
                    'Receiving accounts',
                    'Comptes de réception',
                  ),
                  const AdminPaymentAccountsScreen(),
                ),
              ),
              const SizedBox(height: 10),
              _menuItem(
                title: AppStrings.t(
                  'طلبات الدفع',
                  'Payment requests',
                  'Demandes de paiement',
                ),
                subtitle: AppStrings.t(
                  'مراجعة وتأكيد أو رفض',
                  'Review and confirm or reject',
                  'Réviser, confirmer ou refuser',
                ),
                icon: Icons.receipt_long_rounded,
                color: _isDark
                    ? const Color(0xFFB39DDB)
                    : const Color(0xFF7E57C2),
                onTap: () => _open(
                  'payments',
                  AppStrings.t(
                    'طلبات الدفع',
                    'Payment requests',
                    'Demandes de paiement',
                  ),
                  const AdminPaymentsScreen(),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  // ============================================================
  // Section Title
  // ============================================================
  Widget _sectionTitle({required IconData icon, required String title}) {
    final cs = _cs;
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 12),
      child: SafeRow(
        children: [
          Container(
            width: 4,
            height: 20,
            decoration: BoxDecoration(
              color: cs.primary,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(width: 10),
          Icon(icon, size: 18, color: cs.primary),
          const SizedBox(width: 8),
          Text(
            title,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w900,
              color: cs.onSurface,
            ),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // Menu Item
  // ============================================================
  Widget _menuItem({
    required String title,
    required String subtitle,
    required IconData icon,
    required Color color,
    required VoidCallback onTap,
  }) {
    final cs = _cs;

    return Material(
      color: cs.surface,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: cs.outlineVariant.withValues(alpha: .5)),
          ),
          child: Row(
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: .12),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(icon, color: color, size: 23),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w800,
                        color: cs.onSurface,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w500,
                        color: cs.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                Icons.arrow_forward_ios_rounded,
                size: 14,
                color: cs.onSurfaceVariant.withValues(alpha: .6),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
