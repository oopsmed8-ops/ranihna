import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../../core/session_manager.dart';
import '../../models/comment_model.dart';
import '../../services/social_service.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_radius.dart';
import '../../theme/app_text_styles.dart';
import '../../widgets/common/app_loader.dart';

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
    setState(() => _sending = false);

    if (res['success'] == true) {
      _ctrl.clear();
      _focus.unfocus();
      setState(() => _replyingToId = null);
      await _load();
      widget.onCountChanged(_comments.length);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(res['message']?.toString() ?? 'فشل')),
      );
    }
  }

  Future<void> _delete(int commentId) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.xl)),
        title: const Text('حذف التعليق'),
        content: const Text('هل تريد حذف هذا التعليق؟'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('إلغاء'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: AppColors.error),
            child: const Text('حذف'),
          ),
        ],
      ),
    );

    if (ok != true) return;

    await SocialService.deleteComment(commentId);
    await _load();
    widget.onCountChanged(_comments.length);
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        // Input
        Container(
          padding: const EdgeInsets.all(12),
          decoration: const BoxDecoration(
            color: AppColors.surface,
            border: Border(top: BorderSide(color: AppColors.divider)),
          ),
          child: Column(
            children: [
              if (_replyingToId != null)
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 12, vertical: 6),
                  margin: const EdgeInsets.only(bottom: 6),
                  decoration: BoxDecoration(
                    color: AppColors.info.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(AppRadius.sm),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.reply_rounded,
                          size: 14, color: AppColors.info),
                      const SizedBox(width: 6),
                      const Expanded(
                        child: Text('تردّ على تعليق...',
                            style: TextStyle(
                                fontSize: 11, color: AppColors.info)),
                      ),
                      IconButton(
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints(),
                        icon: const Icon(Icons.close_rounded, size: 16),
                        onPressed: () =>
                            setState(() => _replyingToId = null),
                      ),
                    ],
                  ),
                ),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _ctrl,
                      focusNode: _focus,
                      maxLines: null,
                      textInputAction: TextInputAction.send,
                      onSubmitted: (_) => _send(),
                      decoration: InputDecoration(
                        hintText: 'اكتب تعليقاً...',
                        filled: true,
                        fillColor: AppColors.surfaceAlt,
                        contentPadding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 10),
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
            ],
          ),
        ),

        // List
        Expanded(
          child: _loading
              ? const AppLoader()
              : _comments.isEmpty
                  ? Center(
                      child: Text(
                        'لا توجد تعليقات بعد\nكن أول من يعلّق',
                        textAlign: TextAlign.center,
                        style: AppTextStyles.bodyMuted,
                      ),
                    )
                  : RefreshIndicator(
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

  Widget _commentTile(CommentModel c) {
    final isMine = _currentUserId != null && c.userId == _currentUserId;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              CircleAvatar(
                radius: 18,
                backgroundColor: AppColors.primary.withValues(alpha: 0.15),
                backgroundImage: c.userAvatar.isNotEmpty
                    ? CachedNetworkImageProvider(c.userAvatar)
                    : null,
                child: c.userAvatar.isEmpty
                    ? Text(
                        c.userName.isNotEmpty
                            ? c.userName[0].toUpperCase()
                            : '?',
                        style: const TextStyle(
                          color: AppColors.primary,
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                        ),
                      )
                    : null,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceAlt,
                    borderRadius: BorderRadius.circular(AppRadius.md),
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
                              style: AppTextStyles.title.copyWith(fontSize: 13),
                            ),
                          ),
                          if (c.userVerified) ...[
                            const SizedBox(width: 4),
                            const Icon(Icons.verified_rounded,
                                color: AppColors.info, size: 12),
                          ],
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(c.content, style: AppTextStyles.body.copyWith(fontSize: 13)),
                      const SizedBox(height: 4),
                      Text(c.timeAgo,
                          style: AppTextStyles.caption.copyWith(fontSize: 10)),
                    ],
                  ),
                ),
              ),
            ],
          ),
          // Replies
          if (c.replies.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(right: 50, top: 6),
              child: Column(
                children: c.replies.map(_replyTile).toList(),
              ),
            ),
          // Actions
          Padding(
            padding: const EdgeInsets.only(right: 50, top: 4),
            child: Row(
              children: [
                TextButton.icon(
                  onPressed: () {
                    setState(() => _replyingToId = c.id);
                    _focus.requestFocus();
                  },
                  icon: const Icon(Icons.reply_rounded, size: 14),
                  label: const Text('رد', style: TextStyle(fontSize: 11)),
                  style: TextButton.styleFrom(
                    foregroundColor: AppColors.primary,
                    padding: const EdgeInsets.symmetric(horizontal: 6),
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                ),
                if (isMine)
                  TextButton.icon(
                    onPressed: () => _delete(c.id),
                    icon: const Icon(Icons.delete_outline_rounded, size: 14),
                    label: const Text('حذف', style: TextStyle(fontSize: 11)),
                    style: TextButton.styleFrom(
                      foregroundColor: AppColors.error,
                      padding: const EdgeInsets.symmetric(horizontal: 6),
                      minimumSize: Size.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _replyTile(CommentModel r) {
    final isMine = _currentUserId != null && r.userId == _currentUserId;

    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CircleAvatar(
            radius: 14,
            backgroundColor: AppColors.primary.withValues(alpha: 0.15),
            backgroundImage: r.userAvatar.isNotEmpty
                ? CachedNetworkImageProvider(r.userAvatar)
                : null,
            child: r.userAvatar.isEmpty
                ? Text(
                    r.userName.isNotEmpty ? r.userName[0].toUpperCase() : '?',
                    style: const TextStyle(
                      color: AppColors.primary,
                      fontWeight: FontWeight.bold,
                      fontSize: 11,
                    ),
                  )
                : null,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: AppColors.surfaceAlt,
                borderRadius: BorderRadius.circular(AppRadius.md),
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
                          style:
                              AppTextStyles.title.copyWith(fontSize: 12),
                        ),
                      ),
                      if (r.userVerified) ...[
                        const SizedBox(width: 4),
                        const Icon(Icons.verified_rounded,
                            color: AppColors.info, size: 11),
                      ],
                    ],
                  ),
                  const SizedBox(height: 3),
                  Text(r.content,
                      style: AppTextStyles.body.copyWith(fontSize: 12)),
                  const SizedBox(height: 3),
                  Text(r.timeAgo,
                      style: AppTextStyles.caption.copyWith(fontSize: 9)),
                ],
              ),
            ),
          ),
          if (isMine)
            IconButton(
              icon: const Icon(Icons.delete_outline_rounded,
                  size: 14, color: AppColors.error),
              onPressed: () => _delete(r.id),
            ),
        ],
      ),
    );
  }
}