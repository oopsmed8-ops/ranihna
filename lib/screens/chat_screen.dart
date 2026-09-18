import 'dart:async';
import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../core/api_client.dart';
import '../core/constants.dart';
import '../core/session_manager.dart';
import '../core/tracking_manager.dart';
import '../models/conversation_model.dart';
import '../models/message_model.dart';
import '../services/chat_service.dart';
import '../theme/app_colors.dart';
import '../theme/app_radius.dart';
import '../theme/app_text_styles.dart';
import '../widgets/common/app_loader.dart';
import 'user_profile_view_screen.dart';

class ChatScreen extends StatefulWidget {
  final int conversationId;
  final ConversationUser? otherUser;

  const ChatScreen({
    super.key,
    required this.conversationId,
    this.otherUser,
  });

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final _ctrl = TextEditingController();
  final _scrollCtrl = ScrollController();

  List<MessageModel> _messages = [];
  bool _loading = true;
  bool _sending = false;
  int? _currentUserId;
  Timer? _pollTimer;

  ConversationUser? _otherUser;

  @override
  void initState() {
    super.initState();
    _otherUser = widget.otherUser;
    _init();
  }

  @override
  void dispose() {
    _pollTimer?.cancel();
    _ctrl.dispose();
    _scrollCtrl.dispose();
    super.dispose();
  }

  // ============================================================
  // Init
  // ============================================================
  Future<void> _init() async {
    final u = await SessionManager.getUser();
    _currentUserId = u?['id'];

    if (_otherUser == null) {
      await _loadOtherUser();
    }

    await _load();
    await ChatService.markAsRead(widget.conversationId);

    if (!mounted) return;

    _pollTimer = Timer.periodic(const Duration(seconds: 5), (_) {
      _load(silent: true);
    });

    TrackingManager.trackScreen('ChatScreen');
  }

  Future<void> _loadOtherUser() async {
    if (_currentUserId == null) return;

    try {
      final convs = await ChatService.fetchConversations();
      for (final c in convs) {
        if (c.id == widget.conversationId) {
          if (mounted) {
            setState(() => _otherUser = c.otherUser);
          }
          break;
        }
      }
    } catch (_) {}
  }

