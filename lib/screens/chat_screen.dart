import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:image_picker/image_picker.dart';
import 'package:file_picker/file_picker.dart';

import '../core/app_strings.dart';
import '../core/app_locale.dart';
import '../core/chat_draft_service.dart';
import '../core/session_manager.dart';
import '../core/tracking_manager.dart';
import '../core/upload_service_v2.dart';
import '../models/conversation_model.dart';
import '../models/message_model.dart';
import '../services/chat_service.dart';
import '../theme/app_colors.dart';
import '../theme/app_radius.dart';
import '../widgets/common/app_loader.dart';
import '../widgets/chat/chat_actions_sheet.dart';
import '../widgets/chat/chat_background.dart';
import '../widgets/chat/chat_background_picker.dart';
import '../widgets/chat/chat_input_bar.dart';
import '../widgets/chat/forward_sheet.dart';
import '../widgets/chat/message_bubble.dart';
import '../widgets/chat/message_options_sheet.dart';
import '../widgets/chat/mute_duration_sheet.dart';
import '../widgets/chat/pinned_message_bar.dart';
import '../widgets/chat/search_in_chat_sheet.dart';
import '../widgets/chat/typing_indicator.dart';
import 'user_profile_view_screen.dart';

import 'package:test_flutter/widgets/common/safe_row.dart';
class ChatScreen extends StatefulWidget {
  final int conversationId;
  final ConversationUser? otherUser;
  final int? initialMessageId;

  const ChatScreen({
    super.key,
    required this.conversationId,
    this.otherUser,
    this.initialMessageId,
  });

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  // ═══════════════════════════════════════════════════════════════
  static const int _pageSize = 50;
  static const int _scrollThreshold = 300;
  static const int _pollIntervalSeconds = 4;
  static const int _presenceIntervalSeconds = 15;

  // ═══════════════════════════════════════════════════════════════
  final _scrollCtrl = ScrollController();
  final _messageCtrl = TextEditingController();

  Timer? _pollTimer;
  Timer? _presenceTimer;
  Timer? _stopTypingTimer;
  Timer? _draftTimer;

  // ═══════════════════════════════════════════════════════════════
  List<MessageModel> _messages = [];
  ConversationModel? _conversation;
  ConversationUser? _otherUser;
  Map<String, dynamic>? _bgConfig;
  PinnedMessage? _pinnedMessage;

  // ═══════════════════════════════════════════════════════════════
  bool _loading = true;
  bool _loadingMore = false;
  bool _hasMore = true;
  bool _sending = false;
  bool _uploading = false;

  int? _currentUserId;
  String? _currentUserName;

  List<int> _typingUsers = [];
  bool _iAmTyping = false;

  MessageModel? _replyingTo;
  bool _otherOnline = false;
  String? _otherLastSeen;
  bool _iBlockedUser = false;
  bool _userBlockedMe = false;

  final Map<int, GlobalKey> _messageKeys = {};
  int? _highlightedMessageId;

  // ═══════════════════════════════════════════════════════════════
  ColorScheme get _cs => Theme.of(context).colorScheme;
  bool get _isDark => Theme.of(context).brightness == Brightness.dark;

  // ═══════════════════════════════════════════════════════════════
  @override
  void initState() {
    super.initState();
    _otherUser = widget.otherUser;
    _init();
  }

  @override
  void dispose() {
    _pollTimer?.cancel();
    _presenceTimer?.cancel();
    _stopTypingTimer?.cancel();
    _draftTimer?.cancel();
    _messageCtrl.dispose();
    _scrollCtrl.dispose();
    ChatService.setPresence(false);
    super.dispose();
  }

  // ============================================================
  // Init
  // ============================================================
  Future<void> _init() async {
    final u = await SessionManager.getUser();
    _currentUserId = u?['id'];
    _currentUserName = u?['name'];

    await _loadConversation();
    await _loadBackground();

    final draft = await ChatDraftService.getDraft(widget.conversationId);
    if (draft != null && draft.isNotEmpty && mounted) {
      _messageCtrl.text = draft;
    }

    await _loadFirstPage();
    await ChatService.markAsRead(widget.conversationId);
    await ChatService.setPresence(true);

    if (!mounted) return;

    if (widget.initialMessageId != null) {
      await _scrollToMessage(widget.initialMessageId!);
    } else {
      _scrollToBottom(animate: false);
    }

    _pollTimer = Timer.periodic(
      const Duration(seconds: _pollIntervalSeconds),
      (_) => _pollUpdates(),
    );
    _presenceTimer = Timer.periodic(
      const Duration(seconds: _presenceIntervalSeconds),
      (_) {
        ChatService.setPresence(true);
        _refreshPresence();
      },
    );

    TrackingManager.trackScreen('ChatScreen');
  }

  // ============================================================
  // Loaders
  // ============================================================
  Future<void> _loadConversation() async {
    final conv = await ChatService.fetchConversationById(widget.conversationId);
    if (!mounted || conv == null) return;

    setState(() {
      _conversation = conv;
      _otherUser = conv.otherUser ?? _otherUser;
      _otherOnline = conv.otherUser?.isOnline ?? false;
      _otherLastSeen = conv.otherUser?.lastSeen;
      _iBlockedUser = conv.iBlockedUser;
      _userBlockedMe = conv.userBlockedMe;
      _pinnedMessage = conv.pinnedMessage;
    });
  }

  Future<void> _loadBackground() async {
    final pref = await ChatService.fetchChatPreference(
      conversationId: widget.conversationId,
    );
    if (!mounted) return;
    setState(() {
      _bgConfig = pref?['background_config'] is Map
          ? Map<String, dynamic>.from(pref!['background_config'] as Map)
          : null;
    });
  }

