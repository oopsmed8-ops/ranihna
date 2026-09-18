import 'dart:async';
import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../core/constants.dart';
import '../core/session_manager.dart';
import '../core/tracking_manager.dart';
import '../models/ad_model.dart';
import '../models/product_model.dart';
import '../services/chat_service.dart';
import '../services/home_service.dart';
import '../services/notification_service.dart';
import '../services/profile_service.dart';
import '../theme/app_colors.dart';
import '../theme/app_radius.dart';
import '../theme/app_shadows.dart';
import '../theme/app_text_styles.dart';
import '../widgets/admin/draggable_admin_button.dart';
import '../widgets/common/app_error.dart';
import '../widgets/common/section_header.dart';
import '../widgets/home/ad_carousel.dart';
import '../widgets/home/featured_service_card.dart';
import '../widgets/home/greeting_header.dart';
import '../widgets/home/home_skeleton.dart';
import '../widgets/home/simple_footer.dart';
import '../widgets/home/social_banner.dart';
import '../widgets/home/small_service_tile.dart';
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

  Timer? _pollTimer;

  // Footer
  bool _footerOpen = false;
  Timer? _footerTimer;
  DateTime? _lastFooterTime;
  static const Duration _footerCooldown = Duration(seconds: 5);
  static const Duration _footerDuration = Duration(seconds: 3);

  // ============================================================
  // Lifecycle
  // ============================================================
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _load();
    _startPolling();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _pollTimer?.cancel();
    _footerTimer?.cancel();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _refreshBadges();
    }
  }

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
        _error = 'تعذّر الاتصال بالخادم';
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
          'is_verified': profile['is_verified'] == 1 ||
              profile['is_verified'] == true,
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
        title: const Text('تسجيل الخروج'),
        content: const Text('هل أنت متأكد من تسجيل الخروج؟'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('إلغاء'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: AppColors.error),
            child: const Text('خروج'),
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
    TrackingManager.trackClick('home_store', 'المتاجر', 'HomeScreen');
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const StoreHubScreen()),
    );
  }

  void _openRepair() {
    TrackingManager.trackClick('home_repair', 'التصليح', 'HomeScreen');
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const RepairScreen()),
    );
  }

  void _openOrders() {
    TrackingManager.trackClick('home_orders', 'طلباتي', 'HomeScreen');
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const OrdersScreen()),
    );
  }

  void _openSettings() {
    TrackingManager.trackClick('home_settings', 'الإعدادات', 'HomeScreen');
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const SettingsScreen()),
    );
  }

  void _openAdminSettings() {
    TrackingManager.trackClick(
        'home_admin_settings', 'إعدادات التطبيق', 'HomeScreen');
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const AdminSettingsScreen()),
    );
  }

  // ✅ لوحة تحكم الأدمن الرئيسية
  void _openAdminDashboard() {
    TrackingManager.trackClick(
        'home_admin_dashboard', 'لوحة التحكم', 'HomeScreen');
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const AdminScreen()),
    ).then((_) => _load(silent: true));
  }

  // ✅ فليكسي
  void _openFlexy() {
    TrackingManager.trackClick('home_flexy', 'فليكسي', 'HomeScreen');
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const FlexyScreen()),
    ).then((_) => _load(silent: true));
  }

  // ✅ التقسيط
  void _openInstallment() {
    TrackingManager.trackClick('home_installment', 'التقسيط', 'HomeScreen');
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const InstallmentScreen()),
    ).then((_) => _load(silent: true));
  }

  // ✅ التوصيل
  void _openDelivery() {
    TrackingManager.trackClick('home_delivery', 'التوصيل', 'HomeScreen');
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const DeliveryScreen()),
    ).then((_) => _load(silent: true));
  }

  void _openWishlist() {
    TrackingManager.trackClick('home_wishlist', 'المفضلة', 'HomeScreen');
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const WishlistScreen()),
    );
  }

  Future<void> _openProfile() async {
    TrackingManager.trackClick('home_profile', 'الملف الشخصي', 'HomeScreen');
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const ProfileScreen()),
    );
    if (mounted) _load(silent: true);
  }

  void _openSearch() {
    TrackingManager.trackClick('home_search', 'البحث', 'HomeScreen');
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const SearchScreen()),
    );
  }

  Future<void> _openNotifications() async {
    TrackingManager.trackClick(
        'home_notifications', 'الإشعارات', 'HomeScreen');
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const NotificationsScreen()),
    );
    _refreshBadges();
  }

  Future<void> _openSocialFeed() async {
    TrackingManager.trackClick(
        'home_social', 'الجانب الاجتماعي', 'HomeScreen');
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const SocialFeedScreen()),
    );
    if (mounted) _load(silent: true);
  }

  Future<void> _openConversations() async {
    TrackingManager.trackClick(
        'home_conversations', 'الدردشات', 'HomeScreen');
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const ConversationsScreen()),
    );
    _refreshBadges();
  }

  void _comingSoon(String name) {
    TrackingManager.trackClick('home_$name', name, 'HomeScreen');
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('🚧 $name — قريباً'),
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 2),
      ),
    );
  }

  void _openProduct(ProductModel p) {
    TrackingManager.trackClick(
        'home_product_${p.id}', p.name, 'HomeScreen');
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ProductDetailsScreen(product: p),
      ),
    );
  }

  // ============================================================
  // Build
  // ============================================================
  @override
  Widget build(BuildContext context) {
    final isAdmin = _user?['role'] == 'admin';

    return Scaffold(
      backgroundColor: AppColors.bg,
      body: SafeArea(
        bottom: false,
        child: Stack(
          children: [
            _buildMainBody(),

            // ✅ زر الأدمن العائم — للأدمن فقط
            if (isAdmin)
              DraggableAdminButton(
                onTap: _openAdminDashboard,
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildMainBody() {
    // خطأ + لا بيانات
    if (_error != null && _ads.isEmpty && _featured.isEmpty) {
      return Column(
        children: [
          _topBar(_user?['is_verified'] == true),
          Expanded(
            child: RefreshIndicator(
              color: AppColors.primary,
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

    // أول تحميل → Skeleton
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
            color: AppColors.primary,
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

        // Greeting
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: GreetingHeader(
            name: _user?['name'] ?? '',
            company: _user?['company'] ?? '',
            isAdmin: isAdmin,
            isVerified: isVerified,
          ),
        ),
        const SizedBox(height: 14),

        // Search
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: _buildSearchField(),
        ),
        const SizedBox(height: 20),

        // Ads
        if (_ads.isNotEmpty) ...[
          const SectionHeader(title: '📢 إعلانات'),
          AdCarousel(ads: _ads),
          const SizedBox(height: 20),
        ],

        // Social Banner
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: SocialBanner(
            userName: _user?['name'] ?? '',
            userAvatar: _user?['avatar_url'] ?? '',
            userVerified: isVerified,
            onTap: _openSocialFeed,
          ),
        ),
        const SizedBox(height: 24),

        // Services
        const SectionHeader(title: '🛠️ الخدمات'),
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
              FeaturedServiceCard(
                title: 'المتجر',
                subtitle: 'تصفّح المنتجات',
                icon: Icons.shopping_bag_rounded,
                color: AppColors.store,
                onTap: _openStore,
              ),
              FeaturedServiceCard(
                title: 'التصليح',
                subtitle: 'صيانة أجهزتك',
                icon: Icons.build_circle_rounded,
                color: AppColors.repair,
                onTap: _openRepair,
              ),
              FeaturedServiceCard(
                title: 'الطلبات',
                subtitle: 'تابع طلباتك',
                icon: Icons.receipt_long_rounded,
                color: AppColors.orders,
                onTap: _openOrders,
              ),
              FeaturedServiceCard(
                title: 'التوصيل',
                subtitle: 'نوصّل طلبك',
                icon: Icons.delivery_dining_rounded,
                color: const Color(0xFF26A69A),
                onTap: _openDelivery,
                badge: true,
                badgeText: 'سريع',
              ),
              FeaturedServiceCard(
                title: 'الدفع الإلكتروني',
                subtitle: 'ادفع بسهولة',
                icon: Icons.account_balance_wallet_rounded,
                color: const Color(0xFF7E57C2),
                onTap: () => _comingSoon('الدفع الإلكتروني'),
                badge: true,
                badgeText: 'آمن',
              ),
              FeaturedServiceCard(
                title: 'فليكسي',
                subtitle: 'شحن رصيدك',
                icon: Icons.sim_card_rounded,
                color: AppColors.flexy,
                onTap: _openFlexy,
              ),
              FeaturedServiceCard(
                title: 'التقسيط',
                subtitle: 'قسّم مشترياتك',
                icon: Icons.calendar_month_rounded,
                color: const Color(0xFFBA68C8),
                onTap: _openInstallment,
                badge: true,
                badgeText: 'جديد',
              ),
              FeaturedServiceCard(
                title: 'المفضلة',
                subtitle: 'منتجاتك المحفوظة',
                icon: Icons.favorite_rounded,
                color: AppColors.error,
                onTap: _openWishlist,
              ),
            ],
          ),
        ),
        const SizedBox(height: 24),

        // Settings & Support
        const SectionHeader(title: '⚙️ إعدادات ودعم'),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Column(
            children: [
              SmallServiceTile(
                title: 'الملف الشخصي',
                icon: Icons.person_rounded,
                color: AppColors.primary,
                onTap: _openProfile,
              ),
              const SizedBox(height: 8),
              SmallServiceTile(
                title: 'الإعدادات',
                icon: Icons.settings_rounded,
                color: AppColors.settings,
                onTap: _openSettings,
              ),
              const SizedBox(height: 8),
              SmallServiceTile(
                title: 'الدعم',
                icon: Icons.support_agent_rounded,
                color: const Color(0xFF8D6E63),
                onTap: () => _comingSoon('الدعم'),
              ),
              if (isAdmin) ...[
                const SizedBox(height: 8),
                SmallServiceTile(
                  title: 'إعدادات التطبيق',
                  icon: Icons.tune_rounded,
                  color: AppColors.primaryDark,
                  onTap: _openAdminSettings,
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 24),

        // Featured Products
        if (_featured.isNotEmpty) ...[
          _buildFeaturedHeader(),
          const SizedBox(height: 14),
          _buildFeaturedProducts(),
        ],

        // مساحة تنفس أسفل المنتجات
        const SizedBox(height: 24),

        // Footer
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
  // Search Field
  // ============================================================
  Widget _buildSearchField() {
    return Material(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(AppRadius.lg),
      child: InkWell(
        borderRadius: BorderRadius.circular(AppRadius.lg),
        onTap: _openSearch,
        child: Container(
          height: 52,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppRadius.lg),
            boxShadow: AppShadows.soft,
            border: Border.all(
              color: AppColors.border.withValues(alpha: 0.6),
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 34,
                height: 34,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  Icons.search_rounded,
                  color: AppColors.primary,
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Text(
                  'ابحث عن منتج، خدمة، أو مستخدم...',
                  style: TextStyle(
                    fontSize: 13.5,
                    color: AppColors.textHint,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
              const Icon(
                Icons.tune_rounded,
                color: AppColors.textHint,
                size: 18,
              ),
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
    final avatarUrl = _user?['avatar_url']?.toString() ?? '';
    final name = _user?['name']?.toString() ?? '?';

    return Container(
      color: AppColors.bg,
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(AppRadius.md),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.05),
                  blurRadius: 8,
                  offset: const Offset(0, 3),
                ),
              ],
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
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    const Text(
                      'Rani Hna',
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    if (isVerified) ...[
                      const SizedBox(width: 4),
                      const Icon(Icons.verified_rounded,
                          color: AppColors.info, size: 14),
                    ],
                  ],
                ),
                const Text(
                  'كل الخدمات في مكان واحد',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 10.5,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          _iconButtonWithBadge(
            icon: Icons.forum_rounded,
            badgeCount: _unreadMessages,
            color: const Color(0xFF00897B),
            onTap: _openConversations,
          ),
          const SizedBox(width: 6),
          _iconButtonWithBadge(
            icon: Icons.notifications_none_rounded,
            badgeCount: _unreadNotifs,
            onTap: _openNotifications,
          ),
          const SizedBox(width: 8),
          GestureDetector(
            onTap: _openProfile,
            onLongPress: _logout,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: AppColors.primary.withValues(alpha: 0.3),
                      width: 2,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.primary.withValues(alpha: 0.15),
                        blurRadius: 10,
                        offset: const Offset(0, 3),
                      ),
                    ],
                  ),
                  child: ClipOval(
                    child: avatarUrl.isEmpty
                        ? _avatarFallback(name)
                        : CachedNetworkImage(
                            imageUrl: avatarUrl,
                            fit: BoxFit.cover,
                            fadeInDuration:
                                const Duration(milliseconds: 200),
                            placeholder: (_, __) =>
                                _avatarFallback(name),
                            errorWidget: (_, __, ___) =>
                                _avatarFallback(name),
                          ),
                  ),
                ),
                if (isVerified)
                  Positioned(
                    bottom: -1,
                    right: -1,
                    child: Container(
                      padding: const EdgeInsets.all(2),
                      decoration: const BoxDecoration(
                        color: Colors.white,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.verified_rounded,
                        color: AppColors.info,
                        size: 12,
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

  Widget _avatarFallback(String name) {
    return Container(
      color: AppColors.primary,
      alignment: Alignment.center,
      child: Text(
        name.isNotEmpty ? name[0].toUpperCase() : '?',
        style: const TextStyle(
          color: Colors.white,
          fontSize: 16,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  Widget _iconButtonWithBadge({
    required IconData icon,
    required int badgeCount,
    required VoidCallback onTap,
    Color? color,
  }) {
    return Material(
      color: AppColors.surface,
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
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.05),
                    blurRadius: 8,
                    offset: const Offset(0, 3),
                  ),
                ],
              ),
              child: Icon(icon,
                  size: 20, color: color ?? AppColors.textPrimary),
            ),
            if (badgeCount > 0)
              Positioned(
                top: -4,
                right: -4,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 5, vertical: 1),
                  constraints: const BoxConstraints(minWidth: 18),
                  decoration: BoxDecoration(
                    color: AppColors.error,
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(color: Colors.white, width: 1.5),
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    badgeCount > 99
                        ? '99+'
                        : badgeCount > 9
                            ? '9+'
                            : '$badgeCount',
                    style: const TextStyle(
                      color: Colors.white,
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
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Container(
            width: 4,
            height: 22,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Colors.amber.shade600,
                  Colors.orange.shade700,
                ],
              ),
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(width: 10),
          const Text('🔥', style: TextStyle(fontSize: 18)),
          const SizedBox(width: 6),
          Text(
            'العروض المميزة',
            style: AppTextStyles.h3.copyWith(
              fontSize: 16,
              letterSpacing: 0.3,
            ),
          ),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  Colors.amber.shade400,
                  Colors.orange.shade500,
                ],
              ),
              borderRadius: BorderRadius.circular(999),
            ),
            child: Text(
              '${_featured.length}',
              style: const TextStyle(
                color: Colors.white,
                fontSize: 10,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          const Spacer(),
          TextButton(
            onPressed: _openStore,
            style: TextButton.styleFrom(
              foregroundColor: AppColors.primary,
              padding: const EdgeInsets.symmetric(
                  horizontal: 10, vertical: 4),
              minimumSize: Size.zero,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: const [
                Text(
                  'عرض الكل',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                SizedBox(width: 2),
                Icon(Icons.chevron_left_rounded, size: 16),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFeaturedProducts() {
    return SizedBox(
      height: 290,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.symmetric(horizontal: 16),
        itemCount: _featured.length,
        separatorBuilder: (_, __) => const SizedBox(width: 12),
        itemBuilder: (_, i) {
          final p = _featured[i];
          return _FeaturedProductCard(
            product: p,
            onTap: () => _openProduct(p),
          );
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

  const _FeaturedProductCard({
    required this.product,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 180,
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(AppRadius.xl),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.08),
              blurRadius: 16,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Stack(
              children: [
                ClipRRect(
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(AppRadius.xl),
                  ),
                  child: AspectRatio(
                    aspectRatio: 1.1,
                    child: product.imageUrl.isEmpty
                        ? Container(
                            color: AppColors.surfaceAlt,
                            child: const Icon(
                              Icons.image_outlined,
                              size: 40,
                              color: AppColors.textHint,
                            ),
                          )
                        : CachedNetworkImage(
                            imageUrl: product.imageUrl,
                            fit: BoxFit.cover,
                            placeholder: (_, __) => Container(
                              color: AppColors.surfaceAlt,
                            ),
                            errorWidget: (_, __, ___) => Container(
                              color: AppColors.surfaceAlt,
                              child: const Icon(
                                Icons.image_not_supported,
                                color: AppColors.textHint,
                              ),
                            ),
                          ),
                  ),
                ),
                Positioned(
                  top: 8,
                  right: 8,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          Colors.amber.shade400,
                          Colors.orange.shade600,
                        ],
                      ),
                      borderRadius: BorderRadius.circular(999),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.amber.withValues(alpha: 0.4),
                          blurRadius: 8,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: const [
                        Icon(Icons.star_rounded,
                            color: Colors.white, size: 11),
                        SizedBox(width: 3),
                        Text(
                          'مميز',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 9.5,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                if (!product.inStock)
                  Positioned(
                    top: 8,
                    left: 8,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: AppColors.error,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: const Text(
                        'نفذ',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 9,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(10, 10, 10, 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(
                    height: 36,
                    child: Text(
                      product.name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                        height: 1.35,
                      ),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          '${product.price.toStringAsFixed(0)} DA',
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                            color: AppColors.success,
                            letterSpacing: 0.2,
                          ),
                        ),
                      ),
                      Container(
                        width: 26,
                        height: 26,
                        decoration: BoxDecoration(
                          color: AppColors.primary.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        alignment: Alignment.center,
                        child: const Icon(
                          Icons.arrow_forward_rounded,
                          color: AppColors.primary,
                          size: 14,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}