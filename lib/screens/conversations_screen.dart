import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:cached_network_image/cached_network_image.dart';

import '../core/app_strings.dart';
import '../core/app_locale.dart';
import '../core/tracking_manager.dart';
import '../models/conversation_model.dart';
import '../services/chat_service.dart';
import '../theme/app_colors.dart';
import '../theme/app_radius.dart';
import '../widgets/chat/chat_actions_sheet.dart';
import '../widgets/chat/mute_duration_sheet.dart';
import '../widgets/common/app_empty.dart';
import '../widgets/common/skeleton_box.dart';
import 'archived_conversations_screen.dart';
import 'chat_screen.dart';
import 'user_profile_view_screen.dart';

import 'package:test_flutter/widgets/common/safe_row.dart';
class ConversationsScreen extends StatefulWidget {
  const ConversationsScreen({super.key});

  @override
  State<ConversationsScreen> createState() => _ConversationsScreenState();
}

class _ConversationsScreenState extends State<ConversationsScreen> {
  final _searchCtrl = TextEditingController();

  List<ConversationModel> _all = [];
  List<ConversationModel> _filtered = [];

  bool _loading = true;
  int _archivedCount = 0;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  // ============================================================
  // Theme helpers
  // ============================================================
  ColorScheme get _cs => Theme.of(context).colorScheme;
  bool get _isDark => Theme.of(context).brightness == Brightness.dark;
  Color get _textPrimary => _cs.onSurface;
  Color get _textSecondary => _cs.onSurfaceVariant;
  Color get _textHint => _cs.onSurfaceVariant.withValues(alpha: .55);

  // ============================================================
  // Load
  // ============================================================
  Future<void> _load() async {
    if (!mounted) return;
    setState(() => _loading = true);

    final list = await ChatService.fetchConversations();
    final archived = await ChatService.fetchArchivedConversations();

    if (!mounted) return;
    setState(() {
      _all = list;
      _filtered = list;
      _archivedCount = archived.length;
      _loading = false;
    });
    TrackingManager.trackScreen('ConversationsScreen');
  }

  void _onSearch(String q) {
    final query = q.trim().toLowerCase();
    setState(() {
      if (query.isEmpty) {
        _filtered = _all;
      } else {
        _filtered = _all.where((c) {
          final name = c.otherUser?.name.toLowerCase() ?? '';
          final last = c.lastMessage?.preview.toLowerCase() ?? '';
          return name.contains(query) || last.contains(query);
        }).toList();
      }
    });
  }

  // ============================================================
  // Sections
  // ============================================================
  List<ConversationModel> get _pinned =>
      _filtered.where((c) => c.isPinned).toList();

  List<ConversationModel> get _unread =>
      _filtered.where((c) => !c.isPinned && c.hasUnread).toList();

  List<ConversationModel> get _read =>
      _filtered.where((c) => !c.isPinned && !c.hasUnread).toList();

  bool get _hasAny =>
      _pinned.isNotEmpty || _unread.isNotEmpty || _read.isNotEmpty;

