import 'dart:async';
import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';

import '../core/constants.dart';
import '../core/app_strings.dart';
import '../core/app_locale.dart';
import '../core/session_manager.dart';
import '../core/tracking_manager.dart';
import '../core/wishlist_notifier.dart';
import '../models/ad_model.dart';
import '../models/product_model.dart';
import '../services/chat_service.dart';
import '../services/home_service.dart';
import '../services/notification_service.dart';
import '../services/profile_service.dart';
import '../theme/app_colors.dart';
import '../theme/app_radius.dart';
import '../widgets/common/app_error.dart';
import '../widgets/common/app_side_drawer.dart';
import '../widgets/home/ad_carousel.dart';
import '../widgets/home/elegant_greeting_card.dart';
import '../widgets/home/featured_service_card.dart';
import '../widgets/home/home_skeleton.dart';
import '../widgets/home/simple_footer.dart';
import 'admin_screen.dart';
import 'admin_settings_screen.dart';
import 'conversations_screen.dart';
import 'delivery_screen.dart';
import 'flexy_screen.dart';
import 'installment_screen.dart';
import 'login_screen.dart';
import 'notifications_screen.dart';
import 'orders_screen.dart';
import 'product_details_screen.dart';
import 'profile_screen.dart';
import 'repair_screen.dart';
import 'search_screen.dart';
import 'settings_screen.dart';
import 'social_feed_screen.dart';
import 'store_hub_screen.dart';
import 'wishlist_screen.dart';
import 'payment_screen.dart';