  Future<void> _loadFirstPage() async {
    setState(() => _loading = true);
    final msgs = await ChatService.fetchMessages(
      widget.conversationId,
      limit: _pageSize,
    );
    if (!mounted) return;
    setState(() {
      _messages = msgs;
      _hasMore = msgs.length >= _pageSize;
      _loading = false;
    });
  }

  Future<void> _loadMore() async {
    if (_loadingMore || !_hasMore || _messages.isEmpty) return;
    setState(() => _loadingMore = true);

    final oldestId = _messages.first.id;
    final older = await ChatService.fetchMessages(
      widget.conversationId,
      limit: _pageSize,
      beforeId: oldestId,
    );

    if (!mounted) return;

    final existingIds = _messages.map((m) => m.id).toSet();
    final fresh = older.where((m) => !existingIds.contains(m.id)).toList();

    setState(() {
      _messages = [...fresh, ..._messages];
      _hasMore = older.length >= _pageSize;
      _loadingMore = false;
    });
  }

  Future<void> _pollUpdates() async {
    if (!mounted) return;

    try {
      final latest = await ChatService.fetchMessages(
        widget.conversationId,
        limit: 20,
      );
      if (!mounted || latest.isEmpty) return;

      final oldCount = _messages.length;
      final lastKnownId = _messages.isNotEmpty ? _messages.last.id : 0;

      final fresh = latest.where((m) => m.id > lastKnownId).toList();
      if (fresh.isEmpty) return;

      final wasAtBottom = _isAtBottom();

      setState(() {
        _messages = [..._messages, ...fresh];
      });

      ChatService.markAsRead(widget.conversationId);

      if (wasAtBottom && _messages.length > oldCount) {
        _scrollToBottom();
      }

      final typing = await ChatService.getTypingUsers(widget.conversationId);
      if (!mounted) return;
      if (typing.length != _typingUsers.length ||
          (typing.isNotEmpty && _typingUsers.isEmpty) ||
          (typing.isEmpty && _typingUsers.isNotEmpty)) {
        setState(() => _typingUsers = typing);
      }
    } catch (_) {}
  }

  Future<void> _refreshPresence() async {
    if (_otherUser == null) return;
    final p = await ChatService.getPresence(_otherUser!.id);
    if (!mounted) return;
    setState(() {
      _otherOnline = p?['is_online'] == true;
      _otherLastSeen = p?['last_seen'];
    });
  }

  // ============================================================
  // Scroll helpers
  // ============================================================
  bool _isAtBottom() {
    if (!_scrollCtrl.hasClients) return true;
    return _scrollCtrl.position.pixels >=
        _scrollCtrl.position.maxScrollExtent - 100;
  }

  bool _isNearTop() {
    if (!_scrollCtrl.hasClients) return false;
    return _scrollCtrl.position.pixels <= _scrollThreshold;
  }

