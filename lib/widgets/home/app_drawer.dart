import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../../core/app_strings.dart';
import '../../core/app_locale.dart';
import '../../theme/app_radius.dart';

import 'package:test_flutter/widgets/common/safe_row.dart';
class AppDrawer extends StatelessWidget {
  final String name;
  final String phone;
  final String? avatarUrl;
  final bool isVerified;
  final bool isAdmin;
  final int unreadNotifs;
  final int unreadMessages;

  final VoidCallback onProfile;
  final VoidCallback onSettings;
  final VoidCallback onOrders;
  final VoidCallback onWishlist;
  final VoidCallback onChat;
  final VoidCallback onNotifications;
  final VoidCallback onSocial;
  final VoidCallback? onAdminDashboard;
  final VoidCallback? onAdminSettings;
  final VoidCallback onLogout;

  const AppDrawer({
    super.key,
    required this.name,
    required this.phone,
    this.avatarUrl,
    this.isVerified = false,
    this.isAdmin = false,
    this.unreadNotifs = 0,
    this.unreadMessages = 0,
    required this.onProfile,
    required this.onSettings,
    required this.onOrders,
    required this.onWishlist,
    required this.onChat,
    required this.onNotifications,
    required this.onSocial,
    this.onAdminDashboard,
    this.onAdminSettings,
    required this.onLogout,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Drawer(
      backgroundColor: cs.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.horizontal(
          left: Radius.circular(AppRadius.xxl),
        ),
      ),
      child: SafeArea(
        child: Column(
          children: [
            _header(context, cs, isDark),
            const SizedBox(height: 6),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                children: [
                  _sectionLabel(
                    context,
                    AppStrings.t('الحساب', 'Account', 'Compte'),
                  ),
                  _item(
                    context: context,
                    icon: Icons.person_rounded,
                    title: AppStrings.t('الملف الشخصي', 'Profile', 'Profil'),
                    subtitle: AppStrings.t(
                      'عرض وتعديل معلوماتك',
                      'View and edit your info',
                      'Voir et modifier vos informations',
                    ),
                    onTap: onProfile,
                  ),
                  _item(
                    context: context,
                    icon: Icons.receipt_long_rounded,
                    title: AppStrings.t('طلباتي', 'My orders', 'Mes commandes'),
                    subtitle: AppStrings.t(
                      'تابع كل طلباتك',
                      'Track all your orders',
                      'Suivez toutes vos commandes',
                    ),
                    onTap: onOrders,
                  ),
                  _item(
                    context: context,
                    icon: Icons.favorite_rounded,
                    title: AppStrings.t('المفضلة', 'Wishlist', 'Favoris'),
                    subtitle: AppStrings.t(
                      'منتجاتك المحفوظة',
                      'Your saved products',
                      'Vos produits enregistrés',
                    ),
                    onTap: onWishlist,
                  ),
                  _item(
                    context: context,
                    icon: Icons.forum_rounded,
                    title: AppStrings.t('الدردشات', 'Chats', 'Discussions'),
                    subtitle: AppStrings.t(
                      'محادثاتك',
                      'Your conversations',
                      'Vos discussions',
                    ),
                    badge: unreadMessages,
                    onTap: onChat,
                  ),
                  _item(
                    context: context,
                    icon: Icons.notifications_none_rounded,
                    title: AppStrings.t(
                      'الإشعارات',
                      'Notifications',
                      'Notifications',
                    ),
                    subtitle: AppStrings.t(
                      'كل التنبيهات',
                      'All alerts',
                      'Toutes les alertes',
                    ),
                    badge: unreadNotifs,
                    onTap: onNotifications,
                  ),
                  _item(
                    context: context,
                    icon: Icons.article_rounded,
                    title: AppStrings.t('المنشورات', 'Posts', 'Publications'),
                    subtitle: AppStrings.t(
                      'الجانب الاجتماعي',
                      'Social feed',
                      'Fil social',
                    ),
                    onTap: onSocial,
                  ),

                  const SizedBox(height: 4),
                  _sectionLabel(
                    context,
                    AppStrings.t('عام', 'General', 'Général'),
                  ),
                  _item(
                    context: context,
                    icon: Icons.settings_rounded,
                    title: AppStrings.t('الإعدادات', 'Settings', 'Paramètres'),
                    subtitle: AppStrings.t(
                      'تفضيلات التطبيق',
                      'App preferences',
                      'Préférences de l\'application',
                    ),
                    onTap: onSettings,
                  ),

                  if (isAdmin) ...[
                    const SizedBox(height: 4),
                    _sectionLabel(
                      context,
                      AppStrings.t('الأدمن', 'Admin', 'Admin'),
                    ),
                    if (onAdminSettings != null)
                      _item(
                        context: context,
                        icon: Icons.tune_rounded,
                        title: AppStrings.t(
                          'إعدادات التطبيق',
                          'App settings',
                          'Paramètres app',
                        ),
                        subtitle: AppStrings.t(
                          'إعدادات الأدمن',
                          'Admin settings',
                          'Paramètres admin',
                        ),
                        onTap: onAdminSettings!,
                      ),
                    if (onAdminDashboard != null)
                      _item(
                        context: context,
                        icon: Icons.admin_panel_settings_rounded,
                        title: AppStrings.t(
                          'لوحة التحكم',
                          'Dashboard',
                          'Tableau de bord',
                        ),
                        subtitle: AppStrings.t(
                          'إدارة كاملة',
                          'Full management',
                          'Gestion complète',
                        ),
                        onTap: onAdminDashboard!,
                      ),
                  ],

                  const SizedBox(height: 4),
                  _sectionLabel(
                    context,
                    AppStrings.t('الجلسة', 'Session', 'Session'),
                  ),
                  _item(
                    context: context,
                    icon: Icons.logout_rounded,
                    title: AppStrings.t(
                      'تسجيل الخروج',
                      'Sign out',
                      'Déconnexion',
                    ),
                    subtitle: AppStrings.t(
                      'إنهاء الجلسة',
                      'End session',
                      'Terminer la session',
                    ),
                    onTap: onLogout,
                    destructive: true,
                  ),

                  const SizedBox(height: 24),
                ],
              ),
            ),
            _footer(context),
          ],
        ),
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════
  // Header
  // ═══════════════════════════════════════════════════════════
  Widget _header(BuildContext context, ColorScheme cs, bool isDark) {
    final hasAvatar = avatarUrl != null && avatarUrl!.isNotEmpty;

    return Container(
      margin: const EdgeInsets.all(12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: isDark
              ? [const Color(0xFF1A2332), const Color(0xFF0F1620)]
              : [const Color(0xFF0D47A1), const Color(0xFF1E88E5)],
        ),
        borderRadius: BorderRadius.circular(AppRadius.xl),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(AppRadius.xl),
          onTap: () {
            Navigator.pop(context);
            Future.delayed(const Duration(milliseconds: 100), onProfile);
          },
          child: Directionality(
            textDirection: Directionality.of(context),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          if (isAdmin) ...[
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(
                                  0xFFD4A73C,
                                ).withValues(alpha: .25),
                                borderRadius: BorderRadius.circular(999),
                                border: Border.all(
                                  color: const Color(
                                    0xFFE8C878,
                                  ).withValues(alpha: .5),
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(
                                    Icons.workspace_premium_rounded,
                                    color: Color(0xFFE8C878),
                                    size: 11,
                                  ),
                                  const SizedBox(width: 3),
                                  Flexible(child: Text(
                                    AppStrings.t('مدير', 'Admin', 'Admin'), maxLines: 1, overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      color: Color(0xFFE8C878),
                                      fontSize: 9.5,
                                      fontWeight: FontWeight.w900,
                                    ),
                                  )),
                                ],
                              ),
                            ),
                            const SizedBox(width: 6),
                          ],
                          Flexible(
                            child: Text(
                              name.isEmpty
                                  ? AppStrings.t(
                                      'مستخدم',
                                      'User',
                                      'Utilisateur',
                                    )
                                  : name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              textAlign: TextAlign.end,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 15,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 5),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          if (phone.isNotEmpty) ...[
                            const Icon(
                              Icons.phone_rounded,
                              size: 11,
                              color: Colors.white70,
                            ),
                            const SizedBox(width: 4),
                            Flexible(
                              child: Text(
                                phone,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                textAlign: TextAlign.end,
                                style: TextStyle(
                                  color: Colors.white.withValues(alpha: .75),
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),

                Stack(
                  children: [
                    Container(
                      width: 54,
                      height: 54,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: isAdmin
                              ? const Color(0xFFE8C878).withValues(alpha: .8)
                              : Colors.white.withValues(alpha: .5),
                          width: 2,
                        ),
                      ),
                      child: ClipOval(
                        child: hasAvatar
                            ? CachedNetworkImage(
                                imageUrl: avatarUrl!,
                                fit: BoxFit.cover,
                                placeholder: (_, __) =>
                                    _avatarFallback(context),
                                errorWidget: (_, __, ___) =>
                                    _avatarFallback(context),
                              )
                            : _avatarFallback(context),
                      ),
                    ),
                    if (isVerified)
                      Positioned(
                        bottom: 0,
                        right: 0,
                        child: Container(
                          padding: const EdgeInsets.all(2),
                          decoration: BoxDecoration(
                            color: isDark
                                ? const Color(0xFF1A2332)
                                : const Color(0xFF0D47A1),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.verified_rounded,
                            color: Color(0xFF8FB8E8),
                            size: 13,
                          ),
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════
  // Item
  // ═══════════════════════════════════════════════════════════
  Widget _item({
    required BuildContext context,
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
    int badge = 0,
    bool destructive = false,
  }) {
    final cs = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final color = destructive ? cs.error : cs.primary;

    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Material(
        color: cs.surface,
        borderRadius: BorderRadius.circular(AppRadius.md),
        child: InkWell(
          borderRadius: BorderRadius.circular(AppRadius.md),
          onTap: () {
            Navigator.pop(context);
            Future.delayed(const Duration(milliseconds: 120), onTap);
          },
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(AppRadius.md),
              border: Border.all(
                color: destructive
                    ? cs.error.withValues(alpha: .25)
                    : cs.outlineVariant.withValues(alpha: .5),
              ),
            ),
            child: Directionality(
              textDirection: Directionality.of(context),
              child: Row(
                children: [
                  // Icon
                  Container(
                    width: 42,
                    height: 42,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: color.withValues(alpha: .12),
                      borderRadius: BorderRadius.circular(AppRadius.sm),
                    ),
                    child: Icon(icon, color: color, size: 20),
                  ),
                  const SizedBox(width: 12),

                  // Info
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
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: destructive ? cs.error : cs.onSurface,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          subtitle,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 11,
                            color: cs.onSurfaceVariant,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),

                  // Badge
                  if (badge > 0) ...[
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: cs.error,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        badge > 99 ? '99+' : '$badge',
                        style: TextStyle(
                          color: cs.onError,
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                  ],

                  Icon(
                    Icons.chevron_left_rounded,
                    color: cs.onSurfaceVariant.withValues(alpha: .5),
                    size: 18,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════
  Widget _sectionLabel(BuildContext context, String text) {
    final cs = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 14, 4, 8),
      child: Align(
        alignment: AlignmentDirectional.centerEnd,
        child: Text(
          text,
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w800,
            color: cs.onSurfaceVariant.withValues(alpha: .7),
            letterSpacing: 0.5,
          ),
        ),
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════
  Widget _footer(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          Container(height: 1, color: cs.outlineVariant.withValues(alpha: .5)),
          const SizedBox(height: 10),
          SafeRow(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                'Rani Hna © 2026',
                style: TextStyle(
                  fontSize: 10,
                  color: cs.onSurfaceVariant.withValues(alpha: .6),
                  letterSpacing: 0.4,
                ),
              ),
              const SizedBox(width: 6),
              Icon(
                Icons.favorite_rounded,
                size: 10,
                color: cs.error.withValues(alpha: .7),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _avatarFallback(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Container(
      color: cs.surfaceContainerHighest,
      alignment: Alignment.center,
      child: Text(
        name.isNotEmpty ? name[0].toUpperCase() : '?',
        style: TextStyle(
          color: cs.onSurface,
          fontWeight: FontWeight.w900,
          fontSize: 20,
        ),
      ),
    );
  }
}