  // ============================================================
  // Actions
  // ============================================================
  Future<void> _openChat(ConversationModel c) async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) =>
            ChatScreen(conversationId: c.id, otherUser: c.otherUser),
      ),
    );
    _load();
  }

  void _showOptions(ConversationModel c) {
    HapticFeedback.mediumImpact();
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (_) => ChatActionsSheet(
        conversation: c,
        otherUser: c.otherUser,
        showSearch: false,
        showMarkRead: true,
        onViewProfile: () {
          Navigator.pop(context);
          if (c.otherUser != null) {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => UserProfileViewScreen(userId: c.otherUser!.id),
              ),
            );
          }
        },
        onMarkRead: () async {
          Navigator.pop(context);
          await ChatService.markAsRead(c.id);
          _load();
        },
        onPin: () async {
          Navigator.pop(context);
          await ChatService.pinConversation(c.id);
          _load();
        },
        onMute: () async {
          Navigator.pop(context);
          await _handleMute(c);
        },
        onArchive: () async {
          Navigator.pop(context);
          await _archiveConversation(c, silent: false);
        },
        onBlock: () async {
          Navigator.pop(context);
          if (c.otherUser == null) return;
          await ChatService.toggleBlock(c.otherUser!.id);
          _load();
        },
        onDelete: () async {
          Navigator.pop(context);
          await _confirmDelete(c);
        },
      ),
    );
  }

  Future<void> _handleMute(ConversationModel c) async {
    final choice = await MuteDurationSheet.show(
      context,
      isCurrentlyMuted: c.isMuteActive,
      mutedUntil: c.mutedUntil,
    );
    if (choice == null) return;

    int? duration;
    if (choice.type == MuteChoiceType.temporary) {
      duration = choice.seconds;
    } else if (choice.type == MuteChoiceType.unmute) {
      duration = 0;
    }

    await ChatService.muteConversation(c.id, durationSeconds: duration);
    _load();
  }

  Future<void> _archiveConversation(
    ConversationModel c, {
    bool silent = false,
  }) async {
    final removed = c;
    setState(() => _all.removeWhere((x) => x.id == c.id));
    _onSearch(_searchCtrl.text);

    final res = await ChatService.archiveConversation(c.id);
    if (!mounted) return;

    if (res['success'] != true) {
      setState(() => _all.add(removed));
      _onSearch(_searchCtrl.text);
      if (!silent) {
        _snack(
          AppStrings.t(
            'فشل الأرشفة',
            'Archive failed',
            'Échec de l\'archivage',
          ),
        );
      }
      return;
    }

    if (!silent) {
      _snack(AppStrings.t('تم الأرشفة', 'Archived', 'Archivée'));
    }
  }

  Future<void> _confirmDelete(ConversationModel c) async {
    final cs = _cs;
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.xl),
        ),
        title: Text(
          AppStrings.t(
            'حذف المحادثة',
            'Delete conversation',
            'Supprimer la discussion',
          ),
          style: const TextStyle(fontWeight: FontWeight.w900),
        ),
        content: Text(
          AppStrings.t(
            'حذف المحادثة مع ${c.otherUser?.name}؟',
            'Delete conversation with ${c.otherUser?.name}?',
            'Supprimer la discussion avec ${c.otherUser?.name} ?',
          ),
          style: const TextStyle(height: 1.5),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(AppStrings.t('تراجع', 'Cancel', 'Annuler')),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: cs.error),
            child: Text(
              AppStrings.t('حذف', 'Delete', 'Supprimer'),
              style: const TextStyle(fontWeight: FontWeight.w800),
            ),
          ),
        ],
      ),
    );

    if (ok != true) return;
    await _deleteConversation(c);
  }

  Future<void> _deleteConversation(ConversationModel c) async {
    final removed = c;
    setState(() => _all.removeWhere((x) => x.id == c.id));
    _onSearch(_searchCtrl.text);

    final res = await ChatService.deleteConversation(c.id);
    if (!mounted) return;

    if (res['success'] != true) {
      setState(() => _all.add(removed));
      _onSearch(_searchCtrl.text);
      _snack(
        AppStrings.t('فشل الحذف', 'Delete failed', 'Échec de la suppression'),
      );
    } else {
      _snack(AppStrings.t('تم الحذف', 'Deleted', 'Supprimée'));
    }
  }

  Future<void> _openArchived() async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const ArchivedConversationsScreen()),
    );
    _load();
  }

  void _snack(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg), behavior: SnackBarBehavior.floating),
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
          title: Text(
            AppStrings.t('الدردشات', 'Chats', 'Discussions'),
            style: TextStyle(fontWeight: FontWeight.w900, color: _cs.onSurface),
          ),
          backgroundColor: _cs.surface,
          foregroundColor: _cs.onSurface,
          surfaceTintColor: Colors.transparent,
          elevation: 0,
          iconTheme: IconThemeData(color: _cs.onSurface),
          actions: [
            if (_archivedCount > 0)
              IconButton(
                tooltip: AppStrings.t(
                  'المؤرشفة ($_archivedCount)',
                  'Archived ($_archivedCount)',
                  'Archivées ($_archivedCount)',
                ),
                icon: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    const Icon(Icons.inventory_2_rounded),
                    Positioned(
                      top: -4,
                      right: -4,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 5,
                          vertical: 1,
                        ),
                        decoration: BoxDecoration(
                          color: _cs.error,
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(color: _cs.surface, width: 1.5),
                        ),
                        constraints: const BoxConstraints(minWidth: 16),
                        alignment: Alignment.center,
                        child: Text(
                          '$_archivedCount',
                          style: TextStyle(
                            fontSize: 9,
                            fontWeight: FontWeight.w800,
                            color: _cs.onError,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                onPressed: _openArchived,
              ),
            const SizedBox(width: 4),
          ],
        ),
        body: SafeArea(child: _buildBody()),
      ),
    );
  }

  Widget _buildBody() {
    return Column(
      children: [
        _searchBar(),
        Expanded(
          child: _loading
              ? _skeletonList()
              : !_hasAny
              ? _emptyState()
              : RefreshIndicator(
                  onRefresh: _load,
                  child: CustomScrollView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    slivers: [
                      if (_pinned.isNotEmpty) ...[
                        _sectionHeader(
                          AppStrings.t('مثبّتة', 'Pinned', 'Épinglées'),
                          _pinned.length,
                          _cs.tertiary,
                        ),
                        _conversationsSliver(_pinned),
                      ],
                      if (_unread.isNotEmpty) ...[
                        _sectionHeader(
                          AppStrings.t('غير مقروءة', 'Unread', 'Non lues'),
                          _unread.length,
                          _cs.primary,
                        ),
                        _conversationsSliver(_unread),
                      ],
                      if (_read.isNotEmpty) ...[
                        _sectionHeader(
                          AppStrings.t('الكل', 'All', 'Toutes'),
                          _read.length,
                          _textSecondary,
                        ),
                        _conversationsSliver(_read),
                      ],
                      const SliverToBoxAdapter(child: SizedBox(height: 80)),
                    ],
                  ),
                ),
        ),
      ],
    );
  }

  // ============================================================
  // Search Bar
  // ============================================================
  Widget _searchBar() {
    final cs = _cs;
    return Container(
      color: cs.surface,
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
      child: TextField(
        controller: _searchCtrl,
        onChanged: _onSearch,
        textDirection: Directionality.of(context),
        decoration: InputDecoration(
          hintText: AppStrings.t(
            'ابحث في المحادثات...',
            'Search conversations...',
            'Rechercher dans les discussions...',
          ),
          hintStyle: TextStyle(fontSize: 13, color: _textHint),
          prefixIcon: Icon(Icons.search_rounded, size: 20, color: cs.primary),
          suffixIcon: _searchCtrl.text.isNotEmpty
              ? IconButton(
                  icon: const Icon(Icons.close_rounded, size: 18),
                  onPressed: () {
                    _searchCtrl.clear();
                    _onSearch('');
                  },
                )
              : null,
          filled: true,
          fillColor: cs.surfaceContainerHighest,
          contentPadding: const EdgeInsets.symmetric(vertical: 12),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(24),
            borderSide: BorderSide.none,
          ),
        ),
      ),
    );
  }

  // ============================================================
  // Section Header
  // ============================================================
  Widget _sectionHeader(String title, int count, Color color) {
    return SliverToBoxAdapter(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 6),
        child: SafeRow(
          children: [
            Container(
              width: 3,
              height: 16,
              decoration: BoxDecoration(
                color: color,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(width: 8),
            Text(
              title,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w800,
                color: _textPrimary,
              ),
            ),
            const SizedBox(width: 6),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text(
                '$count',
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w800,
                  color: color,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _conversationsSliver(List<ConversationModel> list) {
    return SliverPadding(
      padding: const EdgeInsets.symmetric(horizontal: 8),
      sliver: SliverList(
        delegate: SliverChildBuilderDelegate(
          (_, i) => _tile(list[i]),
          childCount: list.length,
        ),
      ),
    );
  }

  // ============================================================
  // Tile (Swipe: أرشفة / حذف)
  // ============================================================
  Widget _tile(ConversationModel c) {
    final other = c.otherUser;
    if (other == null) return const SizedBox.shrink();

    final cs = _cs;

    return Dismissible(
      key: Key('conv_${c.id}'),

      // Swipe → : أرشفة
      background: Container(
        margin: const EdgeInsets.only(bottom: 6),
        padding: const EdgeInsets.only(right: 22),
        alignment: Alignment.centerRight,
        decoration: BoxDecoration(
          color: cs.tertiary,
          borderRadius: BorderRadius.circular(AppRadius.lg),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.archive_rounded, color: cs.onTertiary, size: 22),
            const SizedBox(width: 8),
            Flexible(child: Text(
              AppStrings.t('أرشفة', 'Archive', 'Archiver'), maxLines: 1, overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: cs.onTertiary,
                fontSize: 13,
                fontWeight: FontWeight.w800,
              ),
            )),
          ],
        ),
      ),

      // Swipe ← : حذف
      secondaryBackground: Container(
        margin: const EdgeInsets.only(bottom: 6),
        padding: const EdgeInsets.only(left: 22),
        alignment: Alignment.centerLeft,
        decoration: BoxDecoration(
          color: cs.error,
          borderRadius: BorderRadius.circular(AppRadius.lg),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Flexible(child: Text(
              AppStrings.t('حذف', 'Delete', 'Supprimer'), maxLines: 1, overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: cs.onError,
                fontSize: 13,
                fontWeight: FontWeight.w800,
              ),
            )),
            const SizedBox(width: 8),
            Icon(Icons.delete_rounded, color: cs.onError, size: 22),
          ],
        ),
      ),

      confirmDismiss: (dir) async {
        if (dir == DismissDirection.startToEnd) return true;
        final ok = await showDialog<bool>(
          context: context,
          builder: (_) => AlertDialog(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppRadius.xl),
            ),
            title: Text(
              AppStrings.t('حذف المحادثة', 'Delete conversation', 'Supprimer'),
              style: const TextStyle(fontWeight: FontWeight.w900),
            ),
            content: Text(
              AppStrings.t(
                'حذف المحادثة مع ${other.name}؟',
                'Delete conversation with ${other.name}?',
                'Supprimer la discussion avec ${other.name} ?',
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: Text(AppStrings.t('تراجع', 'Cancel', 'Annuler')),
              ),
              TextButton(
                onPressed: () => Navigator.pop(context, true),
                style: TextButton.styleFrom(foregroundColor: cs.error),
                child: Text(
                  AppStrings.t('حذف', 'Delete', 'Supprimer'),
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
              ),
            ],
          ),
        );
        return ok == true;
      },

      onDismissed: (dir) {
        if (dir == DismissDirection.startToEnd) {
          _archiveConversation(c, silent: false);
        } else {
          _deleteConversation(c);
        }
      },

      child: GestureDetector(
        onLongPress: () => _showOptions(c),
        child: _tileContent(c),
      ),
    );
  }

  Widget _tileContent(ConversationModel c) {
    final other = c.otherUser!;
    final cs = _cs;
    final isDark = _isDark;

    return Container(
      margin: const EdgeInsets.only(bottom: 6),
      decoration: BoxDecoration(
        color: c.hasUnread
            ? cs.primary.withValues(alpha: isDark ? .08 : .04)
            : cs.surface,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: c.hasUnread
            ? Border.all(
                color: cs.primary.withValues(alpha: isDark ? .30 : .18),
                width: 1.2,
              )
            : Border.all(color: cs.outlineVariant.withValues(alpha: .4)),
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        child: InkWell(
          borderRadius: BorderRadius.circular(AppRadius.lg),
          onTap: () => _openChat(c),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              textDirection: Directionality.of(context),
              children: [
                _avatar(c),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              other.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: c.hasUnread
                                    ? FontWeight.w800
                                    : FontWeight.w700,
                                color: _textPrimary,
                              ),
                            ),
                          ),
                          if (other.isVerified) ...[
                            const SizedBox(width: 4),
                            Icon(
                              Icons.verified_rounded,
                              color: cs.primary,
                              size: 13,
                            ),
                          ],
                          const Spacer(),
                          if (c.lastMessage != null)
                            Text(
                              c.lastMessage!.time,
                              style: TextStyle(
                                fontSize: 10.5,
                                color: c.hasUnread ? cs.primary : _textHint,
                                fontWeight: c.hasUnread
                                    ? FontWeight.w700
                                    : FontWeight.w500,
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 3),
                      Row(
                        children: [
                          if (c.isPinned) ...[
                            Icon(
                              Icons.push_pin_rounded,
                              size: 12,
                              color: cs.tertiary,
                            ),
                            const SizedBox(width: 4),
                          ],
                          if (c.isMuteActive) ...[
                            Icon(
                              Icons.notifications_off_rounded,
                              size: 12,
                              color: _textHint,
                            ),
                            const SizedBox(width: 4),
                          ],
                          Expanded(
                            child: Text(
                              c.lastMessage?.preview ??
                                  AppStrings.t(
                                    'ابدأ المحادثة',
                                    'Start the conversation',
                                    'Démarrer la discussion',
                                  ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: c.hasUnread
                                    ? FontWeight.w700
                                    : FontWeight.w400,
                                color: c.hasUnread
                                    ? _textPrimary
                                    : _textSecondary,
                              ),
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
        ),
      ),
    );
  }

  Widget _avatar(ConversationModel c) {
    final other = c.otherUser!;
    final cs = _cs;

    return Stack(
      clipBehavior: Clip.none,
      children: [
        GestureDetector(
          onTap: () {
            HapticFeedback.selectionClick();
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => UserProfileViewScreen(userId: other.id),
              ),
            );
          },
          child: CircleAvatar(
            radius: 26,
            backgroundColor: cs.primary.withValues(alpha: 0.15),
            backgroundImage: other.avatarUrl.isNotEmpty
                ? CachedNetworkImageProvider(other.avatarUrl)
                : null,
            child: other.avatarUrl.isEmpty
                ? Text(
                    other.name.isNotEmpty ? other.name[0].toUpperCase() : '?',
                    style: TextStyle(
                      color: cs.primary,
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  )
                : null,
          ),
        ),
        if (other.isOnline)
          Positioned(
            bottom: 0,
            right: 0,
            child: Container(
              width: 14,
              height: 14,
              decoration: BoxDecoration(
                color: cs.primary,
                shape: BoxShape.circle,
                border: Border.all(color: cs.surface, width: 2),
              ),
            ),
          ),
        if (c.hasUnread)
          Positioned(
            top: -4,
            left: -4,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                color: cs.error,
                borderRadius: BorderRadius.circular(999),
                border: Border.all(color: cs.surface, width: 1.5),
              ),
              constraints: const BoxConstraints(minWidth: 20),
              alignment: Alignment.center,
              child: Text(
                c.unreadCount > 99 ? '99+' : '${c.unreadCount}',
                style: TextStyle(
                  color: cs.onError,
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
      ],
    );
  }

  // ============================================================
  // Loading / Empty
  // ============================================================
  Widget _skeletonList() {
    final cs = _cs;
    return ListView.builder(
      padding: const EdgeInsets.all(8),
      itemCount: 6,
      itemBuilder: (_, __) => Container(
        margin: const EdgeInsets.only(bottom: 6),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: cs.surface,
          borderRadius: BorderRadius.circular(AppRadius.lg),
          border: Border.all(color: cs.outlineVariant.withValues(alpha: .4)),
        ),
        child: Row(
          children: [
            const SkeletonBox.circle(size: 52),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: const [
                  SkeletonBox(width: 130, height: 14, radius: 4),
                  SizedBox(height: 8),
                  SkeletonBox(height: 11, radius: 4),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _emptyState() {
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        children: [
          const SizedBox(height: 120),
          AppEmpty(
            message: AppStrings.t(
              'لا توجد محادثات\nابدأ محادثة من ملف أي مستخدم',
              'No conversations\nStart a conversation from any user profile',
              'Aucune discussion\nDémarrez une conversation depuis un profil',
            ),
            icon: Icons.forum_outlined,
          ),
        ],
      ),
    );
  }
}
