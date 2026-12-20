import 'dart:async';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/app_strings.dart';
import '../../core/app_locale.dart';
import '../../core/session_manager.dart';
import '../../core/tracking_manager.dart';
import '../../services/chat_service.dart';
import '../../services/notification_service.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_radius.dart';
import '../../core/app_navigator.dart';
import '../../screens/admin_screen.dart';
import '../../screens/admin_settings_screen.dart';
import '../../screens/conversations_screen.dart';
import '../../screens/cart_screen.dart';
import '../../screens/delivery_screen.dart';
import '../../screens/flexy_screen.dart';
import '../../screens/home_screen.dart';
import '../../screens/installment_screen.dart';
import '../../screens/login_screen.dart';
import '../../screens/notifications_screen.dart';
import '../../screens/orders_screen.dart';
import '../../screens/payment_screen.dart';
import '../../screens/profile_screen.dart';
import '../../screens/repair_screen.dart';
import '../../screens/search_screen.dart';
import '../../screens/settings_screen.dart';
import '../../screens/social_feed_screen.dart';
import '../../screens/store_hub_screen.dart';
import '../../screens/wishlist_screen.dart';
import '../admin/draggable_admin_button.dart';

import 'package:test_flutter/widgets/common/safe_row.dart';
class AppNavigationObserver extends NavigatorObserver {
  final Set<Route<dynamic>> _popupRoutes = <Route<dynamic>>{};

  void _notifyShell(String? routeName) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      AppNavigationShell.routeChanged(routeName);
      AppNavigationShell.refresh();
    });
  }

  void _popupChangedDeferred(Route<dynamic> route, bool open) {
    if (open) {
      _popupRoutes.add(route);
    } else {
      _popupRoutes.remove(route);
    }
    final value = _popupRoutes.isNotEmpty;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      AppNavigationShell.setPopupOpen(value);
    });
  }

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) {
    if (route is PopupRoute<dynamic>) _popupChangedDeferred(route, true);
    _notifyShell(route.settings.name);
  }

  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) {
    if (route is PopupRoute<dynamic>) _popupChangedDeferred(route, false);
    _notifyShell(previousRoute?.settings.name);
  }

  @override
  void didReplace({Route<dynamic>? newRoute, Route<dynamic>? oldRoute}) {
    if (oldRoute is PopupRoute<dynamic>) _popupChangedDeferred(oldRoute, false);
    if (newRoute is PopupRoute<dynamic>) _popupChangedDeferred(newRoute, true);
    _notifyShell(newRoute?.settings.name);
  }

  @override
  void didRemove(Route<dynamic> route, Route<dynamic>? previousRoute) {
    if (route is PopupRoute<dynamic>) _popupChangedDeferred(route, false);
    _notifyShell(previousRoute?.settings.name);
  }
}

class AppNavigationShell extends StatefulWidget {
  const AppNavigationShell({super.key, required this.child});

  final Widget child;

  static final GlobalKey<_AppNavigationShellState> globalKey =
      GlobalKey<_AppNavigationShellState>();

  static void refresh() => globalKey.currentState?._syncSession();
  static void openDrawer() => globalKey.currentState?._openDrawer();
  static void setAdminButtonVisible(bool value) =>
      globalKey.currentState?._setAdminButtonVisible(value);
  static void setPopupOpen(bool value) =>
      globalKey.currentState?._setPopupOpen(value);
  static void routeChanged(String? name) =>
      globalKey.currentState?._onRouteChanged(name);

  @override
  State<AppNavigationShell> createState() => _AppNavigationShellState();
}