  // ============================================================
  // Load Messages
  // ============================================================
  Future<void> _load({bool silent = false}) async {
    if (!silent) setState(() => _loading = true);

    final msgs = await ChatService.fetchMessages(widget.conversationId);

    if (!mounted) return;

    setState(() {
      _messages = msgs;
      _loading = false;
    });

    if (!silent) _scrollToBottom();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollCtrl.hasClients) {
        _scrollCtrl.animateTo(
          _scrollCtrl.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  // ============================================================
  // Send
  // ============================================================
  Future<void> _send() async {
    final text = _ctrl.text.trim();
    if (text.isEmpty || _sending) return;

    setState(() => _sending = true);
    _ctrl.clear();

    final res = await ChatService.sendMessage(
      conversationId: widget.conversationId,
      content: text,
    );

    if (!mounted) return;
    setState(() => _sending = false);

    if (res['success'] == true) {
      await _load();
      _scrollToBottom();
    }
  }

  // ============================================================
  // Delete Conversation
  // ============================================================
  Future<void> _deleteConversation() async {
    final confirmed = await _confirm(
      'حذف المحادثة',
      'هل أنت متأكد من حذف هذه المحادثة نهائياً؟\n\n'
          'سيتم حذف جميع الرسائل ولا يمكن التراجع.',
      confirmText: 'حذف نهائي',
      confirmColor: AppColors.error,
    );

    if (!confirmed) return;

    final success =
        await ChatService.deleteConversation(widget.conversationId);

    if (!mounted) return;

    if (success) {
      _snack('✅ تم حذف المحادثة');
      await Future.delayed(const Duration(milliseconds: 400));
      if (!mounted) return;
      Navigator.pop(context, true);
    } else {
      _snack('❌ فشل الحذف', isError: true);
    }
  }

  // ============================================================
  // Delete Message
  // ============================================================
  Future<void> _deleteMessage(MessageModel message) async {
    if (message.senderId != _currentUserId) {
      _snack('لا يمكنك حذف رسائل الطرف الآخر', isError: true);
      return;
    }

    final confirmed = await _confirm(
      'حذف الرسالة',
      'هل تريد حذف هذه الرسالة؟',
      confirmText: 'حذف',
      confirmColor: AppColors.error,
    );

    if (!confirmed) return;

    setState(() => _messages.removeWhere((m) => m.id == message.id));

    final success = await ChatService.deleteMessage(message.id);

    if (!mounted) return;

    if (success) {
      _snack('✅ تم حذف الرسالة');
    } else {
      _snack('❌ فشل الحذف', isError: true);
      await _load(silent: true);
    }
  }

  // ============================================================
  // Clear My Messages
  // ============================================================
  Future<void> _clearChat() async {
    final confirmed = await _confirm(
      'مسح الرسائل',
      'هل تريد مسح جميع الرسائل في هذه المحادثة؟\n\n'
          'ستُحذف الرسائل لكن تبقى المحادثة.',
      confirmText: 'مسح',
      confirmColor: AppColors.warning,
    );

    if (!confirmed) return;

    final myMessages =
        _messages.where((m) => m.senderId == _currentUserId).toList();

    if (myMessages.isEmpty) {
      _snack('لا توجد رسائل خاصة بك لحذفها', isError: true);
      return;
    }

    setState(() {
      _messages.removeWhere((m) => m.senderId == _currentUserId);
    });

    for (final msg in myMessages) {
      await ChatService.deleteMessage(msg.id);
    }

    if (!mounted) return;
    _snack('✅ تم مسح رسائلك');
  }

  // ============================================================
  // Options Menu
  // ============================================================
  void _showOptionsMenu() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (_) => Container(
        padding: const EdgeInsets.all(16),
        decoration: const BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
        child: SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 44,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.border,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(height: 16),
              Text('خيارات المحادثة',
                  style: AppTextStyles.h3.copyWith(fontSize: 16)),
              const SizedBox(height: 16),

              if (_otherUser != null)
                _optionTile(
                  icon: Icons.person_rounded,
                  color: AppColors.primary,
                  title: 'الملف الشخصي',
                  subtitle: 'عرض ملف ${_otherUser!.name}',
                  onTap: () {
                    Navigator.pop(context);
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) =>
                            UserProfileViewScreen(userId: _otherUser!.id),
                      ),
                    );
                  },
                ),

              _optionTile(
                icon: Icons.cleaning_services_rounded,
                color: AppColors.warning,
                title: 'مسح رسائلي',
                subtitle: 'حذف الرسائل التي أرسلتها',
                onTap: () {
                  Navigator.pop(context);
                  _clearChat();
                },
              ),