  void _scrollToBottom({bool animate = true}) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scrollCtrl.hasClients) return;
      if (animate) {
        _scrollCtrl.animateTo(
          _scrollCtrl.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      } else {
        _scrollCtrl.jumpTo(_scrollCtrl.position.maxScrollExtent);
      }
    });
  }

  Future<void> _scrollToMessage(int messageId) async {
    final idx = _messages.indexWhere((m) => m.id == messageId);

    if (idx == -1) {
      final batch = await ChatService.fetchMessages(
        widget.conversationId,
        limit: _pageSize,
        beforeId: messageId + 1,
      );

      if (!mounted) return;

      final existing = _messages.map((m) => m.id).toSet();
      final fresh = batch.where((m) => !existing.contains(m.id)).toList();

      setState(() {
        _messages = [...fresh, ..._messages];
        _hasMore = batch.length >= _pageSize;
      });
    }

    _messageKeys.putIfAbsent(messageId, () => GlobalKey());
    setState(() => _highlightedMessageId = messageId);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      final key = _messageKeys[messageId];
      final ctx = key?.currentContext;
      if (ctx != null) {
        Scrollable.ensureVisible(
          ctx,
          duration: const Duration(milliseconds: 400),
          curve: Curves.easeOut,
          alignment: 0.4,
        );
      }
      Future.delayed(const Duration(seconds: 2), () {
        if (mounted) setState(() => _highlightedMessageId = null);
      });
    });
  }

  // ============================================================
  // Send
  // ============================================================
  Future<void> _send() async {
    final text = _messageCtrl.text.trim();
    if (text.isEmpty || _sending) return;

    HapticFeedback.lightImpact();
    setState(() => _sending = true);
    _messageCtrl.clear();
    ChatDraftService.clearDraft(widget.conversationId);
    _stopTypingPing();

    final localId = 'local_${DateTime.now().millisecondsSinceEpoch}';

    final tempMsg = MessageModel(
      id: -1,
      conversationId: widget.conversationId,
      senderId: _currentUserId ?? 0,
      senderName: _currentUserName ?? '',
      senderAvatar: '',
      content: text,
      messageType: 'text',
      isRead: false,
      createdAt: DateTime.now().toIso8601String(),
      status: 'sending',
      localId: localId,
      replyTo: _replyingTo != null
          ? ReplyTo(
              id: _replyingTo!.id,
              content: _replyingTo!.content,
              caption: _replyingTo!.caption,
              messageType: _replyingTo!.messageType,
              senderId: _replyingTo!.senderId,
              senderName: _replyingTo!.senderName,
            )
          : null,
    );

    setState(() {
      _messages.add(tempMsg);
      _replyingTo = null;
    });
    _scrollToBottom();

    final res = await ChatService.sendMessage(
      conversationId: widget.conversationId,
      content: text,
      replyToId: tempMsg.replyTo?.id,
      localId: localId,
    );

    if (!mounted) return;
    setState(() => _sending = false);

    if (res['success'] == true) {
      setState(() => _messages.removeWhere((m) => m.localId == localId));
      await _pollUpdates();
    } else {
      setState(() {
        final idx = _messages.indexWhere((m) => m.localId == localId);
        if (idx != -1) {
          _messages[idx] = _messages[idx].copyWith(status: 'failed');
        }
      });
      _snack(
        res['message']?.toString() ??
            AppStrings.t('فشل الإرسال', 'Failed to send', 'Échec de l\'envoi'),
        isError: true,
      );
    }
  }

  Future<void> _retryMessage(MessageModel m) async {
    if (m.content.isEmpty && (m.mediaUrl == null || m.mediaUrl!.isEmpty)) {
      return;
    }
    HapticFeedback.mediumImpact();

    setState(() {
      final idx = _messages.indexWhere((x) => x.id == m.id);
      if (idx != -1) {
        _messages[idx] = _messages[idx].copyWith(status: 'sending');
      }
    });

    final res = await ChatService.sendMessage(
      conversationId: widget.conversationId,
      content: m.content,
      messageType: m.messageType,
      mediaUrl: m.mediaUrl,
      caption: m.caption,
      replyToId: m.replyTo?.id,
    );

    if (!mounted) return;

    if (res['success'] == true) {
      setState(() => _messages.removeWhere((x) => x.id == m.id));
      await _pollUpdates();
      _scrollToBottom();
    } else {
      setState(() {
        final idx = _messages.indexWhere((x) => x.id == m.id);
        if (idx != -1) {
          _messages[idx] = _messages[idx].copyWith(status: 'failed');
        }
      });
    }
  }

  // ============================================================
  // Media
  // ============================================================
  Future<void> _sendMedia({
    required File file,
    required String type,
    String? caption,
  }) async {
    if (_uploading) return;
    setState(() => _uploading = true);

    try {
      final upload = await UploadServiceV2.uploadFile(file: file, type: 'post');

      if (upload == null) {
        _snack(
          AppStrings.t('فشل الرفع', 'Upload failed', 'Échec du téléchargement'),
          isError: true,
        );
        return;
      }

      final res = await ChatService.sendMessage(
        conversationId: widget.conversationId,
        content: '',
        messageType: type,
        mediaUrl: upload.url,
        replyToId: _replyingTo?.id,
        caption: caption,
      );

      if (!mounted) return;

      if (res['success'] == true) {
        await _pollUpdates();
        _scrollToBottom();
      } else {
        _snack(
          res['message']?.toString() ?? AppStrings.t('فشل', 'Failed', 'Échec'),
          isError: true,
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _uploading = false;
          _replyingTo = null;
        });
      }
    }
  }

  Future<void> _pickImage(ImageSource source) async {
    try {
      final picked = await ImagePicker().pickImage(
        source: source,
        imageQuality: 70,
        maxWidth: 1600,
      );
      if (picked == null) return;
      await _sendMedia(file: File(picked.path), type: 'image');
    } catch (e) {
      _snack(
        AppStrings.t('خطأ: $e', 'Error: $e', 'Erreur : $e'),
        isError: true,
      );
    }
  }

  Future<void> _pickVideo() async {
    try {
      final picked = await ImagePicker().pickVideo(
        source: ImageSource.gallery,
        maxDuration: const Duration(minutes: 3),
      );
      if (picked == null) return;
      await _sendMedia(file: File(picked.path), type: 'video');
    } catch (e) {
      _snack(
        AppStrings.t('خطأ: $e', 'Error: $e', 'Erreur : $e'),
        isError: true,
      );
    }
  }

  Future<void> _pickFile() async {
    try {
      final res = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: [
          'pdf',
          'doc',
          'docx',
          'xls',
          'xlsx',
          'txt',
          'ppt',
          'pptx',
          'zip',
          'rar',
        ],
      );
      if (res == null || res.files.isEmpty) return;
      final f = res.files.first;
      if (f.path == null) return;
      await _sendMedia(file: File(f.path!), type: 'file');
    } catch (e) {
      _snack(
        AppStrings.t('خطأ: $e', 'Error: $e', 'Erreur : $e'),
        isError: true,
      );
    }
  }

  void _pickLocation() {
    _snack(AppStrings.t('سيتوفر قريباً', 'Coming soon', 'Bientôt disponible'));
  }

  // ============================================================
  // Voice
  // ============================================================
  Future<void> _onVoiceStart() async {
    HapticFeedback.mediumImpact();
    await Future.delayed(const Duration(milliseconds: 200));
  }

  void _onVoiceUpdate(Duration d) {}

  void _onVoiceEnd(bool cancelled) {
    if (!cancelled && mounted) {
      _snack(
        AppStrings.t(
          'سيتم تفعيل التسجيل الصوتي قريباً',
          'Voice recording coming soon',
          'Enregistrement vocal bientôt disponible',
        ),
      );
    }
  }

  // ============================================================
  // Typing + Draft
  // ============================================================
  void _onTextChanged(String text) {
    _draftTimer?.cancel();
    _draftTimer = Timer(
      const Duration(milliseconds: 600),
      () => ChatDraftService.saveDraft(widget.conversationId, text),
    );

    if (text.trim().isEmpty) {
      _stopTypingPing();
      return;
    }
    if (!_iAmTyping) {
      _iAmTyping = true;
      ChatService.setTyping(widget.conversationId);
    }
    _stopTypingTimer?.cancel();
    _stopTypingTimer = Timer(const Duration(seconds: 3), _stopTypingPing);
  }

  void _stopTypingPing() {
    _iAmTyping = false;
    _stopTypingTimer?.cancel();
  }

  // ============================================================
  // Message Actions
  // ============================================================
  void _setReply(MessageModel m) {
    HapticFeedback.selectionClick();
    setState(() => _replyingTo = m);
  }

  Future<void> _editMessage(MessageModel m) async {
    if (!m.isText) {
      _snack(
        AppStrings.t(
          'لا يمكن تعديل الوسائط',
          'Cannot edit media messages',
          'Impossible de modifier les médias',
        ),
      );
      return;
    }

    final ctrl = TextEditingController(text: m.content);
    final newText = await showDialog<String>(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.xl),
        ),
        title: Text(
          AppStrings.t('تعديل الرسالة', 'Edit message', 'Modifier le message'),
          style: const TextStyle(fontWeight: FontWeight.w900),
        ),
        content: TextField(
          controller: ctrl,
          maxLines: 5,
          autofocus: true,
          decoration: InputDecoration(
            hintText: AppStrings.t(
              'الرسالة الجديدة...',
              'New message...',
              'Nouveau message...',
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(AppStrings.t('إلغاء', 'Cancel', 'Annuler')),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, ctrl.text.trim()),
            child: Text(
              AppStrings.t('حفظ', 'Save', 'Enregistrer'),
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );

    if (newText == null || newText.isEmpty) return;

    final res = await ChatService.editMessage(m.id, newText);
    if (!mounted) return;
    if (res['success'] == true) {
      await _pollUpdates();
    } else {
      _snack(
        res['message']?.toString() ?? AppStrings.t('فشل', 'Failed', 'Échec'),
        isError: true,
      );
    }
  }

  Future<void> _deleteMessage(
    MessageModel m, {
    bool forEveryone = false,
  }) async {
    final cs = _cs;
    final ok = await _confirm(
      forEveryone
          ? AppStrings.t(
              'حذف للجميع',
              'Delete for everyone',
              'Supprimer pour tous',
            )
          : AppStrings.t(
              'حذف الرسالة',
              'Delete message',
              'Supprimer le message',
            ),
      forEveryone
          ? AppStrings.t(
              'سيتم حذف الرسالة للطرفين ولا يمكن التراجع.',
              'Message will be deleted for both parties.',
              'Le message sera supprimé pour tout le monde.',
            )
          : AppStrings.t(
              'ستُخفى الرسالة عندك فقط.',
              'Message will be hidden for you only.',
              'Le message sera masqué pour vous uniquement.',
            ),
      confirmText: AppStrings.t('حذف', 'Delete', 'Supprimer'),
      confirmColor: cs.error,
    );
    if (!ok) return;

    final res = await ChatService.deleteMessage(m.id, forEveryone: forEveryone);
    if (!mounted) return;
    if (res['success'] == true) {
      setState(() => _messages.removeWhere((x) => x.id == m.id));
    } else {
      _snack(
        res['message']?.toString() ?? AppStrings.t('فشل', 'Failed', 'Échec'),
        isError: true,
      );
    }
  }

  Future<void> _toggleReaction(MessageModel m, String reaction) async {
    HapticFeedback.selectionClick();
    final res = await ChatService.toggleMessageReaction(m.id, reaction);
    if (!mounted) return;
    if (res['success'] == true) await _pollUpdates();
  }

  void _showForwardSheet(MessageModel m) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => ForwardSheet(
        message: m,
        currentConversationId: widget.conversationId,
        onForwarded: () =>
            _snack(AppStrings.t('تم إعادة التوجيه', 'Forwarded', 'Transféré')),
      ),
    );
  }

  Future<void> _togglePinMessage(MessageModel m) async {
    if (_pinnedMessage?.id == m.id) {
      final res = await ChatService.unpinMessage(m.id);
      if (!mounted) return;
      if (res['success'] == true) {
        setState(() => _pinnedMessage = null);
        _snack(AppStrings.t('تم إلغاء التثبيت', 'Unpinned', 'Désépinglé'));
      }
    } else {
      final res = await ChatService.pinMessage(m.id);
      if (!mounted) return;
      if (res['success'] == true) {
        setState(
          () => _pinnedMessage = PinnedMessage(
            id: m.id,
            content: m.content,
            caption: m.caption,
            messageType: m.messageType,
            mediaUrl: m.mediaUrl,
            senderId: m.senderId,
            senderName: m.senderName,
            createdAt: m.createdAt,
          ),
        );
        _snack(AppStrings.t('تم التثبيت', 'Pinned', 'Épinglé'));
      }
    }
  }

  // ============================================================
  // Chat Actions
  // ============================================================
  Future<void> _pinConversation() async {
    final res = await ChatService.pinConversation(widget.conversationId);
    if (!mounted) return;
    if (res['success'] == true) {
      setState(() {
        _conversation = _conversation?.copyWith(
          isPinned: res['is_pinned'] == true,
        );
      });
      _snack(
        res['message']?.toString() ?? AppStrings.t('تم', 'Done', 'Terminé'),
      );
    }
  }

  Future<void> _muteConversation() async {
    final isMuted = _conversation?.isMuteActive == true;
    final choice = await MuteDurationSheet.show(
      context,
      isCurrentlyMuted: isMuted,
      mutedUntil: _conversation?.mutedUntil,
    );
    if (choice == null) return;

    int? duration;
    if (choice.type == MuteChoiceType.temporary) {
      duration = choice.seconds;
    } else if (choice.type == MuteChoiceType.unmute) {
      duration = 0;
    }

    final res = await ChatService.muteConversation(
      widget.conversationId,
      durationSeconds: duration,
    );
    if (!mounted) return;
    if (res['success'] == true) {
      final muted = res['is_muted'] == true;
      final until = res['muted_until']?.toString();
      setState(() {
        _conversation = _conversation?.copyWith(
          isMuted: muted,
          mutedUntil: until,
          clearMutedUntil: until == null,
        );
      });
      _snack(
        res['message']?.toString() ?? AppStrings.t('تم', 'Done', 'Terminé'),
      );
    }
  }

  Future<void> _archiveConversation() async {
    final wasArchived = _conversation?.isArchived == true;
    final res = await ChatService.archiveConversation(widget.conversationId);
    if (!mounted) return;
    if (res['success'] == true) {
      final archived = res['is_archived'] == true;
      _snack(
        archived
            ? AppStrings.t('تم الأرشفة', 'Archived', 'Archivée')
            : AppStrings.t('تم إلغاء الأرشفة', 'Unarchived', 'Désarchivée'),
      );
      if (!wasArchived && archived) Navigator.pop(context, true);
    }
  }

  Future<void> _blockUser() async {
    if (_otherUser == null) return;

    final isBlocked = _iBlockedUser;
    final cs = _cs;
    final ok = await _confirm(
      isBlocked
          ? AppStrings.t('إلغاء الحظر', 'Unblock', 'Débloquer')
          : AppStrings.t('حظر المستخدم', 'Block user', 'Bloquer'),
      isBlocked
          ? AppStrings.t(
              'سيتمكن من إرسال رسائل إليك مرة أخرى.',
              'They will be able to message you again.',
              'Il pourra vous envoyer des messages à nouveau.',
            )
          : AppStrings.t(
              'لن يتمكن من إرسال رسائل إليك.',
              'They won\'t be able to message you.',
              'Il ne pourra plus vous envoyer de messages.',
            ),
      confirmText: isBlocked
          ? AppStrings.t('إلغاء الحظر', 'Unblock', 'Débloquer')
          : AppStrings.t('حظر', 'Block', 'Bloquer'),
      confirmColor: isBlocked ? cs.primary : cs.error,
    );
    if (!ok) return;

    final res = await ChatService.toggleBlock(_otherUser!.id);
    if (!mounted) return;
    if (res['success'] == true) {
      setState(() => _iBlockedUser = res['blocked'] == true);
      _snack(
        res['message']?.toString() ?? AppStrings.t('تم', 'Done', 'Terminé'),
      );
    }
  }

  Future<void> _deleteConversation() async {
    final cs = _cs;
    final ok = await _confirm(
      AppStrings.t('حذف المحادثة', 'Delete conversation', 'Supprimer'),
      AppStrings.t(
        'سيتم حذف جميع الرسائل. لا يمكن التراجع.',
        'All messages will be deleted. Cannot be undone.',
        'Tous les messages seront supprimés.',
      ),
      confirmText: AppStrings.t('حذف نهائي', 'Delete permanently', 'Supprimer'),
      confirmColor: cs.error,
    );
    if (!ok) return;

    final res = await ChatService.deleteConversation(widget.conversationId);
    if (!mounted) return;
    if (res['success'] == true) {
      _snack(
        AppStrings.t(
          'تم حذف المحادثة',
          'Conversation deleted',
          'Discussion supprimée',
        ),
      );
      await Future.delayed(const Duration(milliseconds: 300));
      if (!mounted) return;
      Navigator.pop(context, true);
    } else {
      _snack(
        res['message']?.toString() ?? AppStrings.t('فشل', 'Failed', 'Échec'),
        isError: true,
      );
    }
  }

  // ============================================================
  // Options Menu
  // ============================================================
  void _showOptionsMenu() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (_) => ChatActionsSheet(
        conversation: _conversation,
        otherUser: _otherUser,
        showViewProfile: true,
        showSearch: true,
        showMarkRead: false,
        onViewProfile: () {
          Navigator.pop(context);
          if (_otherUser != null) {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => UserProfileViewScreen(userId: _otherUser!.id),
              ),
            );
          }
        },
        onSearch: () {
          Navigator.pop(context);
          _openSearch();
        },
        onPin: () {
          Navigator.pop(context);
          _pinConversation();
        },
        onMute: () {
          Navigator.pop(context);
          _muteConversation();
        },
        onArchive: () {
          Navigator.pop(context);
          _archiveConversation();
        },
        onBlock: () {
          Navigator.pop(context);
          _blockUser();
        },
        onDelete: () {
          Navigator.pop(context);
          _deleteConversation();
        },
      ),
    );
  }

  Future<void> _openSearch() async {
    final result = await showModalBottomSheet<int>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => SearchInChatSheet(conversationId: widget.conversationId),
    );
    if (result != null && mounted) {
      await _scrollToMessage(result);
    }
  }

  void _openBackgroundPicker() {
    ChatBackgroundPicker.show(
      context,
      conversationId: widget.conversationId,
      conversationName: _otherUser?.name ?? '',
    ).then((changed) {
      if (changed == true) _loadBackground();
    });
  }

  Future<void> _showMessageOptions(MessageModel m, bool isMine) async {
    HapticFeedback.mediumImpact();
    await showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (_) => MessageOptionsSheet(
        message: m,
        isMine: isMine,
        isPinned: _pinnedMessage?.id == m.id,
        onReply: () {
          Navigator.pop(context);
          _setReply(m);
        },
        onReact: (r) {
          Navigator.pop(context);
          _toggleReaction(m, r);
        },
        onEdit: isMine
            ? () {
                Navigator.pop(context);
                _editMessage(m);
              }
            : null,
        onCopy: () {
          Clipboard.setData(ClipboardData(text: m.content));
          Navigator.pop(context);
          _snack(AppStrings.t('تم النسخ', 'Copied', 'Copié'));
        },
        onForward: () {
          Navigator.pop(context);
          _showForwardSheet(m);
        },
        onPin: () {
          Navigator.pop(context);
          _togglePinMessage(m);
        },
        onUnpin: () {
          Navigator.pop(context);
          _togglePinMessage(m);
        },
        onDelete: () {
          Navigator.pop(context);
          _deleteMessage(m, forEveryone: isMine);
        },
        onDeleteForMe: () {
          Navigator.pop(context);
          _deleteMessage(m, forEveryone: false);
        },
      ),
    );
  }

  // ============================================================
  // Helpers
  // ============================================================
  Future<bool> _confirm(
    String title,
    String message, {
    String confirmText = '',
    Color confirmColor = AppColors.primary,
  }) async {
    final res = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.xl),
        ),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.w900)),
        content: Text(message, style: const TextStyle(height: 1.5)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(AppStrings.t('إلغاء', 'Cancel', 'Annuler')),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: confirmColor),
            child: Text(
              confirmText.isEmpty
                  ? AppStrings.t('تأكيد', 'Confirm', 'Confirmer')
                  : confirmText,
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
    return res ?? false;
  }

  void _snack(String msg, {bool isError = false}) {
    if (!mounted) return;
    final cs = _cs;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        behavior: SnackBarBehavior.floating,
        backgroundColor: isError ? cs.error : null,
      ),
    );
  }

  // ============================================================
  // Build
  // ============================================================
  @override
  Widget build(BuildContext context) {
    final isBlocked = _iBlockedUser || _userBlockedMe;

    return Directionality(
      textDirection: AppLocaleController.instance.direction,
      child: Scaffold(
        backgroundColor: _cs.surface,
        appBar: _buildAppBar(),
        body: SafeArea(
          child: ChatBackground(
            config: _bgConfig,
            child: Column(
              children: [
                if (_pinnedMessage != null)
                  PinnedMessageBar(
                    message: _pinnedMessage!,
                    currentUserId: _currentUserId,
                    onTap: () => _scrollToMessage(_pinnedMessage!.id),
                    onUnpin: () async {
                      final res = await ChatService.unpinMessage(
                        _pinnedMessage!.id,
                      );
                      if (res['success'] == true && mounted) {
                        setState(() => _pinnedMessage = null);
                      }
                    },
                  ),

                Expanded(
                  child: _loading
                      ? const AppLoader()
                      : _messages.isEmpty
                      ? _emptyState()
                      : _buildMessagesList(),
                ),

                if (isBlocked) _blockedBanner(),
                if (_replyingTo != null) _replyPreview(),

                ChatInputBar(
                  controller: _messageCtrl,
                  sending: _sending,
                  uploading: _uploading,
                  onTextChanged: _onTextChanged,
                  onSend: _send,
                  onPickImage: () => _pickImage(ImageSource.gallery),
                  onTakePhoto: () => _pickImage(ImageSource.camera),
                  onPickVideo: _pickVideo,
                  onPickFile: _pickFile,
                  onPickLocation: _pickLocation,
                  onVoiceRecordingStart: _onVoiceStart,
                  onVoiceRecordingUpdate: _onVoiceUpdate,
                  onVoiceRecordingEnd: _onVoiceEnd,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ============================================================
  // AppBar
  // ============================================================
  PreferredSizeWidget _buildAppBar() {
    final other = _otherUser;
    final cs = _cs;

    return AppBar(
      backgroundColor: cs.surface,
      foregroundColor: cs.onSurface,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      iconTheme: IconThemeData(color: cs.onSurface),
      titleSpacing: 0,
      leading: IconButton(
        icon: const Icon(Icons.arrow_back_rounded),
        onPressed: () => Navigator.pop(context, true),
      ),
      title: Row(
        children: [
          GestureDetector(
            onTap: other == null
                ? null
                : () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => UserProfileViewScreen(userId: other.id),
                    ),
                  ),
            child: Stack(
              children: [
                CircleAvatar(
                  radius: 20,
                  backgroundColor: cs.primary.withValues(alpha: 0.15),
                  backgroundImage: (other?.avatarUrl ?? '').isNotEmpty
                      ? CachedNetworkImageProvider(other!.avatarUrl)
                      : null,
                  child: (other?.avatarUrl ?? '').isEmpty
                      ? Text(
                          (other?.name ?? '?').isNotEmpty
                              ? other!.name[0].toUpperCase()
                              : '?',
                          style: TextStyle(
                            color: cs.primary,
                            fontWeight: FontWeight.bold,
                          ),
                        )
                      : null,
                ),
                if (_otherOnline)
                  Positioned(
                    bottom: 0,
                    right: 0,
                    child: Container(
                      width: 12,
                      height: 12,
                      decoration: BoxDecoration(
                        color: cs.primary,
                        shape: BoxShape.circle,
                        border: Border.all(color: cs.surface, width: 2),
                      ),
                    ),
                  ),
              ],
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
                    Flexible(
                      child: Text(
                        other?.name ??
                            AppStrings.t('المحادثة', 'Chat', 'Discussion'),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w900,
                          color: cs.onSurface,
                        ),
                      ),
                    ),
                    if (other?.isVerified == true) ...[
                      const SizedBox(width: 4),
                      Icon(Icons.verified_rounded, color: cs.primary, size: 13),
                    ],
                    if (_conversation?.isMuteActive == true) ...[
                      const SizedBox(width: 4),
                      Icon(
                        Icons.notifications_off_rounded,
                        color: cs.onSurfaceVariant,
                        size: 13,
                      ),
                    ],
                    if (_conversation?.isPinned == true) ...[
                      const SizedBox(width: 4),
                      Icon(
                        Icons.push_pin_rounded,
                        color: cs.tertiary,
                        size: 13,
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 2),
                _buildSubtitle(),
              ],
            ),
          ),
        ],
      ),
      actions: [
        IconButton(
          icon: const Icon(Icons.search_rounded),
          tooltip: AppStrings.t('بحث', 'Search', 'Rechercher'),
          onPressed: _openSearch,
        ),
        IconButton(
          icon: const Icon(Icons.more_vert_rounded),
          tooltip: AppStrings.t('خيارات', 'Options', 'Options'),
          onPressed: _showOptionsMenu,
        ),
      ],
    );
  }

  Widget _buildSubtitle() {
    final cs = _cs;

    if (_iBlockedUser || _userBlockedMe) {
      return Text(
        AppStrings.t('محظور', 'Blocked', 'Bloqué'),
        style: TextStyle(
          fontSize: 11,
          color: cs.onSurfaceVariant,
          fontWeight: FontWeight.w700,
        ),
      );
    }

    if (_typingUsers.isNotEmpty) {
      return TypingIndicator(userName: _otherUser?.name ?? '', size: 5);
    }

    if (_otherOnline) {
      return Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(
              color: cs.primary,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 4),
          Flexible(child: Text(
            AppStrings.t('متصل الآن', 'Online now', 'En ligne'), maxLines: 1, overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 11,
              color: cs.onSurfaceVariant,
              fontWeight: FontWeight.w600,
            ),
          )),
        ],
      );
    }

    if (_otherLastSeen != null && _otherLastSeen!.isNotEmpty) {
      return Text(
        _formatLastSeen(_otherLastSeen!),
        style: TextStyle(fontSize: 11, color: cs.onSurfaceVariant),
      );
    }

    return const SizedBox.shrink();
  }

  String _formatLastSeen(String iso) {
    try {
      final dt = DateTime.parse(iso.replaceFirst(' ', 'T'));
      final diff = DateTime.now().difference(dt);
      if (diff.inMinutes < 1) {
        return AppStrings.t(
          'آخر ظهور: الآن',
          'Last seen: now',
          'Vu : à l\'instant',
        );
      }
      if (diff.inMinutes < 60) {
        return AppStrings.t(
          'آخر ظهور: منذ ${diff.inMinutes} د',
          'Last seen: ${diff.inMinutes}m ago',
          'Vu : il y a ${diff.inMinutes}min',
        );
      }
      if (diff.inHours < 24) {
        return AppStrings.t(
          'آخر ظهور: منذ ${diff.inHours} س',
          'Last seen: ${diff.inHours}h ago',
          'Vu : il y a ${diff.inHours}h',
        );
      }
      if (diff.inDays < 7) {
        return AppStrings.t(
          'آخر ظهور: منذ ${diff.inDays} ي',
          'Last seen: ${diff.inDays}d ago',
          'Vu : il y a ${diff.inDays}j',
        );
      }
      return AppStrings.t(
        'آخر ظهور: ${dt.day}/${dt.month}',
        'Last seen: ${dt.day}/${dt.month}',
        'Vu : ${dt.day}/${dt.month}',
      );
    } catch (_) {
      return '';
    }
  }

  // ============================================================
  // Messages List
  // ============================================================
  Widget _buildMessagesList() {
    return NotificationListener<ScrollNotification>(
      onNotification: (notif) {
        if (notif is ScrollStartNotification && _isNearTop()) {
          _loadMore();
        }
        return false;
      },
      child: ListView.builder(
        controller: _scrollCtrl,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        itemCount: _messages.length + 1,
        itemBuilder: (_, i) {
          if (i == 0) {
            if (_loadingMore) {
              return const Padding(
                padding: EdgeInsets.symmetric(vertical: 12),
                child: Center(
                  child: SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                ),
              );
            }
            if (!_hasMore && _messages.isNotEmpty) {
              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: Center(
                  child: Text(
                    AppStrings.t(
                      'بداية المحادثة',
                      'Beginning of conversation',
                      'Début de la discussion',
                    ),
                    style: TextStyle(fontSize: 11, color: _cs.onSurfaceVariant),
                  ),
                ),
              );
            }
            return const SizedBox(height: 8);
          }

          final m = _messages[i - 1];
          final isMine = m.senderId == _currentUserId;
          final showDate =
              i == 1 ||
              _isDifferentDay(_messages[i - 2].createdAt, m.createdAt);

          final key = _messageKeys.putIfAbsent(m.id, () => GlobalKey());
          final isHighlighted = _highlightedMessageId == m.id;

          return Column(
            key: key,
            children: [
              if (showDate) _dateDivider(m.createdAt),
              AnimatedContainer(
                duration: const Duration(milliseconds: 400),
                decoration: isHighlighted
                    ? BoxDecoration(
                        color: _cs.tertiary.withValues(alpha: 0.18),
                        borderRadius: BorderRadius.circular(12),
                      )
                    : null,
                child: MessageBubble(
                  message: m,
                  isMine: isMine,
                  currentUserId: _currentUserId,
                  otherAvatar: _otherUser?.avatarUrl,
                  isPinned: _pinnedMessage?.id == m.id,
                  onReply: () => _setReply(m),
                  onEdit: isMine ? () => _editMessage(m) : null,
                  onDelete: () => _deleteMessage(m, forEveryone: isMine),
                  onDeleteForMe: () => _deleteMessage(m, forEveryone: false),
                  onForward: () => _showForwardSheet(m),
                  onReact: (r) => _toggleReaction(m, r),
                  onTapReplyPreview: m.replyTo != null
                      ? () => _scrollToMessage(m.replyTo!.id)
                      : null,
                  onLongPress: () => _showMessageOptions(m, isMine),
                  onRetry: m.isFailed ? () => _retryMessage(m) : null,
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  bool _isDifferentDay(String a, String b) {
    try {
      final da = DateTime.parse(a.replaceFirst(' ', 'T'));
      final db = DateTime.parse(b.replaceFirst(' ', 'T'));
      return da.year != db.year || da.month != db.month || da.day != db.day;
    } catch (_) {
      return false;
    }
  }

  Widget _dateDivider(String createdAt) {
    try {
      final dt = DateTime.parse(createdAt.replaceFirst(' ', 'T'));
      final now = DateTime.now();
      final yesterday = now.subtract(const Duration(days: 1));
      String label;

      if (dt.year == now.year && dt.month == now.month && dt.day == now.day) {
        label = AppStrings.t('اليوم', 'Today', 'Aujourd\'hui');
      } else if (dt.year == yesterday.year &&
          dt.month == yesterday.month &&
          dt.day == yesterday.day) {
        label = AppStrings.t('أمس', 'Yesterday', 'Hier');
      } else {
        label = '${dt.day}/${dt.month}/${dt.year}';
      }

      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Center(
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            decoration: BoxDecoration(
              color: _cs.surfaceContainerHighest,
              borderRadius: BorderRadius.circular(999),
            ),
            child: Text(
              label,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: _cs.onSurfaceVariant,
              ),
            ),
          ),
        ),
      );
    } catch (_) {
      return const SizedBox.shrink();
    }
  }

  // ============================================================
  // Empty
  // ============================================================
  Widget _emptyState() {
    final cs = _cs;
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 100,
            height: 100,
            decoration: BoxDecoration(
              color: cs.primary.withValues(alpha: 0.10),
              shape: BoxShape.circle,
            ),
            child: Icon(Icons.forum_rounded, size: 50, color: cs.primary),
          ),
          const SizedBox(height: 16),
          Text(
            AppStrings.t(
              'لا توجد رسائل بعد',
              'No messages yet',
              'Aucun message',
            ),
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w800,
              color: cs.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            AppStrings.t(
              'ابدأ المحادثة',
              'Start the conversation',
              'Démarrer la discussion',
            ),
            style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // Reply Preview
  // ============================================================
  Widget _replyPreview() {
    final cs = _cs;
    final isMyReply = _replyingTo!.senderId == _currentUserId;
    final preview = _replyingTo!.isText
        ? _replyingTo!.content
        : (_replyingTo!.caption?.isNotEmpty == true
              ? _replyingTo!.caption!
              : AppStrings.t('وسيط', 'Media', 'Média'));

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: cs.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: BorderDirectional(end: BorderSide(color: cs.primary, width: 3)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                SafeRow(
                  children: [
                    Icon(Icons.reply_rounded, size: 14, color: cs.primary),
                    const SizedBox(width: 4),
                    Text(
                      isMyReply
                          ? AppStrings.t(
                              'رد على نفسك',
                              'Replying to yourself',
                              'Vous répondez à vous-même',
                            )
                          : AppStrings.t(
                              'رد على ${_otherUser?.name}',
                              'Replying to ${_otherUser?.name}',
                              'Réponse à ${_otherUser?.name}',
                            ),
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: cs.primary,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  preview,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 11, color: cs.onSurfaceVariant),
                ),
              ],
            ),
          ),
          IconButton(
            icon: const Icon(Icons.close_rounded, size: 18),
            onPressed: () => setState(() => _replyingTo = null),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // Blocked Banner
  // ============================================================
  Widget _blockedBanner() {
    final cs = _cs;
    final iBlocked = _iBlockedUser;
    return Container(
      padding: const EdgeInsets.all(12),
      color: cs.error.withValues(alpha: 0.1),
      child: Row(
        children: [
          Icon(Icons.block_rounded, color: cs.error),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              iBlocked
                  ? AppStrings.t(
                      'لقد حظرت هذا المستخدم. ألغِ الحظر للمراسلة.',
                      'You blocked this user. Unblock to message.',
                      'Vous avez bloqué cet utilisateur.',
                    )
                  : AppStrings.t(
                      'لا يمكنك إرسال رسائل. المستخدم حظرك.',
                      'You cannot send messages. User blocked you.',
                      'Vous ne pouvez pas envoyer de messages.',
                    ),
              style: TextStyle(
                fontSize: 12,
                color: cs.error,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          if (iBlocked)
            TextButton(
              onPressed: _blockUser,
              child: Text(AppStrings.t('إلغاء الحظر', 'Unblock', 'Débloquer')),
            ),
        ],
      ),
    );
  }
}
