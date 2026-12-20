import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';

import '../../core/session_manager.dart';
import '../../core/app_strings.dart';
import '../../models/post_model.dart';
import '../../screens/user_profile_view_screen.dart';
import '../../services/social_service.dart';
import '../../theme/app_radius.dart';
import 'hashtag_text.dart';
import 'media_viewer.dart';
import 'poll_widget.dart';
import 'post_actions_sheet.dart';
import 'reaction_picker.dart';
import 'reactions_list_sheet.dart';

import 'package:test_flutter/widgets/common/safe_row.dart';
/// A deliberately segmented post card:
/// the card itself is NOT tappable. Each visible area owns its own action.
class PostCard extends StatelessWidget {
  final PostModel post;
  final VoidCallback onTap;
  final VoidCallback onComment;
  final VoidCallback onReactionChanged;

  const PostCard({
    super.key,
    required this.post,
    required this.onTap,
    required this.onComment,
    required this.onReactionChanged,
  });

  // ============================================================
  ColorScheme _cs(BuildContext c) => Theme.of(c).colorScheme;
  bool _isDark(BuildContext c) => Theme.of(c).brightness == Brightness.dark;

  Color _reactionColor(BuildContext c) => _cs(c).primary;
  Color _commentColor(BuildContext c) =>
      _isDark(c) ? const Color(0xFF64B5F6) : const Color(0xFF039BE5);
  Color _repostColor(BuildContext c) =>
      _isDark(c) ? const Color(0xFF81C784) : const Color(0xFF43A047);
  Color _shareColor(BuildContext c) => _cs(c).primary;

  // ============================================================
  Future<void> _pickReaction(BuildContext context, Offset position) async {
    final overlay = Overlay.of(context).context.findRenderObject() as RenderBox;
    final picked = await showMenu<String>(
      context: context,
      position: RelativeRect.fromLTRB(
        position.dx,
        position.dy - 60,
        overlay.size.width - position.dx,
        overlay.size.height - position.dy,
      ),
      color: Colors.transparent,
      elevation: 0,
      items: [
        PopupMenuItem<String>(
          enabled: false,
          padding: EdgeInsets.zero,
          child: ReactionPicker(onPick: (r) => Navigator.pop(context, r)),
        ),
      ],
    );

    if (picked == null) return;
    final res = await SocialService.toggleReaction(
      targetType: 'post',
      targetId: post.id,
      reactionType: picked,
    );
    if (res['success'] == true) onReactionChanged();
  }