              _optionTile(
                icon: Icons.delete_outline_rounded,
                color: AppColors.error,
                title: 'حذف المحادثة',
                subtitle: 'حذف نهائي — لا يمكن التراجع',
                onTap: () {
                  Navigator.pop(context);
                  _deleteConversation();
                },
              ),
              const SizedBox(height: 8),
            ],
          ),
        ),
      ),
    );
  }

  Widget _optionTile({
    required IconData icon,
    required Color color,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(AppRadius.md),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(AppRadius.md),
                ),
                child: Icon(icon, color: color, size: 22),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(title, style: AppTextStyles.title),
                    Text(subtitle,
                        style:
                            AppTextStyles.caption.copyWith(fontSize: 11)),
                  ],
                ),
              ),
              const Icon(Icons.chevron_left_rounded,
                  color: AppColors.textHint),
            ],
          ),
        ),
      ),
    );
  }

  // ============================================================
  // Helpers
  // ============================================================
  Future<bool> _confirm(
    String title,
    String message, {
    String confirmText = 'تأكيد',
    Color confirmColor = AppColors.primary,
  }) async {
    final res = await showDialog<bool>(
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
            style: TextButton.styleFrom(foregroundColor: confirmColor),
            child: Text(confirmText,
                style: const TextStyle(fontWeight: FontWeight.w700)),
          ),
        ],
      ),
    );
    return res ?? false;
  }

  void _snack(String msg, {bool isError = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        behavior: SnackBarBehavior.floating,
        backgroundColor: isError ? AppColors.error : null,
      ),
    );
  }

  // ============================================================
  // Build
  // ============================================================
  @override
  Widget build(BuildContext context) {
    final other = _otherUser;

    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: AppBar(
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        title: Row(
          children: [
            GestureDetector(
              onTap: other == null
                  ? null
                  : () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) =>
                              UserProfileViewScreen(userId: other.id),
                        ),
                      ),
              child: CircleAvatar(
                radius: 18,
                backgroundColor: Colors.white.withValues(alpha: 0.25),
                backgroundImage: (other?.avatarUrl ?? '').isNotEmpty
                    ? CachedNetworkImageProvider(other!.avatarUrl)
                    : null,
                child: (other?.avatarUrl ?? '').isEmpty
                    ? Text(
                        (other?.name ?? '?').isNotEmpty
                            ? other!.name[0].toUpperCase()
                            : '?',
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                        ),
                      )
                    : null,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    other?.name ?? 'المحادثة',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        fontSize: 15, fontWeight: FontWeight.w700),
                  ),
                  if (other?.isVerified == true)
                    const Text(
                      'موثّق ✓',
                      style: TextStyle(
                          fontSize: 10, color: Colors.white70),
                    ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.more_vert_rounded),
            tooltip: 'خيارات',
            onPressed: _showOptionsMenu,
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: _loading
                  ? const AppLoader()
                  : _messages.isEmpty
                      ? Center(
                          child: Text(
                            'لا توجد رسائل بعد\nابدأ المحادثة 👋',
                            textAlign: TextAlign.center,
                            style: AppTextStyles.bodyMuted,
                          ),
                        )
                      : ListView.builder(
                          controller: _scrollCtrl,
                          padding: const EdgeInsets.all(12),
                          itemCount: _messages.length,
                          itemBuilder: (_, i) =>
                              _messageBubble(_messages[i], i),
                        ),
            ),
            _inputBar(),
          ],
        ),
      ),
    );
  }

  // ============================================================
  // Message Bubble
  // ============================================================
  Widget _messageBubble(MessageModel m, int index) {
    final isMine = m.senderId == _currentUserId;

    final showDate = index == 0 ||
        _isDifferentDay(_messages[index - 1].createdAt, m.createdAt);

    return Column(
      children: [
        if (showDate) _dateDivider(m.createdAt),
        Align(
          alignment: isMine ? Alignment.centerLeft : Alignment.centerRight,
          child: GestureDetector(
            onLongPress: isMine ? () => _showMessageOptions(m) : null,
            child: Container(
              margin: const EdgeInsets.only(bottom: 6),
              constraints: BoxConstraints(
                maxWidth: MediaQuery.of(context).size.width * 0.75,
              ),
              padding: const EdgeInsets.symmetric(
                  horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: isMine ? AppColors.primary : AppColors.surface,
                borderRadius: BorderRadius.only(
                  topLeft: const Radius.circular(16),
                  topRight: const Radius.circular(16),
                  bottomLeft: Radius.circular(isMine ? 16 : 4),
                  bottomRight: Radius.circular(isMine ? 4 : 16),
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.05),
                    blurRadius: 4,
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (m.isImage || m.isVideo)
                    ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: CachedNetworkImage(
                        imageUrl: m.mediaUrl ?? '',
                        width: 200,
                        fit: BoxFit.cover,
                        placeholder: (_, __) =>
                            Container(color: AppColors.surfaceAlt),
                        errorWidget: (_, __, ___) => Container(
                          width: 200,
                          height: 120,
                          color: AppColors.surfaceAlt,
                          child: const Icon(Icons.image_not_supported),
                        ),
                      ),
                    ),
                  if (m.content.isNotEmpty)
                    Padding(
                      padding: EdgeInsets.only(
                          top: (m.isImage || m.isVideo) ? 6 : 0),
                      child: Text(
                        m.content,
                        style: TextStyle(
                          color:
                              isMine ? Colors.white : AppColors.textPrimary,
                          fontSize: 14,
                          height: 1.4,
                        ),
                      ),
                    ),
                  const SizedBox(height: 3),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        m.time,
                        style: TextStyle(
                          fontSize: 10,
                          color: isMine
                              ? Colors.white70
                              : AppColors.textHint,
                        ),
                      ),
                      if (isMine) ...[
                        const SizedBox(width: 4),
                        Icon(
                          m.isRead
                              ? Icons.done_all_rounded
                              : Icons.done_rounded,
                          size: 12,
                          color:
                              m.isRead ? AppColors.info : Colors.white70,
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  void _showMessageOptions(MessageModel message) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (_) => Container(
        padding: const EdgeInsets.all(16),
        decoration: const BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
        child: SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 44,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.border,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(height: 16),
              _optionTile(
                icon: Icons.delete_outline_rounded,
                color: AppColors.error,
                title: 'حذف الرسالة',
                subtitle: message.content.length > 30
                    ? '${message.content.substring(0, 30)}...'
                    : message.content,
                onTap: () {
                  Navigator.pop(context);
                  _deleteMessage(message);
                },
              ),
              const SizedBox(height: 8),
            ],
          ),
        ),
      ),
    );
  }

  bool _isDifferentDay(String a, String b) {
    try {
      final da = DateTime.parse(a.replaceFirst(' ', 'T'));
      final db = DateTime.parse(b.replaceFirst(' ', 'T'));
      return da.day != db.day || da.month != db.month || da.year != db.year;
    } catch (_) {
      return false;
    }
  }

  Widget _dateDivider(String createdAt) {
    try {
      final dt = DateTime.parse(createdAt.replaceFirst(' ', 'T'));
      final now = DateTime.now();
      String label;
      if (dt.day == now.day &&
          dt.month == now.month &&
          dt.year == now.year) {
        label = 'اليوم';
      } else if (dt.day == now.subtract(const Duration(days: 1)).day) {
        label = 'أمس';
      } else {
        label = '${dt.day}/${dt.month}/${dt.year}';
      }

      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: Center(
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: AppColors.surfaceAlt,
              borderRadius: BorderRadius.circular(999),
            ),
            child: Text(label,
                style: AppTextStyles.caption.copyWith(fontSize: 11)),
          ),
        ),
      );
    } catch (_) {
      return const SizedBox.shrink();
    }
  }

  // ============================================================
  // Input Bar
  // ============================================================
  Widget _inputBar() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(top: BorderSide(color: AppColors.divider)),
      ),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              controller: _ctrl,
              maxLines: null,
              textInputAction: TextInputAction.send,
              onSubmitted: (_) => _send(),
              decoration: InputDecoration(
                hintText: 'اكتب رسالة...',
                filled: true,
                fillColor: AppColors.surfaceAlt,
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(24),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          Material(
            color: AppColors.primary,
            shape: const CircleBorder(),
            child: InkWell(
              customBorder: const CircleBorder(),
              onTap: _sending ? null : _send,
              child: Container(
                width: 44,
                height: 44,
                alignment: Alignment.center,
                child: _sending
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          color: Colors.white,
                          strokeWidth: 2,
                        ),
                      )
                    : const Icon(Icons.send_rounded,
                        color: Colors.white, size: 20),
              ),
            ),
          ),
        ],
      ),
    );
  }
}