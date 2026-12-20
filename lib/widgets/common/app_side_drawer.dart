import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import '../../core/app_strings.dart';
import '../../core/app_locale.dart';
import '../../core/session_manager.dart';
import '../../core/tracking_manager.dart';
import '../../screens/admin_screen.dart';
import '../../screens/admin_settings_screen.dart';
import '../../screens/cart_screen.dart';
import '../../screens/conversations_screen.dart';
import '../../screens/delivery_screen.dart';
import '../../screens/flexy_screen.dart';
import '../../screens/installment_screen.dart';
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
import '../../services/profile_service.dart';

import 'package:test_flutter/widgets/common/safe_row.dart';
class AppSideDrawer extends StatefulWidget {
  const AppSideDrawer({super.key});

  @override
  State<AppSideDrawer> createState() => _AppSideDrawerState();

  static Future<void> show(BuildContext context) {
    final rtl = AppLocaleController.instance.isRtl;
    final begin = rtl ? const Offset(1, 0) : const Offset(-1, 0);
    final alignment = rtl ? Alignment.centerRight : Alignment.centerLeft;
    return showGeneralDialog<void>(
      context: context,
      barrierDismissible: true,
      barrierLabel: AppStrings.close,
      barrierColor: Colors.black54,
      transitionDuration: const Duration(milliseconds: 220),
      pageBuilder: (_, __, ___) =>
          Align(alignment: alignment, child: const AppSideDrawer()),
      transitionBuilder: (_, animation, __, child) {
        final curved = CurvedAnimation(
          parent: animation,
          curve: Curves.easeOutCubic,
        );
        return SlideTransition(
          position: Tween<Offset>(
            begin: begin,
            end: Offset.zero,
          ).animate(curved),
          child: child,
        );
      },
    );
  }

  Future<void> _open(BuildContext context, Widget page, String key) async {
    Navigator.of(context).pop();
    TrackingManager.trackClick('drawer_$key', key, 'AppSideDrawer');
    await Navigator.of(context).push(MaterialPageRoute(builder: (_) => page));
  }

  void _goHome(BuildContext context) {
    Navigator.of(context).pop();
    TrackingManager.trackClick('drawer_home', 'home', 'AppSideDrawer');
    Navigator.of(context).popUntil((route) => route.isFirst);
  }