  Future<void> _openActions(BuildContext context) async {
    final user = await SessionManager.getUser();
    final isMine = user != null && user['id'] == post.userId;
    if (!context.mounted) return;

    await showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (_) => PostActionsSheet(
        post: post,
        isMine: isMine,
        onUpdated: onReactionChanged,
      ),
    );
  }

  void _openReactions(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => ReactionsListSheet(postId: post.id),
    );
  }

  void _openUserProfile(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => UserProfileViewScreen(userId: post.userId),
      ),
    );
  }

  Future<void> _toggleBookmark(BuildContext context) async {
    final res = await SocialService.toggleBookmark(post.id);
    if (!context.mounted) return;
    _feedback(context, res, successIcon: Icons.bookmark_added_rounded);
    if (res['success'] == true) onReactionChanged();
  }

  Future<void> _toggleRepost(BuildContext context) async {
    final confirmed = await showModalBottomSheet<bool>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (_) => _RepostConfirmSheet(post: post),
    );
    if (confirmed != true || !context.mounted) return;

    final res = await SocialService.toggleRepost(post.id);
    if (!context.mounted) return;
    _feedback(context, res, successIcon: Icons.repeat_rounded);
    if (res['success'] == true) onReactionChanged();
  }

  Future<void> _share(BuildContext context) async {
    final text = post.content.trim();
    final mediaUrl = post.media.isNotEmpty ? post.media.first.fileUrl : '';
    final payload = [
      if (text.isNotEmpty) text,
      if (mediaUrl.isNotEmpty) mediaUrl,
      '— Rani Hna',
    ].join('\n\n');

    try {
      await Share.share(
        payload,
        subject: AppStrings.t(
          'منشور من Rani Hna',
          'Post from Rani Hna',
          'Publication de Rani Hna',
        ),
      );
    } catch (_) {
      if (!context.mounted) return;
      final cs = _cs(context);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            AppStrings.t(
              'تعذرت المشاركة حالياً',
              'Could not share now',
              'Partage impossible',
            ),
          ),
          backgroundColor: cs.error,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  void _feedback(
    BuildContext context,
    Map<String, dynamic> res, {
    required IconData successIcon,
  }) {
    final cs = _cs(context);
    final isDark = _isDark(context);
    final ok = res['success'] == true;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Icon(
              ok ? successIcon : Icons.error_outline_rounded,
              color: isDark ? cs.onSurface : Colors.white,
              size: 18,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                res['message']?.toString() ??
                    (ok
                        ? AppStrings.t('تمت العملية', 'Done', 'Effectué')
                        : AppStrings.t('تعذرت العملية', 'Failed', 'Échec')),
                style: TextStyle(color: isDark ? cs.onSurface : Colors.white),
              ),
            ),
          ],
        ),
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 2),
        backgroundColor: isDark ? cs.surfaceContainerHighest : cs.onSurface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  // ============================================================
  @override
  Widget build(BuildContext context) {
    final cs = _cs(context);
    final isDark = _isDark(context);

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: cs.surface,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(
          color: cs.outlineVariant.withValues(alpha: isDark ? .35 : .55),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _header(context),
            const SizedBox(height: 10),

            if (post.content.isNotEmpty)
              GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: onTap,
                child: HashtagText(
                  text: post.content,
                  style: TextStyle(
                    fontSize: 14,
                    height: 1.6,
                    color: cs.onSurface,
                  ),
                ),
              ),

            if (post.media.isNotEmpty) ...[
              const SizedBox(height: 10),
              _mediaGrid(),
            ],

            if (post.poll != null) ...[
              const SizedBox(height: 10),
              PollWidget(
                pollId: post.poll!['id'] ?? 0,
                question: post.poll!['question']?.toString() ?? '',
                options: List<Map<String, dynamic>>.from(
                  post.poll!['options'] ?? [],
                ),
                userVote: post.poll!['user_vote'] is int
                    ? post.poll!['user_vote'] as int
                    : null,
                totalVotes: post.poll!['total_votes'] ?? 0,
                isEnded: post.poll!['is_ended'] == true,
                endsAt: post.poll!['ends_at']?.toString(),
                onVoted: onReactionChanged,
              ),
            ],

            if ((post.locationName ?? '').isNotEmpty) ...[
              const SizedBox(height: 10),
              Row(
                children: [
                  Icon(
                    Icons.location_on_outlined,
                    size: 14,
                    color: cs.onSurfaceVariant,
                  ),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(
                      post.locationName!,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12,
                        color: cs.onSurfaceVariant,
                      ),
                    ),
                  ),
                ],
              ),
            ],

            if (post.reactionsCount > 0 ||
                post.commentsCount > 0 ||
                post.repostsCount > 0) ...[
              const SizedBox(height: 10),
              Divider(height: 1, color: cs.outlineVariant),
              const SizedBox(height: 6),
              _statsRow(context),
            ],

            const SizedBox(height: 5),
            Divider(height: 1, color: cs.outlineVariant),
            const SizedBox(height: 3),

            Row(
              children: [
                Expanded(child: _reactionButton(context)),
                _divider(context),
                Expanded(
                  child: _actionButton(
                    context: context,
                    icon: Icons.chat_bubble_outline_rounded,
                    label: AppStrings.t('تعليق', 'Comment', 'Commenter'),
                    color: _commentColor(context),
                    onTap: onComment,
                  ),
                ),
                _divider(context),
                Expanded(
                  child: _actionButton(
                    context: context,
                    icon: Icons.repeat_rounded,
                    label: AppStrings.t('إعادة', 'Repost', 'Repartager'),
                    color: _repostColor(context),
                    onTap: () => _toggleRepost(context),
                  ),
                ),
                _divider(context),
                Expanded(
                  child: _actionButton(
                    context: context,
                    icon: Icons.share_rounded,
                    label: AppStrings.t('مشاركة', 'Share', 'Partager'),
                    color: _shareColor(context),
                    onTap: () => _share(context),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  // ============================================================
  Widget _divider(BuildContext context) => Container(
    width: 1,
    height: 24,
    color: _cs(context).outlineVariant.withValues(alpha: .5),
  );

  // ============================================================
  Widget _header(BuildContext context) {
    final cs = _cs(context);

    return Row(
      children: [
        GestureDetector(
          onTap: () => _openUserProfile(context),
          child: CircleAvatar(
            radius: 22,
            backgroundColor: cs.primary.withValues(alpha: 0.15),
            backgroundImage: post.userAvatar.isNotEmpty
                ? CachedNetworkImageProvider(post.userAvatar)
                : null,
            child: post.userAvatar.isEmpty
                ? Text(
                    post.userName.isNotEmpty
                        ? post.userName[0].toUpperCase()
                        : '?',
                    style: TextStyle(
                      color: cs.primary,
                      fontWeight: FontWeight.bold,
                      fontSize: 18,
                    ),
                  )
                : null,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: GestureDetector(
            onTap: () => _openUserProfile(context),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        post.userName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: cs.onSurface,
                        ),
                      ),
                    ),
                    if (post.userVerified) ...[
                      const SizedBox(width: 4),
                      Icon(Icons.verified_rounded, color: cs.primary, size: 14),
                    ],
                    if (post.isPinned) ...[
                      const SizedBox(width: 4),
                      Icon(
                        Icons.push_pin_rounded,
                        color: _isDark(context)
                            ? const Color(0xFFFFB74D)
                            : const Color(0xFFF57C00),
                        size: 13,
                      ),
                    ],
                  ],
                ),
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        post.timeAgo,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 11,
                          color: cs.onSurfaceVariant,
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Icon(
                      post.visibility == 'public'
                          ? Icons.public_rounded
                          : post.visibility == 'friends'
                          ? Icons.group_rounded
                          : Icons.lock_rounded,
                      size: 11,
                      color: cs.onSurfaceVariant.withValues(alpha: .7),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        IconButton(
          tooltip: AppStrings.t('المزيد', 'More', 'Plus'),
          icon: Icon(Icons.more_horiz_rounded, color: cs.onSurfaceVariant),
          onPressed: () => _openActions(context),
        ),
        IconButton(
          tooltip: post.isBookmarked
              ? AppStrings.t('إلغاء الحفظ', 'Unsave', 'Retirer')
              : AppStrings.t('حفظ', 'Save', 'Enregistrer'),
          icon: Icon(
            post.isBookmarked
                ? Icons.bookmark_rounded
                : Icons.bookmark_border_rounded,
            color: post.isBookmarked
                ? (_isDark(context)
                      ? const Color(0xFFFFB74D)
                      : const Color(0xFFF57C00))
                : cs.onSurfaceVariant,
          ),
          onPressed: () => _toggleBookmark(context),
        ),
      ],
    );
  }

  // ============================================================
  Widget _mediaGrid() {
    final count = post.media.length;
    if (count == 1) {
      return MediaViewer(media: post.media.first, height: 220);
    }
    if (count == 2) {
      return Row(
        children: [
          Expanded(child: MediaViewer(media: post.media[0], height: 160)),
          const SizedBox(width: 6),
          Expanded(child: MediaViewer(media: post.media[1], height: 160)),
        ],
      );
    }

    return GridView.count(
      crossAxisCount: 3,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      mainAxisSpacing: 4,
      crossAxisSpacing: 4,
      children: post.media.take(6).map((m) {
        return MediaViewer(media: m, height: 100);
      }).toList(),
    );
  }

  // ============================================================
  Widget _statsRow(BuildContext context) {
    final cs = _cs(context);
    final style = TextStyle(fontSize: 12, color: cs.onSurfaceVariant);

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          if (post.reactionsCount > 0)
            Flexible(
              flex: 2,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => _openReactions(context),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _reactionsSummary(),
                    const SizedBox(width: 6),
                    Flexible(
                      child: Text(
                        '${post.reactionsCount}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: style,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          const SizedBox(width: 8),
          // الجهة الأخرى: تصغير تلقائي إذا ضاق المكان (ترجمات طويلة)
          Expanded(
            flex: 3,
            child: Align(
              alignment: AlignmentDirectional.centerEnd,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: AlignmentDirectional.centerEnd,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (post.commentsCount > 0)
                      GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: onComment,
                        child: Text(
                          AppStrings.t(
                            '${post.commentsCount} تعليق',
                            '${post.commentsCount} comments',
                            '${post.commentsCount} commentaires',
                          ),
                          maxLines: 1,
                          softWrap: false,
                          style: style,
                        ),
                      ),
                    if (post.repostsCount > 0) ...[
                      const SizedBox(width: 10),
                      Text(
                        AppStrings.t(
                          '${post.repostsCount} إعادة',
                          '${post.repostsCount} reposts',
                          '${post.repostsCount} repartages',
                        ),
                        maxLines: 1,
                        softWrap: false,
                        style: style,
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _reactionsSummary() {
    final emojis = post.reactionsSummary.keys
        .map(ReactionPicker.emojiFor)
        .where((e) => e.isNotEmpty)
        .take(3)
        .toList();
    if (emojis.isEmpty) {
      return const Icon(Icons.favorite_rounded, size: 14, color: Colors.redAccent);
    }
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: emojis
          .map(
            (e) => Padding(
              padding: const EdgeInsetsDirectional.only(end: 2),
              child: Text(
                e,
                style: const TextStyle(fontSize: 14, height: 1.2),
                strutStyle: const StrutStyle(
                  fontSize: 14,
                  height: 1.2,
                  forceStrutHeight: true,
                ),
              ),
            ),
          )
          .toList(),
    );
  }

  // ============================================================
  Widget _reactionButton(BuildContext context) {
    final cs = _cs(context);
    final userReaction = post.userReaction;
    final emoji = ReactionPicker.emojiFor(userReaction);
    final hasReaction = userReaction != null;
    final color = _reactionColor(context);

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onLongPressStart: (details) =>
          _pickReaction(context, details.globalPosition),
      onTap: () async {
        final res = await SocialService.toggleReaction(
          targetType: 'post',
          targetId: post.id,
          reactionType: hasReaction ? userReaction : 'like',
        );
        if (res['success'] == true) onReactionChanged();
      },
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 9),
        // FittedBox: يصغّر المحتوى تلقائياً إذا كانت التسمية أطول من المساحة
        // (مثلاً «En colère» / «J'adore» بالفرنسية) بدلاً من ظهور شريط Overflow.
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: SafeRow(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              if (hasReaction && emoji.isNotEmpty)
                Text(
                  emoji,
                  style: const TextStyle(fontSize: 16, height: 1.2),
                  strutStyle: const StrutStyle(
                    fontSize: 16,
                    height: 1.2,
                    forceStrutHeight: true,
                  ),
                )
              else
                Icon(
                  Icons.thumb_up_alt_outlined,
                  size: 18,
                  color: cs.onSurfaceVariant,
                ),
              const SizedBox(width: 6),
              Text(
                hasReaction
                    ? _reactionLabel(userReaction!)
                    : AppStrings.t('إعجاب', 'Like', 'J\'aime'),
                maxLines: 1,
                softWrap: false,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: hasReaction ? color : cs.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _reactionLabel(String type) {
    switch (type) {
      case 'like':
        return AppStrings.t('إعجاب', 'Like', 'J\'aime');
      case 'love':
        return AppStrings.t('أحببته', 'Love', 'J\'adore');
      case 'haha':
        return AppStrings.t('هاها', 'Haha', 'Haha');
      case 'wow':
        return AppStrings.t('واو', 'Wow', 'Wow');
      case 'sad':
        return AppStrings.t('حزين', 'Sad', 'Triste');
      case 'angry':
        return AppStrings.t('غاضب', 'Angry', 'En colère');
      default:
        return AppStrings.t('تفاعل', 'React', 'Réagir');
    }
  }

  // ============================================================
  Widget _actionButton({
    required BuildContext context,
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 9),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: SafeRow(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icon, size: 18, color: color),
                const SizedBox(width: 5),
                Text(
                  label,
                  maxLines: 1,
                  softWrap: false,
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: color,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ============================================================
// Repost Confirm Sheet
// ============================================================
class _RepostConfirmSheet extends StatelessWidget {
  const _RepostConfirmSheet({required this.post});
  final PostModel post;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final accent = isDark ? const Color(0xFF81C784) : const Color(0xFF43A047);

    return Container(
      padding: const EdgeInsets.fromLTRB(18, 12, 18, 20),
      decoration: BoxDecoration(
        color: cs.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 42,
              height: 4,
              decoration: BoxDecoration(
                color: cs.outlineVariant,
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            const SizedBox(height: 16),
            Icon(Icons.repeat_rounded, color: accent, size: 34),
            const SizedBox(height: 8),
            Text(
              AppStrings.t('إعادة نشر', 'Repost', 'Repartager'),
              style: TextStyle(
                fontSize: 19,
                fontWeight: FontWeight.w900,
                color: cs.onSurface,
              ),
            ),
            const SizedBox(height: 5),
            Text(
              AppStrings.t(
                'سيتم تنفيذ عملية إعادة النشر عبر الخادم إذا كانت متاحة لحسابك.',
                'Repost will be processed through server if available for your account.',
                'Le repartage sera traité via le serveur si disponible.',
              ),
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 12,
                height: 1.5,
                color: cs.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.pop(context, false),
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size.fromHeight(46),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(AppRadius.md),
                      ),
                    ),
                    child: Text(AppStrings.t('إلغاء', 'Cancel', 'Annuler')),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () => Navigator.pop(context, true),
                    icon: const Icon(Icons.repeat_rounded, size: 18),
                    label: Text(
                      AppStrings.t('إعادة نشر', 'Repost', 'Repartager'),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: accent,
                      foregroundColor: isDark
                          ? const Color(0xFF06213A)
                          : Colors.white,
                      minimumSize: const Size.fromHeight(46),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(AppRadius.md),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
