import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../../core/session_manager.dart';
import '../../core/app_strings.dart';
import '../../models/comment_model.dart';
import '../../services/social_service.dart';
import '../../theme/app_radius.dart';
import '../../widgets/common/app_loader.dart';
import 'hashtag_text.dart';

class CommentSection extends StatefulWidget {
  final int postId;
  final ValueChanged<int> onCountChanged;

  const CommentSection({
    super.key,
    required this.postId,
    required this.onCountChanged,
  });

  @override
  State<CommentSection> createState() => _CommentSectionState();
}

class _CommentSectionState extends State<CommentSection> {
  final _ctrl = TextEditingController();
  final _focus = FocusNode();

  List<CommentModel> _comments = [];
  bool _loading = true;
  bool _sending = false;
  int? _replyingToId;
  int? _replyingToUserId;
  String? _replyingToName;
  int? _currentUserId;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    _focus.dispose();
    super.dispose();
  }

  // ============================================================
  ColorScheme get _cs => Theme.of(context).colorScheme;
  bool get _isDark => Theme.of(context).brightness == Brightness.dark;
  Color get _surface => _cs.surface;
  Color get _surfaceAlt => _cs.surfaceContainerHighest;
  Color get _textPrimary => _cs.onSurface;
  Color get _textSecondary => _cs.onSurfaceVariant;
  Color get _textHint => _cs.onSurfaceVariant.withValues(alpha: .55);
  Color get _border => _cs.outlineVariant.withValues(alpha: .5);

  // ============================================================
  Future<void> _load() async {
    final u = await SessionManager.getUser();
    final comments = await SocialService.fetchComments(widget.postId);

    if (!mounted) return;
    setState(() {
      _currentUserId = u?['id'];
      _comments = comments;
      _loading = false;
    });
  }

  Future<void> _send() async {
    final text = _ctrl.text.trim();
    if (text.isEmpty || _sending) return;

    setState(() => _sending = true);

    final res = await SocialService.addComment(
      postId: widget.postId,
      content: text,
      parentId: _replyingToId,
    );

    if (!mounted) return;
    setState(() {
      _sending = false;
      if (res['success'] == true) {
        _ctrl.clear();
        _focus.unfocus();
        _replyingToId = null;
        _replyingToUserId = null;
        _replyingToName = null;
      }
    });

    if (res['success'] == true) {
      await _load();
      widget.onCountChanged(_comments.length);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            res['message']?.toString() ??
                AppStrings.t('فشل الإرسال', 'Failed', 'Échec'),
          ),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  Future<void> _delete(int commentId) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.xl),
        ),
        title: Text(
          AppStrings.t('حذف التعليق', 'Delete comment', 'Supprimer'),
          style: const TextStyle(fontWeight: FontWeight.w900),
        ),
        content: Text(
          AppStrings.t(
            'هل تريد حذف هذا التعليق؟',
            'Delete this comment?',
            'Supprimer ce commentaire ?',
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
            style: TextButton.styleFrom(foregroundColor: _cs.error),
            child: Text(
              AppStrings.t('حذف', 'Delete', 'Supprimer'),
              style: const TextStyle(fontWeight: FontWeight.w800),
            ),
          ),
        ],
      ),
    );

    if (ok != true) return;

    await SocialService.deleteComment(commentId);
    await _load();
    widget.onCountChanged(_comments.length);
  }

  // ============================================================
  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        _buildInputBar(),
        Expanded(
          child: _loading
              ? const AppLoader()
              : _comments.isEmpty
              ? _buildEmpty()
              : RefreshIndicator(
                  color: _cs.primary,
                  onRefresh: _load,
                  child: ListView.builder(
                    padding: const EdgeInsets.all(12),
                    itemCount: _comments.length,
                    itemBuilder: (_, i) => _commentTile(_comments[i]),
                  ),
                ),
        ),
      ],
    );
  }

  // ============================================================
  // Input Bar
  // ============================================================
  Widget _buildInputBar() {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: _surface,
        border: Border(top: BorderSide(color: _border)),
      ),
      child: Column(
        children: [
          if (_replyingToId != null) _replyPreview(),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _ctrl,
                  focusNode: _focus,
                  maxLines: null,
                  textInputAction: TextInputAction.send,
                  onSubmitted: (_) => _send(),
                  style: TextStyle(color: _textPrimary),
                  decoration: InputDecoration(
                    hintText: _replyingToName != null
                        ? AppStrings.t(
                            'اكتب رداً لـ $_replyingToName...',
                            'Reply to $_replyingToName...',
                            'Répondre à $_replyingToName...',
                          )
                        : AppStrings.t(
                            'اكتب تعليقاً...',
                            'Write a comment...',
                            'Écrire un commentaire...',
                          ),
                    hintStyle: TextStyle(color: _textHint),
                    filled: true,
                    fillColor: _surfaceAlt,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 12,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(24),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Material(
                color: _cs.primary,
                shape: const CircleBorder(),
                child: InkWell(
                  customBorder: const CircleBorder(),
                  onTap: _sending ? null : _send,
                  child: Container(
                    width: 44,
                    height: 44,
                    alignment: Alignment.center,
                    child: _sending
                        ? SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              color: _cs.onPrimary,
                              strokeWidth: 2,
                            ),
                          )
                        : Icon(
                            Icons.send_rounded,
                            color: _cs.onPrimary,
                            size: 20,
                          ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ============================================================
  // Reply Preview
  // ============================================================
  Widget _replyPreview() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: _cs.primary.withValues(alpha: .08),
        borderRadius: BorderRadius.circular(12),
        border: Border(right: BorderSide(color: _cs.primary, width: 3)),
      ),
      child: Row(
        children: [
          Icon(Icons.reply_rounded, size: 14, color: _cs.primary),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              AppStrings.t(
                'تردّ على $_replyingToName...',
                'Replying to $_replyingToName...',
                'Réponse à $_replyingToName...',
              ),
              style: TextStyle(
                fontSize: 11.5,
                color: _cs.primary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          InkWell(
            onTap: () => setState(() {
              _replyingToId = null;
              _replyingToUserId = null;
              _replyingToName = null;
            }),
            borderRadius: BorderRadius.circular(999),
            child: Padding(
              padding: const EdgeInsets.all(2),
              child: Icon(Icons.close_rounded, size: 16, color: _cs.primary),
            ),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // Empty State
  // ============================================================
  Widget _buildEmpty() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 80,
            height: 80,
            decoration: BoxDecoration(
              color: _cs.primary.withValues(alpha: .08),
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.chat_bubble_outline_rounded,
              size: 40,
              color: _cs.primary,
            ),
          ),
          const SizedBox(height: 14),
          Text(
            AppStrings.t(
              'لا توجد تعليقات بعد',
              'No comments yet',
              'Aucun commentaire',
            ),
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: _textSecondary,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            AppStrings.t(
              'كن أول من يعلّق',
              'Be the first to comment',
              'Soyez le premier à commenter',
            ),
            style: TextStyle(fontSize: 12, color: _textHint),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // Comment Tile
  // ============================================================
  Widget _commentTile(CommentModel c) {
    final isMine = _currentUserId != null && c.userId == _currentUserId;

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _avatar(c.userAvatar, c.userName, 18),
              const SizedBox(width: 10),
              Expanded(
                child: Container(
                  padding: const EdgeInsets.all(11),
                  decoration: BoxDecoration(
                    color: _surfaceAlt,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: _border.withValues(alpha: .3)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              c.userName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w800,
                                color: _textPrimary,
                              ),
                            ),
                          ),
                          if (c.userVerified) ...[
                            const SizedBox(width: 4),
                            Icon(
                              Icons.verified_rounded,
                              color: _cs.primary,
                              size: 12,
                            ),
                          ],
                        ],
                      ),
                      const SizedBox(height: 5),
                      HashtagText(
                        text: c.content,
                        style: TextStyle(
                          fontSize: 13,
                          color: _textPrimary,
                          height: 1.45,
                        ),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        c.timeAgo,
                        style: TextStyle(
                          fontSize: 10,
                          color: _textHint,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),

          // Replies
          if (c.replies.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(right: 50, top: 8),
              child: Column(children: c.replies.map(_replyTile).toList()),
            ),

          // Actions
          Padding(
            padding: const EdgeInsets.only(right: 50, top: 4),
            child: Row(
              children: [
                _textAction(
                  icon: Icons.reply_rounded,
                  label: AppStrings.t('رد', 'Reply', 'Répondre'),
                  color: _cs.primary,
                  onTap: () {
                    setState(() {
                      _replyingToId = c.id;
                      _replyingToUserId = c.userId;
                      _replyingToName = c.userName;
                    });
                    _focus.requestFocus();
                  },
                ),
                if (isMine)
                  _textAction(
                    icon: Icons.delete_outline_rounded,
                    label: AppStrings.t('حذف', 'Delete', 'Supprimer'),
                    color: _cs.error,
                    onTap: () => _delete(c.id),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // Reply Tile
  // ============================================================
  Widget _replyTile(CommentModel r) {
    final isMine = _currentUserId != null && r.userId == _currentUserId;

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _avatar(r.userAvatar, r.userName, 14),
          const SizedBox(width: 8),
          Expanded(
            child: Container(
              padding: const EdgeInsets.all(9),
              decoration: BoxDecoration(
                color: _surfaceAlt,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: _border.withValues(alpha: .3)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          r.userName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                            color: _textPrimary,
                          ),
                        ),
                      ),
                      if (r.userVerified) ...[
                        const SizedBox(width: 4),
                        Icon(
                          Icons.verified_rounded,
                          color: _cs.primary,
                          size: 11,
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 4),
                  HashtagText(
                    text: r.content,
                    style: TextStyle(
                      fontSize: 12,
                      color: _textPrimary,
                      height: 1.4,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    r.timeAgo,
                    style: TextStyle(
                      fontSize: 9,
                      color: _textHint,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (isMine)
            InkWell(
              onTap: () => _delete(r.id),
              borderRadius: BorderRadius.circular(999),
              child: Padding(
                padding: const EdgeInsets.all(4),
                child: Icon(
                  Icons.delete_outline_rounded,
                  size: 14,
                  color: _cs.error,
                ),
              ),
            ),
        ],
      ),
    );
  }

  // ============================================================
  // Avatar Helper
  // ============================================================
  Widget _avatar(String avatar, String name, double radius) {
    return CircleAvatar(
      radius: radius,
      backgroundColor: _cs.primary.withValues(alpha: .12),
      backgroundImage: avatar.isNotEmpty
          ? CachedNetworkImageProvider(avatar)
          : null,
      child: avatar.isEmpty
          ? Text(
              name.isNotEmpty ? name[0].toUpperCase() : '?',
              style: TextStyle(
                color: _cs.primary,
                fontWeight: FontWeight.w900,
                fontSize: radius * .85,
              ),
            )
          : null,
    );
  }

  // ============================================================
  // Text Action Button
  // ============================================================
  Widget _textAction({
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback onTap,
  }) {
    return Padding(
      padding: const EdgeInsets.only(left: 4),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(8),
        child: InkWell(
          borderRadius: BorderRadius.circular(8),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, size: 14, color: color),
                const SizedBox(width: 4),
                Flexible(child: Text(
                  label, maxLines: 1, overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: color,
                  ),
                )),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