class _AppNavigationShellState extends State<AppNavigationShell>
    with SingleTickerProviderStateMixin {
  // ═══════════════════════════════════════════════════════════════
  // Brand palette — ثابتة (هوية بصرية)
  // ═══════════════════════════════════════════════════════════════
  static const _navy = Color(0xFF061624);
  static const _navy2 = Color(0xFF0B2132);
  static const _gold = Color(0xFFFFC400);
  static const _white = Color(0xFFF8FAFC);
  static const _muted = Color(0xFF91A2AF);

  late final AnimationController _drawerController;
  Timer? _syncDebounce;

  bool _loggedIn = false;
  bool _drawerOpen = false;
  bool _barVisible = true;
  bool _syncing = false;
  bool _popupOpen = false;
  bool _adminSurface = false;
  bool _chromeReady = false;
  bool _barPinned = false;
  bool _adminButtonVisible = true;
  int _selectedIndex = 0;
  int _unreadMessages = 0;
  int _unreadNotifications = 0;
  Map<String, dynamic>? _user;
  double _edgeDrag = 0;

  @override
  void initState() {
    super.initState();
    _drawerController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 280),
      reverseDuration: const Duration(milliseconds: 230),
      value: 0,
    );
    _loadShellPrefs();
    _syncSession();
  }

  @override
  void dispose() {
    _syncDebounce?.cancel();
    _drawerController.dispose();
    super.dispose();
  }

  // ============================================================
  // Theme helpers — تُستخدم في الـ drawer (البطاقات)
  // ============================================================
  ColorScheme get _cs => Theme.of(context).colorScheme;
  bool get _isDark => Theme.of(context).brightness == Brightness.dark;

  // Bottom Bar يبقى داكن/ذهبي في الوضعين (هوية بصرية)
  // Drawer يتكيف حسب الوضع

  Color get _drawerBg =>
      _isDark ? const Color(0xFF0D1117) : const Color(0xFFF7F9FC);

  Color get _drawerCardBg => _isDark ? const Color(0xFF151A21) : Colors.white;

  Color get _drawerCardBorder =>
      _isDark ? const Color(0xFF2A3038) : const Color(0xFFE7ECF2);

  Color get _drawerTextPrimary =>
      _isDark ? const Color(0xFFE8EDF3) : const Color(0xFF17212B);

  Color get _drawerTextMuted =>
      _isDark ? const Color(0xFFB7C0CB) : const Color(0xFF8A98A5);

  Color get _drawerSection =>
      _isDark ? const Color(0xFFA9B6C4) : const Color(0xFF697886);

  // ============================================================
  // Nav items — مترجمة
  // ============================================================
  List<_NavItem> get _items => [
    _NavItem(AppStrings.t('الرئيسية', 'Home', 'Accueil'), Icons.home_rounded),
    _NavItem(
      AppStrings.t('المتجر', 'Store', 'Boutique'),
      Icons.storefront_outlined,
    ),
    _NavItem(
      AppStrings.t('طلباتي', 'Orders', 'Commandes'),
      Icons.receipt_long_rounded,
    ),
    _NavItem(
      AppStrings.t('الدردشات', 'Chats', 'Discussions'),
      Icons.forum_rounded,
    ),
    _NavItem(AppStrings.t('حسابي', 'Profile', 'Profil'), Icons.person_rounded),
  ];

  // ============================================================
  // Lifecycle
  // ============================================================
  Future<void> _loadShellPrefs() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      if (!mounted) return;
      setState(() {
        _barPinned = prefs.getBool('bottom_bar_pinned') ?? false;
        _adminButtonVisible =
            prefs.getBool('admin_floating_button_visible') ?? true;
      });
    } catch (_) {}
  }

  Future<void> _setAdminButtonVisible(bool value) async {
    if (!mounted) return;
    setState(() => _adminButtonVisible = value);
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('admin_floating_button_visible', value);
    } catch (_) {}
  }

  Future<void> _setBarPinned(bool value) async {
    if (!mounted) return;
    setState(() {
      _barPinned = value;
      if (value) _barVisible = true;
    });
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('bottom_bar_pinned', value);
    } catch (_) {}
  }

  Future<void> _syncSession() async {
    if (_syncing) return;
    _syncing = true;

    try {
      final logged = await SessionManager.isLoggedIn();
      final user = logged ? await SessionManager.getUser() : null;

      if (!mounted) return;
      setState(() {
        _loggedIn = logged && user != null;
        _user = user;
        if (!_loggedIn) {
          _chromeReady = false;
          _barVisible = true;
          _adminSurface = false;
        }
      });

      if (_loggedIn) {
        _refreshBadges();
      } else if (_drawerOpen) {
        _closeDrawer();
      }
    } finally {
      _syncing = false;
    }
  }

  Future<void> _refreshBadges() async {
    if (!_loggedIn) return;

    try {
      final values = await Future.wait([
        NotificationService.fetchUnreadCount(),
        ChatService.fetchUnreadCount(),
      ]);

      if (!mounted) return;
      setState(() {
        _unreadNotifications = values[0];
        _unreadMessages = values[1];
      });
    } catch (_) {}
  }

  void _openDrawer() {
    if (!_loggedIn || _popupOpen || _adminSurface) return;
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() {
      _drawerOpen = true;
      _barVisible = false;
    });
    _drawerController.forward();
    _refreshBadges();
  }

  void _closeDrawer() {
    _drawerController.reverse();
    if (mounted) {
      setState(() => _drawerOpen = false);
    }
  }

  void _setPopupOpen(bool value) {
    if (!mounted || _popupOpen == value) return;
    setState(() {
      _popupOpen = value;
      if (value) {
        _barVisible = false;
      } else if (!_adminSurface && !_barPinned) {
        _barVisible = true;
      }
    });
  }

  void _onRouteChanged(String? name) {
    if (!mounted) return;
    final admin =
        name != null && (name == '/admin' || name.startsWith('/admin/'));
    final bottomIndex = switch (name) {
      '/home' => 0,
      '/store' => 1,
      '/orders' => 2,
      '/conversations' => 3,
      '/profile' => 4,
      _ => null,
    };

    final nextAdmin = admin;
    final nextIndex = bottomIndex ?? _selectedIndex;
    final nextReady =
        name == '/home' ||
        name == '/store' ||
        name == '/orders' ||
        name == '/conversations' ||
        name == '/profile' ||
        (name != null && name.startsWith('/screen/'));
    final nextBarVisible =
        !(nextAdmin || _popupOpen) && (_barPinned || _barVisible || nextReady);

    if (_adminSurface == nextAdmin &&
        _selectedIndex == nextIndex &&
        _barVisible == nextBarVisible &&
        _chromeReady == nextReady) {
      return;
    }

    setState(() {
      _adminSurface = nextAdmin;
      _selectedIndex = nextIndex;
      _barVisible = nextBarVisible;
      _chromeReady = _chromeReady || nextReady;
    });
  }

  void _toggleBar() {
    if (_barPinned) return;
    setState(() => _barVisible = !_barVisible);
  }

  bool _onNotification(ScrollNotification n) {
    if (!_loggedIn ||
        !_chromeReady ||
        _drawerOpen ||
        _popupOpen ||
        _adminSurface ||
        _barPinned) {
      return false;
    }

    if (n is ScrollUpdateNotification) {
      final delta = n.scrollDelta ?? 0;
      if (delta > 7 && _barVisible) {
        setState(() => _barVisible = false);
      } else if (delta < -7 && !_barVisible) {
        setState(() => _barVisible = true);
      }
    }

    if (n is ScrollEndNotification && n.metrics.pixels <= 8) {
      if (!_barVisible) setState(() => _barVisible = true);
    }

    return false;
  }

  void _onEdgeDragUpdate(DragUpdateDetails details) {
    if (!_loggedIn || _popupOpen || _adminSurface) return;
    _edgeDrag += details.delta.dx;
    if (!_drawerOpen && _edgeDrag > 26) {
      _edgeDrag = 0;
      _openDrawer();
    }
  }

  void _onEdgeDragEnd(DragEndDetails details) {
    _edgeDrag = 0;
  }

  void _selectBottom(int index) {
    setState(() {
      _selectedIndex = index;
      _barVisible = true;
    });

    switch (index) {
      case 0:
        _replaceRoot(const HomeScreen(), 'home');
        break;
      case 1:
        _replaceRoot(const StoreHubScreen(), 'store');
        break;
      case 2:
        _replaceRoot(const OrdersScreen(), 'orders');
        break;
      case 3:
        _replaceRoot(const ConversationsScreen(), 'conversations');
        break;
      case 4:
        _replaceRoot(const ProfileScreen(), 'profile');
        break;
    }
  }

  String _routeNameForKey(String key) {
    switch (key) {
      case 'home':
        return '/home';
      case 'store':
        return '/store';
      case 'orders':
        return '/orders';
      case 'conversations':
        return '/conversations';
      case 'profile':
        return '/profile';
      case 'admin':
        return '/admin';
      case 'admin_settings':
        return '/admin/settings';
      default:
        return '/screen/$key';
    }
  }

  void _replaceRoot(Widget screen, String key) {
    _closeDrawer();
    TrackingManager.trackNavigation('GlobalNavigation', key);

    raniNavigatorKey.currentState!.pushAndRemoveUntil(
      MaterialPageRoute(
        settings: RouteSettings(name: _routeNameForKey(key)),
        builder: (_) => screen,
      ),
      (route) => false,
    );
  }

  Future<void> _push(Widget screen, String key) async {
    _closeDrawer();
    TrackingManager.trackNavigation('GlobalDrawer', key);
    await raniNavigatorKey.currentState!.push(
      MaterialPageRoute(
        settings: RouteSettings(name: _routeNameForKey(key)),
        builder: (_) => screen,
      ),
    );
    if (!mounted) return;
    _syncSession();
    _refreshBadges();
  }

  Future<void> _logout() async {
    _closeDrawer();
    await TrackingManager.trackLogout();
    await TrackingManager.endSession();
    TrackingManager.reset();
    NotificationService.reset();
    await SessionManager.logout();

    if (!mounted) return;
    _syncSession();
    raniNavigatorKey.currentState!.pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const LoginScreen()),
      (route) => false,
    );
  }

  // ============================================================
  // Build
  // ============================================================
  @override
  Widget build(BuildContext context) {
    final keyboardOpen = MediaQuery.viewInsetsOf(context).bottom > 0;

    if (!_loggedIn) {
      return widget.child;
    }

    final chromeVisible =
        _chromeReady && !keyboardOpen && !_popupOpen && !_adminSurface;
    final barReserved = chromeVisible && _barVisible && !_drawerOpen;

    return Directionality(
      textDirection: AppLocaleController.instance.direction,
      child: Stack(
        children: [
          NotificationListener<ScrollNotification>(
            onNotification: _onNotification,
            child: MediaQuery(
              data: MediaQuery.of(context).copyWith(
                padding: MediaQuery.paddingOf(context).copyWith(
                  bottom:
                      MediaQuery.paddingOf(context).bottom +
                      (barReserved ? 92 : 0),
                ),
                viewPadding: MediaQuery.viewPaddingOf(context).copyWith(
                  bottom:
                      MediaQuery.viewPaddingOf(context).bottom +
                      (barReserved ? 92 : 0),
                ),
              ),
              child: widget.child,
            ),
          ),

          // Left-edge swipe zone
          Positioned(
            left: 0,
            top: 0,
            bottom: 0,
            width: 16,
            child: GestureDetector(
              behavior: HitTestBehavior.translucent,
              onHorizontalDragUpdate: _onEdgeDragUpdate,
              onHorizontalDragEnd: _onEdgeDragEnd,
            ),
          ),

          if (chromeVisible) ...[_buildBar(), _buildBarHandle()],

          if (chromeVisible && _adminButtonVisible && _user?['role'] == 'admin')
            DraggableAdminButton(
              onTap: () => _push(const AdminScreen(), 'admin'),
            ),

          _buildDrawerOverlay(),
        ],
      ),
    );
  }

  // ============================================================
  // Bottom Bar (يبقى داكن/ذهبي — هوية)
  // ============================================================
  Widget _buildBar() {
    final bottom = MediaQuery.paddingOf(context).bottom;

    return Positioned(
      left: 12,
      right: 12,
      bottom: bottom + 9,
      child: IgnorePointer(
        ignoring: !_barVisible || _drawerOpen,
        child: AnimatedSlide(
          duration: const Duration(milliseconds: 360),
          curve: Curves.easeOutCubic,
          offset: _barVisible ? Offset.zero : const Offset(0, 1.45),
          child: AnimatedOpacity(
            duration: const Duration(milliseconds: 240),
            opacity: _barVisible ? 1 : 0,
            child: _bottomBar(),
          ),
        ),
      ),
    );
  }

  Widget _bottomBar() {
    return Container(
      height: 70,
      decoration: BoxDecoration(
        color: _navy.withValues(alpha: 0.97),
        borderRadius: BorderRadius.circular(23),
        border: Border.all(color: _gold.withValues(alpha: 0.14)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.24),
            blurRadius: 24,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Stack(
        children: [
          Material(
            color: Colors.transparent,
            borderRadius: BorderRadius.circular(23),
            clipBehavior: Clip.antiAlias,
            child: Row(
              children: [
                const SizedBox(width: 34),
                ...List.generate(_items.length, (index) {
                  final item = _items[index];
                  final selected = _selectedIndex == index;
                  final badge = index == 3 ? _unreadMessages : 0;
                  return Expanded(
                    child: _navButton(
                      index: index,
                      item: item,
                      selected: selected,
                      badge: badge,
                    ),
                  );
                }),
              ],
            ),
          ),
          Positioned(
            left: 6,
            top: 6,
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                borderRadius: BorderRadius.circular(12),
                onTap: () => _setBarPinned(!_barPinned),
                child: Container(
                  width: 30,
                  height: 30,
                  decoration: BoxDecoration(
                    color: _barPinned
                        ? _gold.withValues(alpha: .18)
                        : Colors.white.withValues(alpha: .05),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(
                    _barPinned
                        ? Icons.push_pin_rounded
                        : Icons.push_pin_outlined,
                    size: 15,
                    color: _barPinned ? _gold : _muted,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _navButton({
    required int index,
    required _NavItem item,
    required bool selected,
    int badge = 0,
  }) {
    return Semantics(
      button: true,
      label: item.label,
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: () => _selectBottom(index),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          margin: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
          padding: const EdgeInsets.symmetric(horizontal: 4),
          decoration: BoxDecoration(
            color: selected
                ? _gold.withValues(alpha: 0.11)
                : Colors.transparent,
            borderRadius: BorderRadius.circular(18),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Stack(
                clipBehavior: Clip.none,
                children: [
                  Icon(item.icon, size: 22, color: selected ? _gold : _muted),
                  if (badge > 0)
                    Positioned(
                      top: -7,
                      right: -9,
                      child: Container(
                        constraints: const BoxConstraints(minWidth: 16),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 4,
                          vertical: 1,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.error,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: _navy, width: 1.5),
                        ),
                        child: Text(
                          badge > 99 ? '99+' : '$badge',
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 8,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 4),
              AnimatedDefaultTextStyle(
                duration: const Duration(milliseconds: 180),
                style: TextStyle(
                  color: selected ? _white : _muted,
                  fontSize: 9.5,
                  fontWeight: selected ? FontWeight.w900 : FontWeight.w600,
                ),
                child: Text(
                  item.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ============================================================
  // Bar Handle
  // ============================================================
  Widget _buildBarHandle() {
    final bottom = MediaQuery.paddingOf(context).bottom;

    return Positioned(
      left: 0,
      right: 0,
      bottom: bottom + 4,
      child: Center(
        child: GestureDetector(
          onVerticalDragEnd: (details) {
            final velocity = details.primaryVelocity ?? 0;
            if (velocity < -100) {
              setState(() => _barVisible = true);
            } else if (velocity > 100) {
              setState(() => _barVisible = false);
            }
          },
          onTap: () {
            if (_popupOpen || _adminSurface) return;
            _toggleBar();
          },
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 240),
            width: _barVisible ? 34 : 48,
            height: 5,
            decoration: BoxDecoration(
              color: _barVisible
                  ? _muted.withValues(alpha: 0.28)
                  : _gold.withValues(alpha: 0.72),
              borderRadius: BorderRadius.circular(20),
            ),
          ),
        ),
      ),
    );
  }

  // ============================================================
  // Drawer Overlay
  // ============================================================
  Widget _buildDrawerOverlay() {
    if (!_drawerOpen) return const SizedBox.shrink();

    final width = MediaQuery.sizeOf(context).width;
    final rtl = AppLocaleController.instance.isRtl;

    return Positioned.fill(
      child: AnimatedBuilder(
        animation: _drawerController,
        builder: (context, child) {
          final t = Curves.easeOutCubic.transform(_drawerController.value);
          return Stack(
            children: [
              Positioned.fill(
                child: GestureDetector(
                  onTap: _closeDrawer,
                  child: ColoredBox(
                    color: Colors.black.withValues(alpha: 0.50 * t),
                  ),
                ),
              ),
              Positioned(
                top: 0,
                bottom: 0,
                left: rtl ? null : 0,
                right: rtl ? 0 : null,
                width: width * 0.86,
                child: Transform.translate(
                  offset: Offset(
                    rtl ? (1 - t) * width * 0.86 : -(1 - t) * width * 0.86,
                    0,
                  ),
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onHorizontalDragEnd: (details) {
                      final velocity = details.primaryVelocity ?? 0;
                      if (rtl) {
                        if (velocity > 120) _closeDrawer();
                      } else {
                        if (velocity < -120) _closeDrawer();
                      }
                    },
                    child: _drawer(),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  // ============================================================
  // Drawer
  // ============================================================
  Widget _drawer() {
    final isAdmin = _user?['role'] == 'admin';
    final name =
        _user?['name']?.toString() ??
        AppStrings.t('مستخدم', 'User', 'Utilisateur');
    final phone = _user?['phone']?.toString() ?? '';

    return Material(
      color: _drawerBg,
      elevation: 22,
      child: SafeArea(
        child: Column(
          children: [
            _drawerHeader(name, phone, isAdmin),
            Expanded(
              child: ListView(
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(12, 6, 12, 18),
                children: [
                  _drawerSection(
                    AppStrings.t('التنقل', 'Navigation', 'Navigation'),
                  ),
                  _drawerItem(
                    Icons.home_rounded,
                    AppStrings.t('الرئيسية', 'Home', 'Accueil'),
                    AppStrings.t(
                      'الصفحة الرئيسية',
                      'Main page',
                      'Page principale',
                    ),
                    () => _selectBottom(0),
                  ),
                  _drawerItem(
                    Icons.storefront_rounded,
                    AppStrings.t('المتجر', 'Store', 'Boutique'),
                    AppStrings.t(
                      'استكشف المنتجات والمتاجر',
                      'Browse products',
                      'Parcourir les produits',
                    ),
                    () => _selectBottom(1),
                  ),
                  _drawerItem(
                    Icons.receipt_long_rounded,
                    AppStrings.t('طلباتي', 'My orders', 'Mes commandes'),
                    AppStrings.t(
                      'تابع طلباتك',
                      'Track orders',
                      'Suivre commandes',
                    ),
                    () => _selectBottom(2),
                  ),
                  _drawerItem(
                    Icons.favorite_rounded,
                    AppStrings.t('المفضلة', 'Wishlist', 'Favoris'),
                    AppStrings.t(
                      'المنتجات المحفوظة',
                      'Saved products',
                      'Produits enregistrés',
                    ),
                    () => _push(const WishlistScreen(), 'wishlist'),
                    color: _cs.error,
                  ),
                  _drawerItem(
                    Icons.shopping_cart_rounded,
                    AppStrings.t('السلة', 'Cart', 'Panier'),
                    AppStrings.t(
                      'المنتجات التي اخترتها',
                      'Your selected items',
                      'Vos articles',
                    ),
                    () => _push(const CartScreen(), 'cart'),
                  ),

                  _drawerSection(
                    AppStrings.t('الخدمات', 'Services', 'Services'),
                  ),
                  _drawerItem(
                    Icons.bolt_rounded,
                    AppStrings.t('فليكسي', 'Flexy', 'Flexy'),
                    AppStrings.t(
                      'خدمات الهاتف والإنترنت',
                      'Phone & internet',
                      'Téléphone et internet',
                    ),
                    () => _push(const FlexyScreen(), 'flexy'),
                    color: _cs.primary,
                  ),
                  _drawerItem(
                    Icons.build_rounded,
                    AppStrings.t('التصليح', 'Repair', 'Réparation'),
                    AppStrings.t(
                      'اطلب خدمة إصلاح',
                      'Request repair',
                      'Demander une réparation',
                    ),
                    () => _push(const RepairScreen(), 'repair'),
                    color: _cs.tertiary,
                  ),
                  _drawerItem(
                    Icons.local_shipping_rounded,
                    AppStrings.t('التوصيل', 'Delivery', 'Livraison'),
                    AppStrings.t(
                      'تتبع خدمات التوصيل',
                      'Track deliveries',
                      'Suivre livraisons',
                    ),
                    () => _push(const DeliveryScreen(), 'delivery'),
                  ),
                  _drawerItem(
                    Icons.credit_card_rounded,
                    AppStrings.t('التقسيط', 'Installments', 'Échelonné'),
                    AppStrings.t(
                      'خيارات الدفع بالتقسيط',
                      'Installment options',
                      'Options échelonnées',
                    ),
                    () => _push(const InstallmentScreen(), 'installment'),
                  ),
                  _drawerItem(
                    Icons.payments_rounded,
                    AppStrings.t(
                      'الدفع الإلكتروني',
                      'Online payment',
                      'Paiement',
                    ),
                    AppStrings.t(
                      'الدفع وإدارة العمليات',
                      'Manage payments',
                      'Gérer paiements',
                    ),
                    () => _push(const PaymentScreen(), 'payment'),
                  ),

                  _drawerSection(
                    AppStrings.t('التواصل', 'Communication', 'Communication'),
                  ),
                  _drawerItem(
                    Icons.forum_rounded,
                    AppStrings.t('الدردشات', 'Chats', 'Discussions'),
                    AppStrings.t('محادثاتك', 'Your chats', 'Vos discussions'),
                    () => _push(const ConversationsScreen(), 'conversations'),
                    badge: _unreadMessages,
                  ),
                  _drawerItem(
                    Icons.notifications_rounded,
                    AppStrings.t('الإشعارات', 'Notifications', 'Notifications'),
                    AppStrings.t(
                      'كل التنبيهات',
                      'All alerts',
                      'Toutes les alertes',
                    ),
                    () => _push(const NotificationsScreen(), 'notifications'),
                    badge: _unreadNotifications,
                  ),
                  _drawerItem(
                    Icons.article_rounded,
                    AppStrings.t('المنشورات', 'Posts', 'Publications'),
                    AppStrings.t(
                      'الجانب الاجتماعي',
                      'Social space',
                      'Espace social',
                    ),
                    () => _push(const SocialFeedScreen(), 'social'),
                  ),
                  _drawerItem(
                    Icons.search_rounded,
                    AppStrings.t('البحث', 'Search', 'Recherche'),
                    AppStrings.t('ابحث في التطبيق', 'Search app', 'Rechercher'),
                    () => _push(const SearchScreen(), 'search'),
                  ),

                  _drawerSection(AppStrings.t('الحساب', 'Account', 'Compte')),
                  _drawerItem(
                    Icons.person_rounded,
                    AppStrings.t('الملف الشخصي', 'Profile', 'Profil'),
                    AppStrings.t(
                      'معلوماتك وحسابك',
                      'Your info & account',
                      'Vos informations',
                    ),
                    () => _push(const ProfileScreen(), 'profile'),
                    color: _cs.primary,
                  ),
                  _drawerItem(
                    Icons.settings_rounded,
                    AppStrings.t('الإعدادات', 'Settings', 'Réglages'),
                    AppStrings.t(
                      'تفضيلات التطبيق',
                      'App preferences',
                      'Préférences',
                    ),
                    () => _push(const SettingsScreen(), 'settings'),
                    color: _cs.onSurfaceVariant,
                  ),

                  if (isAdmin) ...[
                    _drawerSection(
                      AppStrings.t('الإدارة', 'Admin', 'Administration'),
                    ),
                    _drawerItem(
                      Icons.admin_panel_settings_rounded,
                      AppStrings.t(
                        'لوحة التحكم',
                        'Dashboard',
                        'Tableau de bord',
                      ),
                      AppStrings.t(
                        'إدارة التطبيق',
                        'Manage app',
                        'Gérer l\'application',
                      ),
                      () => _push(const AdminScreen(), 'admin'),
                      color: _gold,
                    ),
                    _drawerItem(
                      Icons.tune_rounded,
                      AppStrings.t(
                        'إعدادات الإدارة',
                        'Admin settings',
                        'Paramètres admin',
                      ),
                      AppStrings.t(
                        'إعدادات النظام',
                        'System settings',
                        'Paramètres système',
                      ),
                      () =>
                          _push(const AdminSettingsScreen(), 'admin_settings'),
                      color: _cs.primary,
                    ),
                  ],

                  const SizedBox(height: 12),
                  _drawerItem(
                    Icons.logout_rounded,
                    AppStrings.t('تسجيل الخروج', 'Sign out', 'Déconnexion'),
                    AppStrings.t(
                      'إنهاء الجلسة بأمان',
                      'End session safely',
                      'Terminer en sécurité',
                    ),
                    _logout,
                    color: _cs.error,
                    filled: true,
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Text(
                AppStrings.t(
                  'Rani Hna • مركز الخدمات',
                  'Rani Hna • Services hub',
                  'Rani Hna • Centre de services',
                ),
                style: TextStyle(
                  color: _drawerTextMuted,
                  fontSize: 10,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ============================================================
  // Drawer Header
  // ============================================================
  Widget _drawerHeader(String name, String phone, bool isAdmin) {
    return Container(
      margin: const EdgeInsets.fromLTRB(12, 12, 12, 8),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [_navy, _navy2],
        ),
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.12),
            blurRadius: 16,
            offset: const Offset(0, 7),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 56,
            height: 56,
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(17),
              border: Border.all(color: _gold, width: 1.3),
            ),
            child: Image.asset('assets/images/logo.png', fit: BoxFit.contain),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    if (isAdmin) ...[
                      const Icon(
                        Icons.workspace_premium_rounded,
                        color: _gold,
                        size: 15,
                      ),
                      const SizedBox(width: 4),
                    ],
                    Flexible(
                      child: Text(
                        name.isEmpty
                            ? AppStrings.t('مستخدم', 'User', 'Utilisateur')
                            : name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: _white,
                          fontSize: 15,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
                  ],
                ),
                if (phone.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(
                    phone,
                    style: const TextStyle(color: _muted, fontSize: 10.5),
                  ),
                ],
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
  Widget _drawerSection(String title) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 13, 8, 7),
      child: SafeRow(
        children: [
          Text(
            title,
            style: TextStyle(
              color: _drawerSection,
              fontSize: 10,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(width: 7),
          Container(width: 22, height: 2, color: _gold),
        ],
      ),
    );
  }

  // ============================================================
  // Drawer Item
  // ============================================================
  Widget _drawerItem(
    IconData icon,
    String title,
    String subtitle,
    VoidCallback onTap, {
    Color? color,
    int badge = 0,
    bool filled = false,
  }) {
    final effectiveColor = color ?? _cs.primary;

    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Material(
        color: filled
            ? effectiveColor.withValues(alpha: _isDark ? .12 : .08)
            : _drawerCardBg,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 10),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: filled
                    ? effectiveColor.withValues(alpha: .25)
                    : _drawerCardBorder,
              ),
            ),
            child: Row(
              children: [
                Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Container(
                      width: 38,
                      height: 38,
                      decoration: BoxDecoration(
                        color: effectiveColor.withValues(alpha: .10),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(icon, color: effectiveColor, size: 20),
                    ),
                    if (badge > 0)
                      Positioned(
                        top: -5,
                        right: -5,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 4,
                            vertical: 1,
                          ),
                          decoration: BoxDecoration(
                            color: _cs.error,
                            borderRadius: BorderRadius.circular(9),
                            border: Border.all(
                              color: _drawerCardBg,
                              width: 1.2,
                            ),
                          ),
                          child: Text(
                            badge > 99 ? '99+' : '$badge',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 7.5,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: filled ? effectiveColor : _drawerTextPrimary,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        subtitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: _drawerTextMuted,
                          fontSize: 9.5,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                Icon(
                  Icons.chevron_left_rounded,
                  color: _drawerTextMuted,
                  size: 20,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _NavItem {
  const _NavItem(this.label, this.icon);
  final String label;
  final IconData icon;
}