  Widget _section(BuildContext context, String title, List<Widget> children) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 2),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
            child: SafeRow(
              children: [
                Container(
                  width: 3,
                  height: 14,
                  decoration: BoxDecoration(
                    color: scheme.primary,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  title,
                  style: TextStyle(
                    color: scheme.onSurfaceVariant,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w900,
                    letterSpacing: .3,
                  ),
                ),
              ],
            ),
          ),
          ...children,
        ],
      ),
    );
  }

  Widget _item(
    BuildContext context, {
    required IconData icon,
    required String label,
    required VoidCallback onTap,
    bool destructive = false,
    int badge = 0,
  }) {
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final rtl = Directionality.of(context) == TextDirection.rtl;

    final color = destructive ? scheme.error : scheme.onSurface;
    final iconColor = destructive ? scheme.error : scheme.primary;

    return Padding(
      padding: const EdgeInsets.only(bottom: 2),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: destructive
                    ? scheme.error.withValues(alpha: .20)
                    : Colors.transparent,
              ),
              color: destructive
                  ? scheme.error.withValues(alpha: isDark ? .08 : .05)
                  : Colors.transparent,
            ),
            child: Row(
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: iconColor.withValues(alpha: .10),
                    borderRadius: BorderRadius.circular(11),
                  ),
                  child: Icon(icon, size: 19, color: iconColor),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: color,
                      fontWeight: FontWeight.w700,
                      fontSize: 13.5,
                    ),
                  ),
                ),
                if (badge > 0)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 7,
                      vertical: 2,
                    ),
                    constraints: const BoxConstraints(minWidth: 20),
                    decoration: BoxDecoration(
                      color: scheme.error,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      badge > 99 ? '99+' : '$badge',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 9.5,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  )
                else
                  Icon(
                    rtl
                        ? Icons.chevron_left_rounded
                        : Icons.chevron_right_rounded,
                    size: 18,
                    color: scheme.onSurfaceVariant.withValues(alpha: .6),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _AppSideDrawerState extends State<AppSideDrawer> {
  double _dragX = 0;

  void _onDragUpdate(DragUpdateDetails details) {
    final rtl = AppLocaleController.instance.isRtl;
    final delta = rtl ? details.delta.dx : -details.delta.dx;
    if (delta > 0) {
      setState(() => _dragX = (_dragX + delta).clamp(0, 280));
    }
  }

  void _onDragEnd(DragEndDetails details) {
    final rtl = AppLocaleController.instance.isRtl;
    final velocity = details.primaryVelocity ?? 0;
    final closingVelocity = rtl ? velocity > 650 : velocity < -650;
    if (_dragX > 90 || closingVelocity) {
      Navigator.of(context).pop();
      return;
    }
    setState(() => _dragX = 0);
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Directionality(
      textDirection: AppLocaleController.instance.direction,
      child: Material(
        color: scheme.surface,
        elevation: 18,
        child: SafeArea(
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onHorizontalDragUpdate: _onDragUpdate,
            onHorizontalDragEnd: _onDragEnd,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              curve: Curves.easeOutCubic,
              transform: Matrix4.translationValues(
                AppLocaleController.instance.isRtl ? _dragX : -_dragX,
                0,
                0,
              ),
              width: MediaQuery.sizeOf(context).width * .86,
              height: MediaQuery.sizeOf(context).height,
              child: FutureBuilder<List<dynamic>>(
                future: Future.wait([
                  SessionManager.getUser(),
                  ProfileService.fetchProfile(),
                ]),
                builder: (context, snapshot) {
                  final values = snapshot.data;
                  final user = values != null && values.isNotEmpty
                      ? values[0]
                      : null;
                  final profile = values != null && values.length > 1
                      ? values[1]
                      : null;

                  final name = (profile?['name'] ?? user?['name'] ?? '')
                      .toString()
                      .trim();
                  final phone = (profile?['phone'] ?? user?['phone'] ?? '')
                      .toString()
                      .trim();
                  final avatar = (profile?['avatar_url'] ?? '')
                      .toString()
                      .trim();
                  final isVerified =
                      profile?['is_verified'] == 1 ||
                      profile?['is_verified'] == true;
                  final isAdmin =
                      profile?['role'] == 'admin' || user?['role'] == 'admin';

                  return ListView(
                    padding: const EdgeInsets.only(bottom: 18),
                    children: [
                      _buildHeader(
                        context,
                        scheme,
                        isDark,
                        name,
                        phone,
                        avatar,
                        isVerified,
                        isAdmin,
                      ),

                      // ═══ الرئيسية ═══
                      widget._section(context, AppStrings.home, [
                        widget._item(
                          context,
                          icon: Icons.home_rounded,
                          label: AppStrings.home,
                          onTap: () => widget._goHome(context),
                        ),
                        widget._item(
                          context,
                          icon: Icons.search_rounded,
                          label: AppStrings.search,
                          onTap: () => widget._open(
                            context,
                            const SearchScreen(),
                            'search',
                          ),
                        ),
                        widget._item(
                          context,
                          icon: Icons.notifications_none_rounded,
                          label: AppStrings.notifications,
                          onTap: () => widget._open(
                            context,
                            const NotificationsScreen(),
                            'notifications',
                          ),
                        ),
                      ]),

                      // ═══ الخدمات ═══
                      widget._section(context, AppStrings.services, [
                        widget._item(
                          context,
                          icon: Icons.storefront_rounded,
                          label: AppStrings.store,
                          onTap: () => widget._open(
                            context,
                            const StoreHubScreen(),
                            'store',
                          ),
                        ),
                        widget._item(
                          context,
                          icon: Icons.build_circle_rounded,
                          label: AppStrings.repair,
                          onTap: () => widget._open(
                            context,
                            const RepairScreen(),
                            'repair',
                          ),
                        ),
                        widget._item(
                          context,
                          icon: Icons.phone_android_rounded,
                          label: AppStrings.flexy,
                          onTap: () => widget._open(
                            context,
                            const FlexyScreen(),
                            'flexy',
                          ),
                        ),
                        widget._item(
                          context,
                          icon: Icons.local_shipping_rounded,
                          label: AppStrings.delivery,
                          onTap: () => widget._open(
                            context,
                            const DeliveryScreen(),
                            'delivery',
                          ),
                        ),
                        widget._item(
                          context,
                          icon: Icons.calendar_month_rounded,
                          label: AppStrings.installment,
                          onTap: () => widget._open(
                            context,
                            const InstallmentScreen(),
                            'installment',
                          ),
                        ),
                        widget._item(
                          context,
                          icon: Icons.payments_rounded,
                          label: AppStrings.payments,
                          onTap: () => widget._open(
                            context,
                            const PaymentScreen(),
                            'payments',
                          ),
                        ),
                      ]),

                      // ═══ الحساب ═══
                      widget._section(context, AppStrings.account, [
                        widget._item(
                          context,
                          icon: Icons.receipt_long_rounded,
                          label: AppStrings.orders,
                          onTap: () => widget._open(
                            context,
                            const OrdersScreen(),
                            'orders',
                          ),
                        ),
                        widget._item(
                          context,
                          icon: Icons.shopping_cart_rounded,
                          label: AppStrings.t('السلة', 'Cart', 'Panier'),
                          onTap: () =>
                              widget._open(context, const CartScreen(), 'cart'),
                        ),
                        widget._item(
                          context,
                          icon: Icons.forum_rounded,
                          label: AppStrings.chats,
                          onTap: () => widget._open(
                            context,
                            const ConversationsScreen(),
                            'chats',
                          ),
                        ),
                        widget._item(
                          context,
                          icon: Icons.favorite_rounded,
                          label: AppStrings.wishlist,
                          onTap: () => widget._open(
                            context,
                            const WishlistScreen(),
                            'wishlist',
                          ),
                        ),
                        widget._item(
                          context,
                          icon: Icons.person_rounded,
                          label: AppStrings.profile,
                          onTap: () => widget._open(
                            context,
                            const ProfileScreen(),
                            'profile',
                          ),
                        ),
                      ]),

                      // ═══ أخرى ═══
                      widget._section(context, AppStrings.other, [
                        widget._item(
                          context,
                          icon: Icons.groups_rounded,
                          label: AppStrings.social,
                          onTap: () => widget._open(
                            context,
                            const SocialFeedScreen(),
                            'social',
                          ),
                        ),
                        widget._item(
                          context,
                          icon: Icons.settings_rounded,
                          label: AppStrings.settings,
                          onTap: () => widget._open(
                            context,
                            const SettingsScreen(),
                            'settings',
                          ),
                        ),
                      ]),

                      // ═══ الإدارة (Admin only) ═══
                      if (isAdmin) ...[
                        widget._section(
                          context,
                          AppStrings.t('الإدارة', 'Admin', 'Administration'),
                          [
                            widget._item(
                              context,
                              icon: Icons.admin_panel_settings_rounded,
                              label: AppStrings.admin,
                              onTap: () => widget._open(
                                context,
                                const AdminScreen(),
                                'admin',
                              ),
                            ),
                            widget._item(
                              context,
                              icon: Icons.tune_rounded,
                              label: AppStrings.t(
                                'إعدادات الإدارة',
                                'Admin settings',
                                'Paramètres admin',
                              ),
                              onTap: () => widget._open(
                                context,
                                const AdminSettingsScreen(),
                                'admin_settings',
                              ),
                            ),
                          ],
                        ),
                      ],
                    ],
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }

  // ============================================================
  // Header
  // ============================================================
  Widget _buildHeader(
    BuildContext context,
    ColorScheme scheme,
    bool isDark,
    String name,
    String phone,
    String avatar,
    bool isVerified,
    bool isAdmin,
  ) {
    return Container(
      padding: const EdgeInsets.fromLTRB(18, 18, 14, 18),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: isDark
              ? [const Color(0xFF1A2332), const Color(0xFF0F1620)]
              : [scheme.primary, scheme.primaryContainer],
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
        ),
      ),
      child: Row(
        children: [
          // Avatar
          Stack(
            children: [
              Container(
                width: 54,
                height: 54,
                decoration: BoxDecoration(
                  color: scheme.onPrimary.withValues(alpha: .14),
                  shape: BoxShape.circle,
                  image: avatar.isNotEmpty
                      ? DecorationImage(
                          image: CachedNetworkImageProvider(avatar),
                          fit: BoxFit.cover,
                          onError: (_, __) {},
                        )
                      : null,
                ),
                child: avatar.isEmpty
                    ? Icon(
                        Icons.person_rounded,
                        color: scheme.onPrimary,
                        size: 28,
                      )
                    : null,
              ),
              if (isVerified)
                Positioned(
                  bottom: 0,
                  right: 0,
                  child: Container(
                    padding: const EdgeInsets.all(2),
                    decoration: BoxDecoration(
                      color: scheme.surface,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.verified_rounded,
                      color: scheme.primary,
                      size: 14,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(width: 12),

          // Info
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        name.isEmpty ? AppStrings.profile : name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: scheme.onPrimary,
                          fontWeight: FontWeight.w900,
                          fontSize: 16,
                        ),
                      ),
                    ),
                    if (isAdmin) ...[
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: scheme.onPrimary.withValues(alpha: .18),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          AppStrings.t('مدير', 'Admin', 'Admin'),
                          style: TextStyle(
                            color: scheme.onPrimary,
                            fontSize: 9.5,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
                if (phone.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(
                    phone,
                    style: TextStyle(
                      color: scheme.onPrimary.withValues(alpha: .78),
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ],
            ),
          ),

          IconButton(
            tooltip: AppStrings.close,
            onPressed: () => Navigator.of(context).pop(),
            icon: Icon(Icons.close_rounded, color: scheme.onPrimary),
          ),
        ],
      ),
    );
  }
}
