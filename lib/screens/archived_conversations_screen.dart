// lib/screens/archived_conversations_screen.dart

import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../models/conversation_model.dart';
import '../services/chat_service.dart';
import '../theme/app_colors.dart';
import '../theme/app_radius.dart';
import '../theme/app_text_styles.dart';
import '../widgets/common/app_empty.dart';
import '../widgets/common/app_loader.dart';
import 'chat_screen.dart';
import 'user_profile_view_screen.dart';
import '../core/localized_text.dart';

class ArchivedConversationsScreen extends StatefulWidget {
  const ArchivedConversationsScreen({super.key});

  @override
  State<ArchivedConversationsScreen> createState() =>
      _ArchivedConversationsScreenState();
}

class _ArchivedConversationsScreenState
    extends State<ArchivedConversationsScreen> {
  List<ConversationModel> _items = [];
  bool _loading = true;
  final Set<int> _processingIds = {};

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final list = await ChatService.fetchArchivedConversations();
    if (!mounted) return;
    setState(() {
      _items = list;
      _loading = false;
    });
  }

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

  // ============================================================
  // Unarchive — إلغاء الأرشفة
  // ============================================================
  Future<void> _unarchive(ConversationModel c) async {
    if (_processingIds.contains(c.id)) return;

    // Optimistic UI
    final original = List<ConversationModel>.from(_items);
    setState(() {
      _processingIds.add(c.id);
      _items.removeWhere((x) => x.id == c.id);
    });

    final res = await ChatService.archiveConversation(c.id);

    if (!mounted) return;
    setState(() => _processingIds.remove(c.id));

    if (res['success'] != true) {
      // Rollback
      setState(() => _items = original);
      _snack('فشل إلغاء الأرشفة', isError: true);
      return;
    }

    _snack(
      '📂 تم إلغاء الأرشفة',
      isError: false,
      action: SnackBarAction(
        label: 'تراجع',
        textColor: AppColors.primary,
        onPressed: () => _undoUnarchive(c),
      ),
    );
  }

  Future<void> _undoUnarchive(ConversationModel c) async {
    await ChatService.archiveConversation(c.id);
    _load();
  }

  // ============================================================
  // Delete — حذف نهائي من قائمة الأرشيف
  // ============================================================
  Future<void> _deletePermanently(ConversationModel c) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.xl),
        ),
        title: const LText(
          'حذف المحادثة نهائياً',
          style: TextStyle(fontWeight: FontWeight.w900),
        ),
        content: Text(
          'سيتم حذف المحادثة مع ${c.otherUser?.name ?? "المستخدم"} من قائمتك نهائياً.\n\n'
          'ملاحظة: هذا الحذف يخصك فقط، ولن يؤثر على الطرف الآخر.',
          style: const TextStyle(height: 1.5),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const LText('تراجع'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: AppColors.error),
            child: const LText(
              'حذف',
              style: TextStyle(fontWeight: FontWeight.w800),
            ),
          ),
        ],
      ),
    );

    if (ok != true || !mounted) return;

    // Optimistic
    final original = List<ConversationModel>.from(_items);
    setState(() {
      _items.removeWhere((x) => x.id == c.id);
    });

    final res = await ChatService.deleteConversation(c.id);

    if (!mounted) return;

    if (res['success'] != true) {
      setState(() => _items = original);
      _snack('فشل الحذف', isError: true);
    } else {
      _snack('🗑️ تم الحذف نهائياً', isError: false);
    }
  }

  void _snack(String msg, {required bool isError, SnackBarAction? action}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        behavior: SnackBarBehavior.floating,
        backgroundColor: isError ? AppColors.error : null,
        action: action,
        duration: action != null
            ? const Duration(seconds: 4)
            : const Duration(seconds: 2),
      ),
    );
  }

  // ============================================================
  // Build
  // ============================================================
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        title: Row(
          children: [
            const LText('📦 المؤرشفة'),
            if (_items.isNotEmpty) ...[
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: .22),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  '${_items.length}',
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
          IconButton(
            tooltip: 'تحديث',
            icon: const Icon(Icons.refresh_rounded),
            onPressed: _load,
          ),
        ],
      ),
      body: SafeArea(
        child: _loading
            ? const AppLoader()
            : _items.isEmpty
            ? RefreshIndicator(
                onRefresh: _load,
                child: ListView(
                  children: const [
                    SizedBox(height: 100),
                    AppEmpty(
                      message:
                          '📦 لا توجد محادثات مؤرشفة\n\n'
                          'اسحب أي محادثة من القائمة الرئيسية لأرشفتها',
                      icon: Icons.inventory_2_outlined,
                    ),
                  ],
                ),
              )
            : RefreshIndicator(
                onRefresh: _load,
                child: ListView.builder(
                  padding: const EdgeInsets.all(8),
                  itemCount: _items.length,
                  itemBuilder: (_, i) => _tile(_items[i]),
                ),
              ),
      ),
    );
  }

  // ============================================================
  // Tile
  // ============================================================
  Widget _tile(ConversationModel c) {
    final other = c.otherUser;
    if (other == null) return const SizedBox.shrink();
    final processing = _processingIds.contains(c.id);

    return Dismissible(
      key: Key('archived_${c.id}'),

      // ── Swipe يمين → إلغاء أرشفة ──
      background: Container(
        margin: const EdgeInsets.only(bottom: 6),
        padding: const EdgeInsets.only(right: 22),
        alignment: Alignment.centerRight,
        decoration: BoxDecoration(
          color: AppColors.success,
          borderRadius: BorderRadius.circular(AppRadius.lg),
        ),
        child: const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.unarchive_rounded, color: Colors.white, size: 22),
            SizedBox(width: 8),
            Flexible(child: Text(
              'إلغاء الأرشفة', maxLines: 1, overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: Colors.white,
                fontSize: 13,
                fontWeight: FontWeight.w800,
              ),
            )),
          ],
        ),
      ),

      // ── Swipe يسار → حذف نهائي ──
      secondaryBackground: Container(
        margin: const EdgeInsets.only(bottom: 6),
        padding: const EdgeInsets.only(left: 22),
        alignment: Alignment.centerLeft,
        decoration: BoxDecoration(
          color: AppColors.error,
          borderRadius: BorderRadius.circular(AppRadius.lg),
        ),
        child: const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Flexible(child: Text(
              'حذف نهائي', maxLines: 1, overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: Colors.white,
                fontSize: 13,
                fontWeight: FontWeight.w800,
              ),
            )),
            SizedBox(width: 8),
            Icon(Icons.delete_forever_rounded, color: Colors.white, size: 22),
          ],
        ),
      ),

      confirmDismiss: (dir) async {
        if (processing) return false;
        return true;
      },

      onDismissed: (dir) {
        if (dir == DismissDirection.startToEnd) {
          _unarchive(c);
        } else {
          _deletePermanently(c);
        }
      },

      child: Opacity(
        opacity: processing ? .55 : 1,
        child: Container(
          margin: const EdgeInsets.only(bottom: 6),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(AppRadius.lg),
          ),
          child: Material(
            color: Colors.transparent,
            borderRadius: BorderRadius.circular(AppRadius.lg),
            child: InkWell(
              borderRadius: BorderRadius.circular(AppRadius.lg),
              onTap: processing ? null : () => _openChat(c),
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Row(
                  textDirection: Directionality.of(context),
                  children: [
                    // ─── الأفتار ───
                    GestureDetector(
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) =>
                              UserProfileViewScreen(userId: other.id),
                        ),
                      ),
                      child: CircleAvatar(
                        radius: 24,
                        backgroundColor: AppColors.primary.withValues(
                          alpha: 0.15,
                        ),
                        backgroundImage: other.avatarUrl.isNotEmpty
                            ? CachedNetworkImageProvider(other.avatarUrl)
                            : null,
                        child: other.avatarUrl.isEmpty
                            ? Text(
                                other.name.isNotEmpty
                                    ? other.name[0].toUpperCase()
                                    : '?',
                                style: const TextStyle(
                                  color: AppColors.primary,
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                ),
                              )
                            : null,
                      ),
                    ),
                    const SizedBox(width: 12),

                    // ─── المعلومات ───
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
                                  style: AppTextStyles.title.copyWith(
                                    fontSize: 14,
                                  ),
                                ),
                              ),
                              if (other.isVerified) ...[
                                const SizedBox(width: 4),
                                const Icon(
                                  Icons.verified_rounded,
                                  color: AppColors.info,
                                  size: 13,
                                ),
                              ],
                            ],
                          ),
                          const SizedBox(height: 3),
                          Text(
                            c.lastMessage?.preview ?? 'ابدأ المحادثة',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTextStyles.caption.copyWith(fontSize: 12),
                          ),
                        ],
                      ),
                    ),

                    // ─── زر إلغاء الأرشفة السريع ───
                    if (processing)
                      const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    else
                      IconButton(
                        icon: const Icon(
                          Icons.unarchive_rounded,
                          color: AppColors.success,
                          size: 22,
                        ),
                        tooltip: 'إلغاء الأرشفة',
                        onPressed: () => _unarchive(c),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
