import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../../core/app_strings.dart';
import '../../models/conversation_model.dart';
import '../../models/message_model.dart';
import '../../services/chat_service.dart';
import '../../theme/app_radius.dart';

class ForwardSheet extends StatefulWidget {
  final MessageModel message;
  final int currentConversationId;
  final VoidCallback? onForwarded;

  const ForwardSheet({
    super.key,
    required this.message,
    required this.currentConversationId,
    this.onForwarded,
  });

  @override
  State<ForwardSheet> createState() => _ForwardSheetState();
}

class _ForwardSheetState extends State<ForwardSheet> {
  List<ConversationModel> _conversations = [];
  List<ConversationModel> _filtered = [];
  bool _loading = true;
  int? _selectedId;
  bool _sending = false;
  final _searchCtrl = TextEditingController();
  String _search = '';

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

  ColorScheme get _cs => Theme.of(context).colorScheme;

  // ============================================================
  Future<void> _load() async {
    final convs = await ChatService.fetchConversations();
    if (!mounted) return;
    final list = convs
        .where((c) => c.id != widget.currentConversationId)
        .toList();
    setState(() {
      _conversations = list;
      _filtered = list;
      _loading = false;
    });
  }

  void _applySearch() {
    if (_search.isEmpty) {
      _filtered = _conversations;
    } else {
      final q = _search.toLowerCase();
      _filtered = _conversations.where((c) {
        final name = c.otherUser?.name.toLowerCase() ?? '';
        final last = c.lastMessage?.preview.toLowerCase() ?? '';
        return name.contains(q) || last.contains(q);
      }).toList();
    }
    setState(() {});
  }

