// lib/screens/notifications_screen.dart

import 'package:flutter/material.dart';

import '../core/app_locale.dart';
import '../core/app_strings.dart';
import '../core/localized_text.dart';
import '../core/tracking_manager.dart';
import '../models/notification_model.dart';
import '../services/notification_service.dart';
import '../services/order_service.dart';
import '../models/order_model.dart';
import '../theme/app_colors.dart';
import '../theme/app_radius.dart';
import '../theme/app_shadows.dart';
import '../widgets/common/app_empty.dart';
import '../widgets/common/app_error.dart';
import '../widgets/common/skeleton_box.dart';
import 'chat_screen.dart';
import 'conversations_screen.dart';
import 'orders_screen.dart';
import 'order_details_screen.dart';
import 'post_details_screen.dart';

/// ============================================================
/// NotificationsScreen — قائمة الإشعارات
/// ============================================================
///
/// ✅ v2.0 — order_code عبر جلب الطلب الفعلي + ترجمة كاملة
///           + Dark Mode دقيق + أيقونات Material
class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  final _scrollCtrl = ScrollController();

  List<AppNotification> _items = [];
  bool _loading = true;
  bool _loadingMore = false;
  bool _hasMore = true;
  String? _error;
  bool _unreadOnly = false;

  int _offset = 0;
  static const int _perPage = 20;

  @override
  void initState() {
    super.initState();
    _scrollCtrl.addListener(_onScroll);
    _load();
  }

  @override
  void dispose() {
    _scrollCtrl.dispose();
    super.dispose();
  }

  // ============================================================
  // Load
  // ============================================================
  Future<void> _load({bool refresh = false}) async {
    setState(() {
      _loading = true;
      _error = null;
      _items = [];
      _offset = 0;
      _hasMore = true;
    });

    final list = await NotificationService.fetchNotifications(
      limit: _perPage,
      offset: 0,
      unreadOnly: _unreadOnly,
      forceRefresh: refresh,
    );

    if (!mounted) return;

    setState(() {
      _items = list;
      _offset = list.length;
      _hasMore = list.length >= _perPage;
      _loading = false;
    });

    TrackingManager.trackScreen('NotificationsScreen');
  }

  Future<void> _loadMore() async {
    if (_loadingMore || !_hasMore || _loading) return;

    setState(() => _loadingMore = true);

    final list = await NotificationService.fetchNotifications(
      limit: _perPage,
      offset: _offset,
      unreadOnly: _unreadOnly,
    );

    if (!mounted) return;

    setState(() {
      _items.addAll(list);
      _offset += list.length;
      _hasMore = list.length >= _perPage;
      _loadingMore = false;
    });
  }

  void _onScroll() {
    if (!_scrollCtrl.hasClients) return;
    final threshold = _scrollCtrl.position.maxScrollExtent - 400;
    if (_scrollCtrl.position.pixels >= threshold) _loadMore();
  }

  // ============================================================
  // Actions
  // ============================================================
  Future<void> _onTap(AppNotification n) async {
    if (!n.isRead) {
      setState(() {
        final idx = _items.indexWhere((x) => x.id == n.id);
        if (idx != -1) {
          _items[idx] = _items[idx].copyWith(
            isRead: true,
            readAt: DateTime.now(),
          );
        }
      });
      NotificationService.markAsRead(n.id);
    }

    final route = n.deepLink;
    if (!route.hasTarget) return;

    TrackingManager.trackClick(
      'notification_${n.id}',
      n.typeLabel,
      'NotificationsScreen',
    );

    switch (route.type) {
      case NotificationRouteType.post:
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => PostDetailsScreen(postId: route.id!),
          ),
        );
        break;

      case NotificationRouteType.chat:
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => ChatScreen(conversationId: route.id!),
          ),
        );
        break;

      case NotificationRouteType.conversations:
        Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const ConversationsScreen()),
        );
        break;

      case NotificationRouteType.orders:
        Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const OrdersScreen()),
        );
        break;

      case NotificationRouteType.order:
        _loadAndOpenOrder(route.id!);
        break;

      case NotificationRouteType.none:
        break;
    }
  }

  /// ✅ v2.0 — جلب الطلب الفعلي من السيرفر (مع order_code)
  Future<void> _loadAndOpenOrder(int orderId) async {
    // عرض مؤشر تحميل بسيط
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => const Center(child: CircularProgressIndicator()),
    );

    final raw = await OrderService.fetchOrderDetails(orderId);

    if (!mounted) return;
    Navigator.pop(context); // إغلاق المؤشر

    if (raw == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: LText(
            AppStrings.t(
              'تعذّر تحميل الطلب',
              'Could not load the order',
              'Impossible de charger la commande',
            ),
          ),
          behavior: SnackBarBehavior.floating,
          backgroundColor: AppColors.error,
        ),
      );
      return;
    }

    final order = OrderModel.fromJson(raw);
    if (!mounted) return;
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => OrderDetailsScreen(order: order)),
    );
  }

  Future<void> _markAllRead() async {
    if (_items.isEmpty) return;

    final ok = await NotificationService.markAllAsRead();
    if (!mounted) return;

    if (ok) {
      setState(() {
        _items = _items
            .map((n) => n.copyWith(isRead: true, readAt: DateTime.now()))
            .toList();
        if (_unreadOnly) _items = [];
      });
      _snack(
        AppStrings.t(
          '✅ تم تعليم الكل كمقروء',
          '✅ All marked as read',
          '✅ Tout marqué comme lu',
        ),
        isError: false,
      );
    } else {
      _snack(
        AppStrings.t(
          '❌ فشل التحديث',
          '❌ Update failed',
          '❌ Échec de la mise à jour',
        ),
        isError: true,
      );
    }
  }

  Future<void> _clearAll() async {
    final confirmed = await _confirm(
      AppStrings.t('حذف الكل', 'Delete all', 'Tout supprimer'),
      AppStrings.t(
        'حذف جميع الإشعارات نهائياً؟',
        'Delete all notifications permanently?',
        'Supprimer définitivement toutes les notifications ?',
      ),
    );
    if (!confirmed) return;

    final ok = await NotificationService.clearAll();
    if (!mounted) return;

    if (ok) {
      setState(() {
        _items = [];
        _hasMore = false;
      });
      _snack(
        AppStrings.t('✅ تم حذف الكل', '✅ All deleted', '✅ Tout supprimé'),
        isError: false,
      );
    } else {
      _snack(
        AppStrings.t(
          '❌ فشل الحذف',
          '❌ Delete failed',
          '❌ Échec de la suppression',
        ),
        isError: true,
      );
    }
  }

  Future<void> _deleteOne(AppNotification n) async {
    setState(() => _items.removeWhere((x) => x.id == n.id));

    final ok = await NotificationService.delete(n.id);

    if (!ok && mounted) {
      _snack(
        AppStrings.t(
          '❌ فشل الحذف',
          '❌ Delete failed',
          '❌ Échec de la suppression',
        ),
        isError: true,
      );
      _load(refresh: true);
    }
  }

  Future<bool> _confirm(String title, String message) async {
    return (await showDialog<bool>(
          context: context,
          builder: (_) => AlertDialog(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppRadius.xl),
            ),
            title: Text(title),
            content: Text(message),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: LText(AppStrings.t('إلغاء', 'Cancel', 'Annuler')),
              ),
              TextButton(
                onPressed: () => Navigator.pop(context, true),
                style: TextButton.styleFrom(foregroundColor: AppColors.error),
                child: LText(AppStrings.t('تأكيد', 'Confirm', 'Confirmer')),
              ),
            ],
          ),
        )) ??
        false;
  }

  void _toggleFilter(bool unreadOnly) {
    if (_unreadOnly == unreadOnly) return;
    setState(() => _unreadOnly = unreadOnly);
    _load(refresh: true);
  }

  void _snack(String msg, {required bool isError}) {
    if (!mounted) return;
    final scheme = Theme.of(context).colorScheme;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        behavior: SnackBarBehavior.floating,
        backgroundColor: isError
            ? AppColors.error
            : scheme.surfaceContainerHighest,
        duration: const Duration(seconds: 2),
      ),
    );
  }

  // ============================================================
  // Build
  // ============================================================
  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final unreadCount = _items.where((n) => !n.isRead).length;

    return Directionality(
      textDirection: AppLocaleController.instance.direction,
      child: Scaffold(
        backgroundColor: scheme.surface,
        appBar: AppBar(
          leading: const BackButton(),
          title: Row(
            children: [
              LText(
                AppStrings.notifications,
                style: TextStyle(
                  color: scheme.onSurface,
                  fontWeight: FontWeight.w900,
                ),
              ),
              if (unreadCount > 0) ...[
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: scheme.primary.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    '$unreadCount',
                    style: TextStyle(
                      color: scheme.primary,
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ],
            ],
          ),
          backgroundColor: scheme.surface,
          foregroundColor: scheme.onSurface,
          surfaceTintColor: Colors.transparent,
          elevation: 0,
          iconTheme: IconThemeData(color: scheme.onSurface),
          bottom: PreferredSize(
            preferredSize: const Size.fromHeight(57),
            child: Column(
              children: [
                Container(
                  height: 1,
                  color: scheme.outlineVariant.withValues(alpha: 0.4),
                ),
                Container(
                  color: scheme.surface,
                  padding: const EdgeInsets.fromLTRB(12, 8, 12, 10),
                  child: Row(
                    children: [
                      _filterChip(
                        context,
                        label: AppStrings.t('الكل', 'All', 'Tous'),
                        selected: !_unreadOnly,
                        onTap: () => _toggleFilter(false),
                        icon: Icons.inbox_rounded,
                      ),
                      const SizedBox(width: 8),
                      _filterChip(
                        context,
                        label: AppStrings.t(
                          'غير المقروءة',
                          'Unread',
                          'Non lues',
                        ),
                        selected: _unreadOnly,
                        onTap: () => _toggleFilter(true),
                        icon: Icons.mark_email_unread_rounded,
                      ),
                      const Spacer(),
                      if (unreadCount > 0)
                        IconButton(
                          tooltip: AppStrings.t(
                            'تعليم الكل كمقروء',
                            'Mark all as read',
                            'Tout marquer comme lu',
                          ),
                          icon: Icon(
                            Icons.done_all_rounded,
                            color: scheme.primary,
                            size: 20,
                          ),
                          onPressed: _markAllRead,
                        ),
                      if (_items.isNotEmpty)
                        IconButton(
                          tooltip: AppStrings.t(
                            'حذف الكل',
                            'Delete all',
                            'Tout supprimer',
                          ),
                          icon: Icon(
                            Icons.delete_sweep_rounded,
                            color: scheme.onSurfaceVariant,
                            size: 20,
                          ),
                          onPressed: _clearAll,
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        body: SafeArea(
          child: RefreshIndicator(
            color: scheme.primary,
            onRefresh: () => _load(refresh: true),
            child: _buildBody(context),
          ),
        ),
      ),
    );
  }

  // ============================================================
  // Filter Chip
  // ============================================================
  Widget _filterChip(
    BuildContext context, {
    required String label,
    required bool selected,
    required VoidCallback onTap,
    required IconData icon,
  }) {
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Material(
      color: selected
          ? scheme.primary.withValues(alpha: isDark ? 0.18 : 0.12)
          : scheme.surfaceContainerHighest.withValues(
              alpha: isDark ? 0.35 : 0.55,
            ),
      borderRadius: BorderRadius.circular(999),
      child: InkWell(
        borderRadius: BorderRadius.circular(999),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(999),
            border: Border.all(
              color: selected
                  ? scheme.primary.withValues(alpha: 0.4)
                  : scheme.outlineVariant.withValues(
                      alpha: isDark ? 0.30 : 0.55,
                    ),
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                icon,
                size: 14,
                color: selected ? scheme.primary : scheme.onSurfaceVariant,
              ),
              const SizedBox(width: 6),
              Flexible(child: Text(
                label, maxLines: 1, overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: selected ? scheme.primary : scheme.onSurface,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                ),
              )),
            ],
          ),
        ),
      ),
    );
  }

  // ============================================================
  // Body
  // ============================================================
  Widget _buildBody(BuildContext context) {
    if (_loading) return _buildSkeleton(context);

    if (_error != null) {
      return ListView(
        children: [
          const SizedBox(height: 100),
          AppError(message: _error!, onRetry: () => _load(refresh: true)),
        ],
      );
    }

    if (_items.isEmpty) return _buildEmpty(context);

    return _buildList(context);
  }

  Widget _buildSkeleton(BuildContext context) {
    return ListView.builder(
      padding: const EdgeInsets.all(12),
      itemCount: 6,
      itemBuilder: (_, __) => const _NotificationSkeleton(),
    );
  }

  Widget _buildEmpty(BuildContext context) {
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      children: [
        const SizedBox(height: 120),
        AppEmpty(
          message: _unreadOnly
              ? AppStrings.t(
                  'لا توجد إشعارات غير مقروءة',
                  'No unread notifications',
                  'Aucune notification non lue',
                )
              : '${AppStrings.noNotifications}\n${AppStrings.notificationHint}',
          icon: _unreadOnly
              ? Icons.done_all_rounded
              : Icons.notifications_off_outlined,
        ),
      ],
    );
  }

  Widget _buildList(BuildContext context) {
    return ListView.builder(
      controller: _scrollCtrl,
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(12),
      itemCount: _items.length + (_hasMore ? 1 : 0),
      itemBuilder: (_, i) {
        if (i >= _items.length) return _buildLoaderTile(context);
        final n = _items[i];
        return _NotificationTile(
          notification: n,
          onTap: () => _onTap(n),
          onDismiss: () => _deleteOne(n),
        );
      },
    );
  }

  Widget _buildLoaderTile(BuildContext context) {
    if (!_loadingMore) return const SizedBox(height: 20);
    return const Padding(
      padding: EdgeInsets.symmetric(vertical: 20),
      child: Center(
        child: SizedBox(
          width: 26,
          height: 26,
          child: CircularProgressIndicator(strokeWidth: 2.5),
        ),
      ),
    );
  }
}

// ============================================================
// Notification Tile
// ============================================================
class _NotificationTile extends StatelessWidget {
  final AppNotification notification;
  final VoidCallback onTap;
  final VoidCallback onDismiss;

  const _NotificationTile({
    required this.notification,
    required this.onTap,
    required this.onDismiss,
  });

  @override
  Widget build(BuildContext context) {
    final n = notification;
    final color = n.color;
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Dismissible(
      key: Key('notif_${n.id}'),
      direction: DismissDirection.endToStart,
      background: Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.only(right: 20),
        alignment: Alignment.centerRight,
        decoration: BoxDecoration(
          color: AppColors.error,
          borderRadius: BorderRadius.circular(AppRadius.lg),
        ),
        child: const Icon(Icons.delete_rounded, color: Colors.white),
      ),
      onDismissed: (_) => onDismiss(),
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        decoration: BoxDecoration(
          color: n.isRead
              ? (isDark
                    ? scheme.surfaceContainerHighest.withValues(alpha: 0.35)
                    : scheme.surface)
              : scheme.primary.withValues(alpha: isDark ? 0.10 : 0.05),
          borderRadius: BorderRadius.circular(AppRadius.lg),
          border: Border.all(
            color: n.isRead
                ? scheme.outlineVariant.withValues(alpha: isDark ? 0.30 : 0.55)
                : scheme.primary.withValues(alpha: isDark ? 0.30 : 0.20),
            width: n.isRead ? 1 : 1.2,
          ),
          boxShadow: isDark ? null : AppShadows.soft,
        ),
        child: Material(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(AppRadius.lg),
          child: InkWell(
            borderRadius: BorderRadius.circular(AppRadius.lg),
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildLeading(context, n, color),
                  const SizedBox(width: 12),
                  Expanded(child: _buildContent(context, n, color)),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildLeading(BuildContext context, AppNotification n, Color color) {
    final hasAvatar = n.actorAvatar != null && n.actorAvatar!.isNotEmpty;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final scheme = Theme.of(context).colorScheme;

    return SizedBox(
      width: 46,
      height: 46,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              color: color.withValues(alpha: isDark ? 0.20 : 0.15),
              borderRadius: BorderRadius.circular(AppRadius.md),
            ),
            alignment: Alignment.center,
            child: hasAvatar
                ? ClipRRect(
                    borderRadius: BorderRadius.circular(AppRadius.md),
                    child: Image.network(
                      n.actorAvatar!,
                      width: 46,
                      height: 46,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) =>
                          Icon(n.icon, color: color, size: 22),
                    ),
                  )
                : Icon(n.icon, color: color, size: 22),
          ),
          Positioned(
            bottom: -4,
            right: -4,
            child: Container(
              padding: const EdgeInsets.all(3),
              decoration: BoxDecoration(
                color: color,
                shape: BoxShape.circle,
                border: Border.all(color: scheme.surface, width: 1.5),
              ),
              child: Icon(n.icon, color: Colors.white, size: 9),
            ),
          ),
          if (n.actorVerified)
            Positioned(
              top: -3,
              right: -3,
              child: Container(
                padding: const EdgeInsets.all(1.5),
                decoration: BoxDecoration(
                  color: scheme.surface,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.verified_rounded,
                  color: isDark ? const Color(0xFF64B5F6) : AppColors.info,
                  size: 11,
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildContent(BuildContext context, AppNotification n, Color color) {
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                n.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: scheme.onSurface,
                  fontSize: 14,
                  fontWeight: n.isRead ? FontWeight.w600 : FontWeight.w800,
                ),
              ),
            ),
            if (!n.isRead)
              Container(
                width: 8,
                height: 8,
                margin: const EdgeInsets.only(left: 4),
                decoration: const BoxDecoration(
                  color: AppColors.error,
                  shape: BoxShape.circle,
                ),
              ),
          ],
        ),
        const SizedBox(height: 3),
        Text(
          n.body,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(color: scheme.onSurfaceVariant, fontSize: 12.5),
        ),
        const SizedBox(height: 5),
        Row(
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                color: color.withValues(alpha: isDark ? 0.20 : 0.12),
                borderRadius: BorderRadius.circular(4),
              ),
              child: Text(
                n.typeLabel,
                style: TextStyle(
                  fontSize: 9.5,
                  fontWeight: FontWeight.w700,
                  color: color,
                ),
              ),
            ),
            const SizedBox(width: 6),
            Icon(
              Icons.access_time_rounded,
              size: 11,
              color: scheme.onSurfaceVariant,
            ),
            const SizedBox(width: 3),
            Flexible(
              child: Text(
                n.timeAgo,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 10,
                  color: scheme.onSurfaceVariant,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

// ============================================================
// Skeleton
// ============================================================
class _NotificationSkeleton extends StatelessWidget {
  const _NotificationSkeleton();

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: isDark
            ? scheme.surfaceContainerHighest.withValues(alpha: 0.35)
            : scheme.surface,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(
          color: scheme.outlineVariant.withValues(alpha: isDark ? 0.30 : 0.55),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: const [
          SkeletonBox(width: 46, height: 46, radius: 12),
          SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SkeletonBox(width: 180, height: 14, radius: 4),
                SizedBox(height: 8),
                SkeletonBox(height: 12, radius: 4),
                SizedBox(height: 6),
                SkeletonBox(width: 220, height: 12, radius: 4),
                SizedBox(height: 10),
                Row(
                  children: [
                    SkeletonBox(width: 50, height: 16, radius: 4),
                    SizedBox(width: 8),
                    SkeletonBox(width: 40, height: 12, radius: 4),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