import 'package:test_flutter/widgets/common/safe_row.dart';
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with WidgetsBindingObserver {
  // ============================================================
  // State
  // ============================================================
  Map<String, dynamic>? _user;
  List<AdModel> _ads = [];
  List<ProductModel> _featured = [];

  bool _firstLoad = true;
  String? _error;

  int _unreadNotifs = 0;
  int _unreadMessages = 0;

  bool _servicesExpanded = false;

  Timer? _pollTimer;

  // Footer
  bool _footerOpen = false;
  Timer? _footerTimer;
  DateTime? _lastFooterTime;
  static const Duration _footerCooldown = Duration(seconds: 5);
  static const Duration _footerDuration = Duration(seconds: 3);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _load();
    _startPolling();

    WishlistNotifier.instance.addListener(_onWishlistChanged);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _pollTimer?.cancel();
    _footerTimer?.cancel();
    WishlistNotifier.instance.removeListener(_onWishlistChanged);
    super.dispose();
  }

  void _onWishlistChanged() {
    if (mounted) setState(() {});
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _refreshBadges();
    }
  }

  // ============================================================
  // Theme
  // ============================================================
  ColorScheme get _cs => Theme.of(context).colorScheme;
  bool get _isDark => Theme.of(context).brightness == Brightness.dark;
  Color get _textPrimary => _cs.onSurface;
  Color get _textSecondary => _cs.onSurfaceVariant;
  Color get _textHint => _cs.onSurfaceVariant.withValues(alpha: .55);
  Color get _border => _cs.outlineVariant.withValues(alpha: .5);

  // ============================================================
  // Polling
  // ============================================================
  void _startPolling() {
    _pollTimer?.cancel();
    _pollTimer = Timer.periodic(
      const Duration(seconds: 30),
      (_) => _refreshBadges(),
    );
  }

  Future<void> _refreshBadges() async {
    if (!mounted || _user == null) return;
    if (AppConstants.serverUrl.isEmpty) return;

    try {
      final results = await Future.wait([
        NotificationService.fetchUnreadCount(),
        ChatService.fetchUnreadCount(),
      ]);

      if (!mounted) return;
      final notifs = results[0];
      final msgs = results[1];

      if (notifs != _unreadNotifs || msgs != _unreadMessages) {
        setState(() {
          _unreadNotifs = notifs;
          _unreadMessages = msgs;
        });
      }
    } catch (_) {}
  }

  // ============================================================
  // Load
  // ============================================================
  Future<void> _load({bool silent = false}) async {
    if (!silent) {
      setState(() {
        _firstLoad = _ads.isEmpty && _featured.isEmpty;
        _error = null;
      });
    }

    final u = await SessionManager.getUser();
    if (!mounted) return;
    if (u == null) {
      _goLogin();
      return;
    }
    if (!silent) setState(() => _user = u);

    if (AppConstants.serverUrl.isEmpty) {
      if (!mounted) return;
      setState(() {
        _firstLoad = false;
        _error = AppStrings.t(
          'تعذّر الاتصال بالخادم',
          'Could not connect to the server',
          'Impossible de se connecter au serveur',
        );
      });
      return;
    }

    final results = await Future.wait([
      HomeService.fetchAds(),
      HomeService.fetchFeaturedProducts(),
      NotificationService.fetchUnreadCount(),
      ChatService.fetchUnreadCount(),
      ProfileService.fetchProfile(),
    ]);

    if (!mounted) return;

    final newAds = results[0] as List<AdModel>;
    final newFeatured = results[1] as List<ProductModel>;
    final notifs = results[2] as int;
    final msgs = results[3] as int;
    final profile = results[4] as Map<String, dynamic>?;

    setState(() {
      if (newAds.isNotEmpty || _firstLoad) _ads = newAds;
      if (newFeatured.isNotEmpty || _firstLoad) _featured = newFeatured;

      _unreadNotifs = notifs;
      _unreadMessages = msgs;
      _firstLoad = false;

      if (profile != null) {
        _user = {
          ...(_user ?? {}),
          'id': profile['id'] ?? _user?['id'],
          'name': profile['name'] ?? _user?['name'] ?? '',
          'phone': profile['phone'] ?? _user?['phone'] ?? '',
          'avatar_url': profile['avatar_url'] ?? '',
          'is_verified':
              profile['is_verified'] == 1 || profile['is_verified'] == true,
          'role': profile['role'] ?? _user?['role'] ?? 'user',
          'company': profile['company_name'] ?? _user?['company'] ?? '',
        };
      }
    });

    if (!silent) {
      TrackingManager.trackScreen('HomeScreen');
      TrackingManager.startSession();
    }
  }

  Future<void> _onRefresh() async {
    await _load(silent: true);
    await WishlistNotifier.instance.load(force: true);
  }

  // ============================================================
  // Logout
  // ============================================================
  Future<void> _logout() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.xl),
        ),
        title: Text(
          AppStrings.t('تسجيل الخروج', 'Sign out', 'Déconnexion'),
          style: const TextStyle(fontWeight: FontWeight.w900),
        ),
        content: Text(
          AppStrings.t(
            'هل أنت متأكد من تسجيل الخروج؟',
            'Are you sure you want to sign out?',
            'Voulez-vous vraiment vous déconnecter ?',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(AppStrings.t('إلغاء', 'Cancel', 'Annuler')),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: _cs.error),
            child: Text(AppStrings.t('خروج', 'Sign out', 'Quitter')),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    _pollTimer?.cancel();
    _footerTimer?.cancel();
    await TrackingManager.trackLogout();
    await TrackingManager.endSession();
    TrackingManager.reset();
    NotificationService.reset();
    WishlistNotifier.instance.clear();
    await SessionManager.logout();
    if (!mounted) return;
    _goLogin();
  }

  void _goLogin() {
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (_) => const LoginScreen()),
    );
  }

  // ============================================================
  // Footer
  // ============================================================
  void _unfoldFooter() {
    if (_footerOpen) return;

    final now = DateTime.now();
    if (_lastFooterTime != null &&
        now.difference(_lastFooterTime!) < _footerCooldown) {
      return;
    }
    _lastFooterTime = now;

    setState(() => _footerOpen = true);

    _footerTimer?.cancel();
    _footerTimer = Timer(_footerDuration, () {
      if (!mounted) return;
      setState(() => _footerOpen = false);
    });
  }

  bool _onScrollNotification(ScrollNotification notification) {
    if (notification is ScrollEndNotification) {
      final metrics = notification.metrics;
      final max = metrics.maxScrollExtent;
      final current = metrics.pixels;

      if (max > 100 && current >= max - 15) {
        _unfoldFooter();
      }
    }
    return false;
  }

  // ============================================================
  // Navigation
  // ============================================================
  void _openStore() {
    TrackingManager.trackClick('home_store', 'Store', 'HomeScreen');
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const StoreHubScreen()),
    );
  }

  void _openRepair() {
    TrackingManager.trackClick('home_repair', 'Repair', 'HomeScreen');
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const RepairScreen()),
    );
  }

  void _openOrders() {
    TrackingManager.trackClick('home_orders', 'Orders', 'HomeScreen');
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const OrdersScreen()),
    );
  }

  void _openSettings() {
    TrackingManager.trackClick('home_settings', 'Settings', 'HomeScreen');
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const SettingsScreen()),
    );
  }

  void _openAdminSettings() {
    TrackingManager.trackClick(
      'home_admin_settings',
      'Admin Settings',
      'HomeScreen',
    );
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const AdminSettingsScreen()),
    );
  }

  void _openAdminDashboard() {
    TrackingManager.trackClick(
      'home_admin_dashboard',
      'Admin Dashboard',
      'HomeScreen',
    );
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const AdminScreen()),
    ).then((_) => _load(silent: true));
  }

  void _openFlexy() {
    TrackingManager.trackClick('home_flexy', 'Flexy', 'HomeScreen');
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const FlexyScreen()),
    ).then((_) => _load(silent: true));
  }

  void _openPayment() {
    TrackingManager.trackClick('home_payment', 'Payment', 'HomeScreen');
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const PaymentScreen()),
    ).then((_) => _load(silent: true));
  }

  void _openInstallment() {
    TrackingManager.trackClick('home_installment', 'Installment', 'HomeScreen');
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const InstallmentScreen()),
    ).then((_) => _load(silent: true));
  }

  void _openDelivery() {
    TrackingManager.trackClick('home_delivery', 'Delivery', 'HomeScreen');
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const DeliveryScreen()),
    ).then((_) => _load(silent: true));
  }

  void _openWishlist() {
    TrackingManager.trackClick('home_wishlist', 'Wishlist', 'HomeScreen');
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const WishlistScreen()),
    );
  }

  Future<void> _openProfile() async {
    TrackingManager.trackClick('home_profile', 'Profile', 'HomeScreen');
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const ProfileScreen()),
    );
    if (mounted) _load(silent: true);
  }

  void _openSearch() {
    TrackingManager.trackClick('home_search', 'Search', 'HomeScreen');
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const SearchScreen()),
    );
  }

  Future<void> _openNotifications() async {
    TrackingManager.trackClick(
      'home_notifications',
      'Notifications',
      'HomeScreen',
    );
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const NotificationsScreen()),
    );
    _refreshBadges();
  }

  Future<void> _openSocialFeed() async {
    TrackingManager.trackClick('home_social', 'Social', 'HomeScreen');
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const SocialFeedScreen()),
    );
    if (mounted) _load(silent: true);
  }

  Future<void> _openConversations() async {
    TrackingManager.trackClick('home_conversations', 'Chats', 'HomeScreen');
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const ConversationsScreen()),
    );
    _refreshBadges();
  }

  void _openProduct(ProductModel p) {
    TrackingManager.trackClick('home_product_${p.id}', p.name, 'HomeScreen');
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => ProductDetailsScreen(product: p)),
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
        body: SafeArea(
          bottom: false,
          child: Stack(children: [_buildMainBody()]),
        ),
      ),
    );
  }

  Widget _buildMainBody() {
    if (_error != null && _ads.isEmpty && _featured.isEmpty) {
      return Column(
        children: [
          _topBar(_user?['is_verified'] == true),
          Expanded(
            child: RefreshIndicator(
              color: _cs.primary,
              onRefresh: _onRefresh,
              child: ListView(
                children: [
                  const SizedBox(height: 100),
                  AppError(message: _error!, onRetry: () => _load()),
                ],
              ),
            ),
          ),
        ],
      );
    }

    if (_firstLoad) {
      return Column(
        children: [
          _topBar(_user?['is_verified'] == true),
          const Expanded(child: HomeSkeleton()),
        ],
      );
    }

    final isAdmin = _user?['role'] == 'admin';
    final isVerified = _user?['is_verified'] == true;

    return Column(
      children: [
        _topBar(isVerified),
        Expanded(
          child: RefreshIndicator(
            color: _cs.primary,
            onRefresh: _onRefresh,
            child: NotificationListener<ScrollNotification>(
              onNotification: _onScrollNotification,
              child: _buildContent(isAdmin, isVerified),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildContent(bool isAdmin, bool isVerified) {
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.only(bottom: 0),
      children: [
        const SizedBox(height: 8),

        // 1️⃣ البطاقة الترحيبية
        ElegantGreetingCard(
          name: _user?['name']?.toString() ?? '',
          avatarUrl: _user?['avatar_url']?.toString(),
          isVerified: isVerified,
          isAdmin: isAdmin,
          onProfileTap: _openProfile,
          onImageTap: _openSocialFeed,
          onVideoTap: _openSocialFeed,
          onPostTap: _openSocialFeed,
        ),
        const SizedBox(height: 16),

        // 2️⃣ البحث
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: _buildSearchField(),
        ),
        const SizedBox(height: 20),

        // 3️⃣ الإعلانات
        if (_ads.isNotEmpty) ...[
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
            child: _sectionHeader(
              AppStrings.t('عروض وإعلانات', 'Offers & Ads', 'Offres et pubs'),
              Icons.campaign_rounded,
              _cs.tertiary,
            ),
          ),
          AdCarousel(ads: _ads),
          const SizedBox(height: 24),
        ],

        // 4️⃣ الخدمات — قابل للطي
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: _buildCollapsibleServices(),
        ),
        const SizedBox(height: 24),

        // 5️⃣ العروض المميزة
        if (_featured.isNotEmpty) ...[
          _buildFeaturedHeader(),
          const SizedBox(height: 12),
          _buildFeaturedProducts(),
          const SizedBox(height: 24),
        ],

        // 6️⃣ Footer
        AnimatedSize(
          duration: const Duration(milliseconds: 450),
          curve: Curves.easeOutCubic,
          alignment: Alignment.topCenter,
          child: _footerOpen
              ? const SimpleFooter()
              : const SizedBox(width: double.infinity, height: 0),
        ),

        const SizedBox(height: 16),
      ],
    );
  }

  // ============================================================
  // Section Header
  // ============================================================
  Widget _sectionHeader(String title, IconData icon, Color color) {
    return SafeRow(
      children: [
        Container(
          width: 4,
          height: 22,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(2),
          ),
        ),
        const SizedBox(width: 10),
        Icon(icon, size: 18, color: color),
        const SizedBox(width: 6),
        Text(
          title,
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w900,
            color: _textPrimary,
          ),
        ),
      ],
    );
  }

  // ============================================================
  // Collapsible Services
  // ============================================================
  Widget _buildCollapsibleServices() {
    return Column(
      children: [
        Material(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(AppRadius.lg),
          child: InkWell(
            borderRadius: BorderRadius.circular(AppRadius.lg),
            onTap: () => setState(() => _servicesExpanded = !_servicesExpanded),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              decoration: BoxDecoration(
                color: _cs.surface,
                borderRadius: BorderRadius.circular(AppRadius.lg),
                border: Border.all(
                  color: _servicesExpanded
                      ? _cs.primary.withValues(alpha: .35)
                      : _border,
                  width: _servicesExpanded ? 1.5 : 1,
                ),
              ),
              child: Row(
                children: [
                  Container(
                    width: 4,
                    height: 22,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          _cs.primary,
                          _cs.primary.withValues(alpha: .6),
                        ],
                      ),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          AppStrings.t('الخدمات', 'Services', 'Services'),
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w900,
                            color: _textPrimary,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          _servicesExpanded
                              ? AppStrings.t(
                                  '6 خدمات متاحة',
                                  '6 services available',
                                  '6 services disponibles',
                                )
                              : AppStrings.t(
                                  'اضغط لعرض الخدمات',
                                  'Tap to view services',
                                  'Appuyez pour voir les services',
                                ),
                          style: TextStyle(
                            fontSize: 11,
                            color: _textSecondary,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: _cs.primary.withValues(alpha: .12),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      '6',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        color: _cs.primary,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  AnimatedRotation(
                    turns: _servicesExpanded ? 0.5 : 0,
                    duration: const Duration(milliseconds: 300),
                    curve: Curves.easeInOut,
                    child: Container(
                      width: 28,
                      height: 28,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: _servicesExpanded
                            ? _cs.primary.withValues(alpha: .12)
                            : _cs.surfaceContainerHighest,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        Icons.keyboard_arrow_down_rounded,
                        size: 20,
                        color: _servicesExpanded ? _cs.primary : _textHint,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),

        AnimatedSize(
          duration: const Duration(milliseconds: 400),
          curve: Curves.easeInOutCubic,
          alignment: Alignment.topCenter,
          child: _servicesExpanded
              ? Padding(
                  padding: const EdgeInsets.only(top: 14),
                  child: GridView(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    // ارتفاع ثابت بدل childAspectRatio: النسبة تُنتج بطاقات
                    // أقصر من محتواها على الشاشات الضيقة (Overflow).
                    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2,
                      crossAxisSpacing: 12,
                      mainAxisSpacing: 12,
                      mainAxisExtent: 130,
                    ),
                    children: [
                      FeaturedServiceCard(
                        title: AppStrings.t('المتجر', 'Store', 'Boutique'),
                        subtitle: AppStrings.t(
                          'تصفّح المنتجات',
                          'Browse products',
                          'Parcourir',
                        ),
                        icon: Icons.shopping_bag_rounded,
                        color: AppColors.store,
                        onTap: _openStore,
                      ),
                      FeaturedServiceCard(
                        title: AppStrings.t('الصيانة', 'Repair', 'Réparation'),
                        subtitle: AppStrings.t(
                          'صيانة أجهزتك',
                          'Repair devices',
                          'Réparer',
                        ),
                        icon: Icons.build_circle_rounded,
                        color: AppColors.repair,
                        onTap: _openRepair,
                      ),
                      FeaturedServiceCard(
                        title: AppStrings.t('التوصيل', 'Delivery', 'Livraison'),
                        subtitle: AppStrings.t(
                          'نوصّل طلبك',
                          'We deliver',
                          'Livrer',
                        ),
                        icon: Icons.delivery_dining_rounded,
                        color: const Color(0xFF26A69A),
                        onTap: _openDelivery,
                        badge: true,
                        badgeText: AppStrings.t('سريع', 'Fast', 'Rapide'),
                      ),
                      FeaturedServiceCard(
                        title: AppStrings.t(
                          'الدفع الإلكتروني',
                          'E-Payment',
                          'Paiement en ligne',
                        ),
                        subtitle: AppStrings.t(
                          'ادفع بسهولة',
                          'Pay easily',
                          'Payer facilement',
                        ),
                        icon: Icons.account_balance_wallet_rounded,
                        color: const Color(0xFF7E57C2),
                        onTap: _openPayment,
                        badge: true,
                        badgeText: AppStrings.t('جديد', 'New', 'Nouveau'),
                      ),
                      FeaturedServiceCard(
                        title: AppStrings.t('فليكسي', 'Flexy', 'Flexy'),
                        subtitle: AppStrings.t(
                          'شحن رصيدك',
                          'Recharge balance',
                          'Recharger',
                        ),
                        icon: Icons.sim_card_rounded,
                        color: AppColors.flexy,
                        onTap: _openFlexy,
                      ),
                      FeaturedServiceCard(
                        title: AppStrings.t(
                          'التقسيط',
                          'Installment',
                          'Échelonné',
                        ),
                        subtitle: AppStrings.t(
                          'قسّم مشترياتك',
                          'Split purchases',
                          'Échelonner',
                        ),
                        icon: Icons.calendar_month_rounded,
                        color: const Color(0xFFBA68C8),
                        onTap: _openInstallment,
                        badge: true,
                        badgeText: AppStrings.t('جديد', 'New', 'Nouveau'),
                      ),
                    ],
                  ),
                )
              : const SizedBox(width: double.infinity, height: 0),
        ),
      ],
    );
  }

  // ============================================================
  // Search Field
  // ============================================================
  Widget _buildSearchField() {
    return Material(
      color: _cs.surface,
      borderRadius: BorderRadius.circular(AppRadius.lg),
      child: InkWell(
        borderRadius: BorderRadius.circular(AppRadius.lg),
        onTap: _openSearch,
        child: Container(
          height: 52,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppRadius.lg),
            border: Border.all(color: _border),
          ),
          child: Row(
            children: [
              Container(
                width: 34,
                height: 34,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: _cs.primary.withValues(alpha: .12),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(Icons.search_rounded, color: _cs.primary, size: 20),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  AppStrings.t(
                    'ابحث عن منتج، خدمة، أو مستخدم...',
                    'Search for a product, service, or user...',
                    'Rechercher un produit, service ou utilisateur...',
                  ),
                  style: TextStyle(
                    fontSize: 13.5,
                    color: _textHint,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
              Icon(Icons.tune_rounded, color: _textHint, size: 18),
            ],
          ),
        ),
      ),
    );
  }

  // ============================================================
  // Top Bar
  // ============================================================
  Widget _topBar(bool isVerified) {
    return Container(
      color: _cs.surface,
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 8),
      child: Row(
        textDirection: Directionality.of(context),
        children: [
          _iconButton(
            icon: Icons.menu_rounded,
            badgeCount: 0,
            onTap: () => AppSideDrawer.show(context),
          ),
          const SizedBox(width: 6),
          _iconButton(
            icon: Icons.notifications_none_rounded,
            badgeCount: _unreadNotifs,
            onTap: _openNotifications,
          ),
          const SizedBox(width: 6),
          _iconButton(
            icon: Icons.forum_rounded,
            badgeCount: _unreadMessages,
            onTap: _openConversations,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                Flexible(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          Flexible(
                            child: Text(
                              'Rani Hna',
                              textAlign: TextAlign.right,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w900,
                                color: _textPrimary,
                              ),
                            ),
                          ),
                          if (isVerified) ...[
                            const SizedBox(width: 4),
                            Icon(
                              Icons.verified_rounded,
                              color: _cs.primary,
                              size: 13,
                            ),
                          ],
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: _cs.surface,
                    borderRadius: BorderRadius.circular(AppRadius.md),
                    border: Border.all(color: _border),
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(AppRadius.sm),
                    child: Image.asset(
                      'assets/images/logo.png',
                      width: 34,
                      height: 34,
                      fit: BoxFit.contain,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _iconButton({
    required IconData icon,
    required int badgeCount,
    required VoidCallback onTap,
  }) {
    return Material(
      color: _cs.surface,
      borderRadius: BorderRadius.circular(AppRadius.md),
      child: InkWell(
        borderRadius: BorderRadius.circular(AppRadius.md),
        onTap: onTap,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Container(
              width: 40,
              height: 40,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(AppRadius.md),
                border: Border.all(color: _border),
              ),
              child: Icon(icon, size: 20, color: _cs.onSurface),
            ),
            if (badgeCount > 0)
              Positioned(
                top: -4,
                right: -4,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 5,
                    vertical: 1,
                  ),
                  constraints: const BoxConstraints(minWidth: 18),
                  decoration: BoxDecoration(
                    color: _cs.error,
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(color: _cs.surface, width: 1.5),
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    badgeCount > 99
                        ? '99+'
                        : badgeCount > 9
                        ? '9+'
                        : '$badgeCount',
                    style: TextStyle(
                      color: _cs.onError,
                      fontSize: 9,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  // ============================================================
  // Featured Header
  // ============================================================
  Widget _buildFeaturedHeader() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: SafeRow(
        children: [
          Container(
            width: 4,
            height: 22,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: _isDark
                    ? [const Color(0xFFFFB74D), const Color(0xFFF57C00)]
                    : [Colors.amber.shade600, Colors.orange.shade700],
              ),
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(width: 10),
          Icon(
            Icons.star_rounded,
            size: 18,
            color: _isDark ? const Color(0xFFFFB74D) : const Color(0xFFF57C00),
          ),
          const SizedBox(width: 6),
          Text(
            AppStrings.t(
              'العروض المميزة',
              'Featured offers',
              'Offres en vedette',
            ),
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w900,
              color: _textPrimary,
            ),
          ),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
            decoration: BoxDecoration(
              color: _cs.tertiary.withValues(alpha: .15),
              borderRadius: BorderRadius.circular(999),
            ),
            child: Text(
              '${_featured.length}',
              style: TextStyle(
                color: _cs.tertiary,
                fontSize: 10,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          const Spacer(),
          TextButton(
            onPressed: _openStore,
            style: TextButton.styleFrom(
              foregroundColor: _cs.primary,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              minimumSize: Size.zero,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Flexible(child: Text(
                  AppStrings.t('عرض الكل', 'View all', 'Voir tout'), maxLines: 1, overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                )),
                const SizedBox(width: 2),
                const Icon(Icons.chevron_left_rounded, size: 16),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // Featured Products
  // ============================================================
  Widget _buildFeaturedProducts() {
    return SizedBox(
      height: 268,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.symmetric(horizontal: 16),
        itemCount: _featured.length,
        separatorBuilder: (_, __) => const SizedBox(width: 12),
        itemBuilder: (_, i) {
          final p = _featured[i];
          return _FeaturedProductCard(product: p, onTap: () => _openProduct(p));
        },
      ),
    );
  }
}

// ============================================================
// Featured Product Card
// ============================================================
class _FeaturedProductCard extends StatelessWidget {
  final ProductModel product;
  final VoidCallback onTap;

  const _FeaturedProductCard({required this.product, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isFav = WishlistNotifier.instance.isFavorite(product.id);

    return Directionality(
      textDirection: AppLocaleController.instance.direction,
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          width: 175,
          decoration: BoxDecoration(
            color: cs.surface,
            borderRadius: BorderRadius.circular(AppRadius.lg),
            border: Border.all(color: cs.outlineVariant.withValues(alpha: .5)),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(AppRadius.lg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _buildImageSection(context, isDark, isFav),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(10, 10, 10, 10),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SizedBox(
                          height: 34,
                          child: Text(
                            product.name,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                              color: cs.onSurface,
                              height: 1.3,
                            ),
                          ),
                        ),
                        const Spacer(),
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                '${product.price.toStringAsFixed(0)} DA',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w900,
                                  color: cs.primary,
                                  letterSpacing: 0.2,
                                ),
                              ),
                            ),
                            Container(
                              width: 28,
                              height: 28,
                              decoration: BoxDecoration(
                                color: cs.primary,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              alignment: Alignment.center,
                              child: Icon(
                                Icons.arrow_forward_rounded,
                                color: cs.onPrimary,
                                size: 15,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildImageSection(BuildContext context, bool isDark, bool isFav) {
    final cs = Theme.of(context).colorScheme;

    return SizedBox(
      height: 140,
      child: Stack(
        fit: StackFit.expand,
        children: [
          product.imageUrl.isEmpty
              ? Container(
                  color: cs.surfaceContainerHighest,
                  alignment: Alignment.center,
                  child: Icon(
                    Icons.image_outlined,
                    size: 36,
                    color: cs.onSurfaceVariant.withValues(alpha: .55),
                  ),
                )
              : CachedNetworkImage(
                  imageUrl: product.imageUrl,
                  fit: BoxFit.cover,
                  placeholder: (_, __) => Container(
                    color: cs.surfaceContainerHighest,
                    alignment: Alignment.center,
                    child: const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                  ),
                  errorWidget: (_, __, ___) => Container(
                    color: cs.surfaceContainerHighest,
                    alignment: Alignment.center,
                    child: Icon(
                      Icons.image_not_supported_outlined,
                      size: 32,
                      color: cs.onSurfaceVariant.withValues(alpha: .55),
                    ),
                  ),
                ),

          // Gradient bottom
          Positioned(
            bottom: 0,
            left: 0,
            right: 0,
            height: 40,
            child: Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.transparent,
                    Colors.black.withValues(alpha: 0.15),
                  ],
                ),
              ),
            ),
          ),

          // Featured badge
          if (product.isFeatured)
            Positioned(
              top: 8,
              right: 8,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: isDark
                        ? [const Color(0xFFFFB74D), const Color(0xFFF57C00)]
                        : [Colors.amber.shade500, Colors.orange.shade600],
                  ),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.star_rounded,
                      color: Colors.white,
                      size: 10,
                    ),
                    const SizedBox(width: 2),
                    Flexible(child: Text(
                      AppStrings.t('مميز', 'Featured', 'À la une'), maxLines: 1, overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 9,
                        fontWeight: FontWeight.w800,
                      ),
                    )),
                  ],
                ),
              ),
            ),

          // Out of stock
          if (!product.inStock)
            Positioned(
              top: 8,
              left: 8,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                decoration: BoxDecoration(
                  color: cs.error,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  AppStrings.t('نفذ', 'Out', 'Épuisé'),
                  style: TextStyle(
                    color: cs.onError,
                    fontSize: 9,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ),

          // Wishlist heart
          Positioned(
            bottom: 8,
            left: 8,
            child: Material(
              color: cs.surface.withValues(alpha: .95),
              shape: const CircleBorder(),
              child: InkWell(
                customBorder: const CircleBorder(),
                onTap: () async {
                  await WishlistNotifier.instance.toggle(product.id);
                },
                child: Padding(
                  padding: const EdgeInsets.all(6),
                  child: Icon(
                    isFav
                        ? Icons.favorite_rounded
                        : Icons.favorite_border_rounded,
                    color: isFav ? cs.error : cs.onSurfaceVariant,
                    size: 16,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