  // ============================================================
  Future<void> _forward() async {
    if (_selectedId == null || _sending) return;

    setState(() => _sending = true);

    final res = await ChatService.forwardMessage(
      widget.message.id,
      _selectedId!,
    );

    if (!mounted) return;

    setState(() => _sending = false);

    if (res['success'] == true) {
      Navigator.pop(context);
      widget.onForwarded?.call();
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            res['message']?.toString() ??
                AppStrings.t('فشل', 'Failed', 'Échec'),
          ),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  // ============================================================
  // Build
  // ============================================================
  @override
  Widget build(BuildContext context) {
    final cs = _cs;
    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.8,
      ),
      decoration: BoxDecoration(
        color: cs.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // ═══ Handle ═══
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Container(
                width: 44,
                height: 4,
                decoration: BoxDecoration(
                  color: cs.outlineVariant,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
            ),
            const SizedBox(height: 16),

            // ═══ Header ═══
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: cs.primary.withValues(alpha: .12),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Icon(
                      Icons.forward_rounded,
                      color: cs.primary,
                      size: 22,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          AppStrings.t(
                            'إعادة توجيه',
                            'Forward message',
                            'Transférer le message',
                          ),
                          style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w900,
                            color: cs.onSurface,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          AppStrings.t(
                            'اختر محادثة',
                            'Choose a conversation',
                            'Choisissez une conversation',
                          ),
                          style: TextStyle(
                            fontSize: 11.5,
                            color: cs.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 16),

            // ═══ Message Preview ═══
            _buildMessagePreview(),

            const SizedBox(height: 12),

            // ═══ Search Bar ═══
            if (_conversations.length > 3) _buildSearchBar(),

            // ═══ Divider ═══
            Divider(height: 1, color: cs.outlineVariant.withValues(alpha: .5)),

            // ═══ Conversations List ═══
            Flexible(
              child: _loading
                  ? const Center(
                      child: Padding(
                        padding: EdgeInsets.all(40),
                        child: CircularProgressIndicator(),
                      ),
                    )
                  : _filtered.isEmpty
                  ? _buildEmpty()
                  : ListView.separated(
                      shrinkWrap: true,
                      itemCount: _filtered.length,
                      separatorBuilder: (_, __) => Divider(
                        height: 1,
                        color: cs.outlineVariant.withValues(alpha: .3),
                      ),
                      itemBuilder: (_, i) =>
                          _buildConversationTile(_filtered[i]),
                    ),
            ),

            // ═══ Send Button ═══
            Divider(height: 1, color: cs.outlineVariant.withValues(alpha: .5)),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
              child: SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton.icon(
                  onPressed: _selectedId == null || _sending ? null : _forward,
                  icon: _sending
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            color: Colors.white,
                            strokeWidth: 2,
                          ),
                        )
                      : const Icon(Icons.send_rounded, size: 18),
                  label: Text(
                    _sending
                        ? AppStrings.t(
                            'جاري الإرسال...',
                            'Sending...',
                            'Envoi...',
                          )
                        : AppStrings.t('إرسال', 'Send', 'Envoyer'),
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 15,
                    ),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: cs.primary,
                    foregroundColor: cs.onPrimary,
                    disabledBackgroundColor: cs.outlineVariant.withValues(
                      alpha: .5,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(AppRadius.md),
                    ),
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
  // Message Preview
  // ============================================================
  Widget _buildMessagePreview() {
    final cs = _cs;
    final msg = widget.message;

    String preview;
    IconData icon;

    switch (msg.messageType) {
      case 'image':
        preview = msg.caption?.isNotEmpty == true
            ? msg.caption!
            : AppStrings.t('صورة', 'Image', 'Image');
        icon = Icons.image_rounded;
        break;
      case 'video':
        preview = msg.caption?.isNotEmpty == true
            ? msg.caption!
            : AppStrings.t('فيديو', 'Video', 'Vidéo');
        icon = Icons.videocam_rounded;
        break;
      case 'audio':
        preview = AppStrings.t('تسجيل صوتي', 'Audio', 'Audio');
        icon = Icons.audiotrack_rounded;
        break;
      case 'file':
        preview = msg.caption?.isNotEmpty == true
            ? msg.caption!
            : AppStrings.t('ملف', 'File', 'Fichier');
        icon = Icons.insert_drive_file_rounded;
        break;
      default:
        preview = msg.content;
        icon = Icons.chat_bubble_rounded;
    }

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: cs.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: cs.outlineVariant.withValues(alpha: .5)),
      ),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: cs.primary.withValues(alpha: .12),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, size: 18, color: cs.primary),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              preview,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 12.5,
                color: cs.onSurface,
                fontWeight: FontWeight.w600,
                height: 1.4,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // Search Bar
  // ============================================================
  Widget _buildSearchBar() {
    final cs = _cs;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
      child: TextField(
        controller: _searchCtrl,
        onChanged: (v) {
          _search = v.trim();
          _applySearch();
        },
        decoration: InputDecoration(
          hintText: AppStrings.t(
            'ابحث في المحادثات',
            'Search conversations',
            'Rechercher',
          ),
          prefixIcon: const Icon(Icons.search_rounded, size: 20),
          suffixIcon: _searchCtrl.text.isNotEmpty
              ? IconButton(
                  onPressed: () {
                    _searchCtrl.clear();
                    _search = '';
                    _applySearch();
                  },
                  icon: const Icon(Icons.clear_rounded, size: 18),
                )
              : null,
          filled: true,
          fillColor: cs.surfaceContainerHighest,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 14,
            vertical: 10,
          ),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: BorderSide.none,
          ),
          isDense: true,
        ),
      ),
    );
  }

  // ============================================================
  // Conversation Tile
  // ============================================================
  Widget _buildConversationTile(ConversationModel c) {
    final cs = _cs;
    final selected = _selectedId == c.id;
    final other = c.otherUser;

    return Material(
      color: selected ? cs.primary.withValues(alpha: .08) : Colors.transparent,
      child: InkWell(
        onTap: () => setState(() => _selectedId = c.id),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Row(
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
                            other?.name ??
                                AppStrings.t('محادثة', 'Chat', 'Discussion'),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w800,
                              color: cs.onSurface,
                            ),
                          ),
                        ),
                        if (other?.isVerified == true) ...[
                          const SizedBox(width: 4),
                          Icon(
                            Icons.verified_rounded,
                            size: 13,
                            color: cs.primary,
                          ),
                        ],
                      ],
                    ),
                    if (c.lastMessage != null) ...[
                      const SizedBox(height: 3),
                      Text(
                        c.lastMessage!.preview,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 11.5,
                          color: cs.onSurfaceVariant,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 8),
              if (selected)
                Icon(Icons.check_circle_rounded, color: cs.primary, size: 22)
              else
                Container(
                  width: 22,
                  height: 22,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: cs.outlineVariant, width: 1.5),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  // ============================================================
  // Empty
  // ============================================================
  Widget _buildEmpty() {
    final cs = _cs;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(40),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.forum_outlined,
              size: 48,
              color: cs.onSurfaceVariant.withValues(alpha: .4),
            ),
            const SizedBox(height: 12),
            Text(
              _search.isNotEmpty
                  ? AppStrings.t(
                      'لا توجد نتائج مطابقة',
                      'No matching results',
                      'Aucun résultat',
                    )
                  : AppStrings.t(
                      'لا توجد محادثات أخرى',
                      'No other conversations',
                      'Aucune autre conversation',
                    ),
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: cs.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ============================================================
  // Avatar
  // ============================================================
  Widget _avatar(ConversationModel c) {
    final cs = _cs;
    final url = c.otherUser?.avatarUrl ?? '';
    final name = c.otherUser?.name ?? '?';

    return Stack(
      children: [
        CircleAvatar(
          radius: 22,
          backgroundColor: cs.primary.withValues(alpha: .15),
          backgroundImage: url.isNotEmpty
              ? CachedNetworkImageProvider(url)
              : null,
          child: url.isEmpty
              ? Text(
                  name.isNotEmpty ? name[0].toUpperCase() : '?',
                  style: TextStyle(
                    color: cs.primary,
                    fontWeight: FontWeight.w900,
                    fontSize: 16,
                  ),
                )
              : null,
        ),
        if (c.otherUser?.isOnline == true)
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
    );
  }
}
