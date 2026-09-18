import 'package:flutter/material.dart';
import '../core/session_manager.dart';
import '../core/tracking_manager.dart';
import '../models/notification_model.dart';
import '../services/notification_service.dart';
import '../theme/app_colors.dart';
import '../theme/app_radius.dart';
import '../theme/app_shadows.dart';
import '../theme/app_text_styles.dart';
import '../widgets/common/app_empty.dart';
import '../widgets/common/app_error.dart';
import '../widgets/common/skeleton_box.dart';
import 'chat_screen.dart';
import 'conversations_screen.dart';
import 'orders_screen.dart';
import 'post_details_screen.dart';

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
  // Load (First Page)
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

  // ============================================================
  // Load More (Pagination)
  // ============================================================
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
    // تعليم كمقروء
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

    // التنقل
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
          MaterialPageRoute(
            builder: (_) => const ConversationsScreen(),
          ),
        );
        break;

      case NotificationRouteType.orders:
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => const OrdersScreen(),
          ),
        );
        break;

      case NotificationRouteType.none:
        break;
    }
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
      _snack('✅ تم تعليم الكل كمقروء');
    } else {
      _snack('❌ فشل التحديث');
    }
  }

  Future<void> _clearAll() async {
    final confirmed = await _confirm(
      'حذف الكل',
      'حذف جميع الإشعارات نهائياً؟',
    );
    if (!confirmed) return;

    final ok = await NotificationService.clearAll();
    if (!mounted) return;

    if (ok) {
      setState(() {
        _items = [];
        _hasMore = false;
      });
      _snack('✅ تم حذف الكل');
    } else {
      _snack('❌ فشل الحذف');
    }
  }

  Future<void> _deleteOne(AppNotification n) async {
    // إزالة فورية من الواجهة
    setState(() => _items.removeWhere((x) => x.id == n.id));

    final ok = await NotificationService.delete(n.id);

    if (!ok && mounted) {
      // إعادة عند الفشل
      _snack('❌ فشل الحذف');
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
                child: const Text('إلغاء'),
              ),
              TextButton(
                onPressed: () => Navigator.pop(context, true),
                style: TextButton.styleFrom(
                  foregroundColor: AppColors.error,
                ),
                child: const Text('تأكيد'),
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

  void _snack(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 2),
      ),
    );
  }

  // ============================================================
  // Build
  // ============================================================
  @override
  Widget build(BuildContext context) {
    final unreadCount = _items.where((n) => !n.isRead).length;

    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: AppBar(
        title: Row(
          children: [
            const Text('🔔 الإشعارات'),
            if (unreadCount > 0) ...[
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 8,
                  vertical: 2,
                ),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.25),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  '$unreadCount',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ],
        ),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        actions: [
          if (unreadCount > 0)
            IconButton(
              tooltip: 'تعليم الكل كمقروء',
              icon: const Icon(Icons.done_all_rounded),
              onPressed: _markAllRead,
            ),
          if (_items.isNotEmpty)
            IconButton(
              tooltip: 'حذف الكل',
              icon: const Icon(Icons.delete_sweep_rounded),
              onPressed: _clearAll,
            ),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(52),
          child: _buildFilterBar(),
        ),
      ),
      body: SafeArea(
        child: RefreshIndicator(
          color: AppColors.primary,
          onRefresh: () => _load(refresh: true),
          child: _buildBody(),
        ),
      ),
    );
  }

  // ============================================================
  // Filter Bar
  // ============================================================
  Widget _buildFilterBar() {
    return Container(
      color: AppColors.primary,
      padding: const EdgeInsets.fromLTRB(12, 0, 12, 10),
      child: Row(
        children: [
          _filterChip(
            label: '📋 الكل',
            selected: !_unreadOnly,
            onTap: () => _toggleFilter(false),
          ),
          const SizedBox(width: 8),
          _filterChip(
            label: '🔵 غير المقروءة',
            selected: _unreadOnly,
            onTap: () => _toggleFilter(true),
          ),
        ],
      ),
    );
  }

  Widget _filterChip({
    required String label,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return Material(
      color: selected
          ? Colors.white
          : Colors.white.withValues(alpha: 0.15),
      borderRadius: BorderRadius.circular(999),
      child: InkWell(
        borderRadius: BorderRadius.circular(999),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          child: Text(
            label,
            style: TextStyle(
              color: selected ? AppColors.primary : Colors.white,
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ),
    );
  }

  // ============================================================
  // Body
  // ============================================================
  Widget _buildBody() {
    if (_loading) return _buildSkeleton();

    if (_error != null) {
      return ListView(
        children: [
          const SizedBox(height: 100),
          AppError(message: _error!, onRetry: () => _load(refresh: true)),
        ],
      );
    }

    if (_items.isEmpty) return _buildEmpty();

    return _buildList();
  }

  // ============================================================
  // Skeleton
  // ============================================================
  Widget _buildSkeleton() {
    return ListView.builder(
      padding: const EdgeInsets.all(12),
      itemCount: 6,
      itemBuilder: (_, __) => const _NotificationSkeleton(),
    );
  }

  // ============================================================
  // Empty
  // ============================================================
  Widget _buildEmpty() {
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      children: [
        const SizedBox(height: 120),
        AppEmpty(
          message: _unreadOnly
              ? '🎉 لا توجد إشعارات غير مقروءة'
              : '🔔 لا توجد إشعارات بعد\nستظهر هنا التنبيهات والتفاعلات',
          icon: _unreadOnly
              ? Icons.done_all_rounded
              : Icons.notifications_off_outlined,
        ),
      ],
    );
  }

  // ============================================================
  // List
  // ============================================================
  Widget _buildList() {
    return ListView.builder(
      controller: _scrollCtrl,
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(12),
      itemCount: _items.length + (_hasMore ? 1 : 0),
      itemBuilder: (_, i) {
        if (i >= _items.length) return _buildLoaderTile();
        final n = _items[i];
        return _NotificationTile(
          notification: n,
          onTap: () => _onTap(n),
          onDismiss: () => _deleteOne(n),
        );
      },
    );
  }

  Widget _buildLoaderTile() {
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
              ? AppColors.surface
              : AppColors.primary.withValues(alpha: 0.05),
          borderRadius: BorderRadius.circular(AppRadius.lg),
          boxShadow: AppShadows.soft,
          border: Border.all(
            color: n.isRead
                ? Colors.transparent
                : AppColors.primary.withValues(alpha: 0.2),
            width: n.isRead ? 0 : 1.2,
          ),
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
                  _buildLeading(n, color),
                  const SizedBox(width: 12),
                  Expanded(child: _buildContent(n, color)),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildLeading(AppNotification n, Color color) {
    final hasAvatar =
        n.actorAvatar != null && n.actorAvatar!.isNotEmpty;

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
              color: color.withValues(alpha: 0.15),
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
          // شارة صغيرة بأيقونة النوع
          Positioned(
            bottom: -4,
            right: -4,
            child: Container(
              padding: const EdgeInsets.all(3),
              decoration: BoxDecoration(
                color: color,
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white, width: 1.5),
              ),
              child: Icon(n.icon, color: Colors.white, size: 9),
            ),
          ),
          // شارة التوثيق
          if (n.actorVerified)
            Positioned(
              top: -3,
              right: -3,
              child: Container(
                padding: const EdgeInsets.all(1.5),
                decoration: const BoxDecoration(
                  color: Colors.white,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.verified_rounded,
                  color: AppColors.info,
                  size: 11,
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildContent(AppNotification n, Color color) {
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
                style: AppTextStyles.title.copyWith(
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
          style: AppTextStyles.caption.copyWith(fontSize: 12.5),
        ),
        const SizedBox(height: 5),
        Row(
          children: [
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: 6,
                vertical: 2,
              ),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.12),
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
              color: AppColors.textHint,
            ),
            const SizedBox(width: 3),
            Text(
              n.timeAgo,
              style: TextStyle(
                fontSize: 10,
                color: AppColors.textHint,
                fontWeight: FontWeight.w600,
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
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.lg),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SkeletonBox(width: 46, height: 46, radius: 12),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: const [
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