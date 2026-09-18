import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../../core/session_manager.dart';
import '../../models/post_model.dart';
import '../../services/social_service.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_radius.dart';
import '../../theme/app_shadows.dart';
import '../../theme/app_text_styles.dart';
import '../../screens/user_profile_view_screen.dart';
import 'media_viewer.dart';
import 'post_actions_sheet.dart';
import 'reaction_picker.dart';
import 'reactions_list_sheet.dart';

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

  // ============ Actions ============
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
          child: ReactionPicker(
            onPick: (r) => Navigator.pop(context, r),
          ),
        ),
      ],
    );

    if (picked != null) {
      await SocialService.toggleReaction(
        targetType: 'post',
        targetId: post.id,
        reactionType: picked,
      );
      onReactionChanged();
    }
  }

  void _openActions(BuildContext context) async {
    final user = await SessionManager.getUser();
    final isMine = user != null && user['id'] == post.userId;
    if (!context.mounted) return;

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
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

  // ============ Build ============
  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        boxShadow: AppShadows.soft,
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        child: InkWell(
          borderRadius: BorderRadius.circular(AppRadius.lg),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _header(context),
                const SizedBox(height: 10),

                if (post.content.isNotEmpty)
                  Text(post.content, style: AppTextStyles.body),

                if (post.media.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  _mediaGrid(),
                ],

                if ((post.locationName ?? '').isNotEmpty) ...[
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      const Icon(Icons.location_on_outlined,
                          size: 14, color: AppColors.textSecondary),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          post.locationName!,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style:
                              AppTextStyles.caption.copyWith(fontSize: 12),
                        ),
                      ),
                    ],
                  ),
                ],

                const SizedBox(height: 10),
                const Divider(height: 1),
                const SizedBox(height: 6),

                // Reactions + Comments count
                if (post.reactionsCount > 0 || post.commentsCount > 0)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Row(
                      children: [
                        if (post.reactionsCount > 0)
                          GestureDetector(
                            onTap: () => _openReactions(context),
                            child: Row(
                              children: [
                                _reactionsSummary(),
                                const SizedBox(width: 6),
                                Text('${post.reactionsCount}',
                                    style: AppTextStyles.caption
                                        .copyWith(fontSize: 12)),
                              ],
                            ),
                          ),
                        const Spacer(),
                        if (post.commentsCount > 0)
                          GestureDetector(
                            onTap: onComment,
                            child: Text(
                              '${post.commentsCount} تعليق',
                              style: AppTextStyles.caption
                                  .copyWith(fontSize: 12),
                            ),
                          ),
                      ],
                    ),
                  ),

                const SizedBox(height: 4),

                // Action buttons
                Row(
                  children: [
                    Expanded(child: _reactionButton(context)),
                    Container(
                        width: 1, height: 24, color: AppColors.divider),
                    Expanded(
                      child: _actionButton(
                        icon: Icons.chat_bubble_outline_rounded,
                        label: 'تعليق',
                        color: AppColors.info,
                        onTap: onComment,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ============ Header ============
  Widget _header(BuildContext context) {
    return Row(
      children: [
        GestureDetector(
          onTap: () => _openUserProfile(context),
          child: CircleAvatar(
            radius: 22,
            backgroundColor: AppColors.primary.withValues(alpha: 0.15),
            backgroundImage: post.userAvatar.isNotEmpty
                ? CachedNetworkImageProvider(post.userAvatar)
                : null,
            child: post.userAvatar.isEmpty
                ? Text(
                    post.userName.isNotEmpty
                        ? post.userName[0].toUpperCase()
                        : '?',
                    style: const TextStyle(
                      color: AppColors.primary,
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
                        style: AppTextStyles.title.copyWith(fontSize: 14),
                      ),
                    ),
                    if (post.userVerified) ...[
                      const SizedBox(width: 4),
                      const Icon(Icons.verified_rounded,
                          color: AppColors.info, size: 14),
                    ],
                    if (post.isPinned) ...[
                      const SizedBox(width: 4),
                      const Icon(Icons.push_pin_rounded,
                          color: AppColors.warning, size: 13),
                    ],
                  ],
                ),
                Row(
                  children: [
                    Text(post.timeAgo,
                        style:
                            AppTextStyles.caption.copyWith(fontSize: 11)),
                    const SizedBox(width: 6),
                    Icon(
                      post.visibility == 'public'
                          ? Icons.public_rounded
                          : post.visibility == 'friends'
                              ? Icons.group_rounded
                              : Icons.lock_rounded,
                      size: 11,
                      color: AppColors.textHint,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        IconButton(
          icon: const Icon(Icons.more_horiz_rounded,
              color: AppColors.textSecondary),
          onPressed: () => _openActions(context),
        ),
      ],
    );
  }

  // ============ Media Grid ============
  Widget _mediaGrid() {
    final count = post.media.length;

    if (count == 1) {
      return MediaViewer(media: post.media.first, height: 220);
    }

    if (count == 2) {
      return Row(
        children: [
          Expanded(
            child: MediaViewer(media: post.media[0], height: 160),
          ),
          const SizedBox(width: 6),
          Expanded(
            child: MediaViewer(media: post.media[1], height: 160),
          ),
        ],
      );
    }

    return GridView.count(
      crossAxisCount: 3,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      mainAxisSpacing: 4,
      crossAxisSpacing: 4,
      children: post.media
          .take(6)
          .map((m) => MediaViewer(media: m, height: 100))
          .toList(),
    );
  }

  // ============ Reactions Summary ============
  Widget _reactionsSummary() {
    final emojis = post.reactionsSummary.keys
        .take(3)
        .map(ReactionPicker.emojiFor)
        .toList();

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: emojis
          .map((e) => Padding(
                padding: const EdgeInsets.only(right: 2),
                child: Text(e, style: const TextStyle(fontSize: 14)),
              ))
          .toList(),
    );
  }

  // ============ Reaction Button ============
  Widget _reactionButton(BuildContext context) {
    final userReaction = post.userReaction;
    final emoji = ReactionPicker.emojiFor(userReaction);
    final hasReaction = userReaction != null;

    return GestureDetector(
      onLongPressStart: (details) =>
          _pickReaction(context, details.globalPosition),
      onTap: () async {
        if (hasReaction) {
          await SocialService.toggleReaction(
            targetType: 'post',
            targetId: post.id,
            reactionType: userReaction,
          );
        } else {
          await SocialService.toggleReaction(
            targetType: 'post',
            targetId: post.id,
            reactionType: 'like',
          );
        }
        onReactionChanged();
      },
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (hasReaction)
              Text(emoji, style: const TextStyle(fontSize: 16))
            else
              const Icon(Icons.thumb_up_alt_outlined,
                  size: 18, color: AppColors.textSecondary),
            const SizedBox(width: 6),
            Text(
              hasReaction ? _reactionLabel(userReaction) : 'إعجاب',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: hasReaction
                    ? AppColors.primary
                    : AppColors.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _reactionLabel(String type) {
    switch (type) {
      case 'like':
        return 'إعجاب';
      case 'love':
        return 'أحببته';
      case 'haha':
        return 'هاها';
      case 'wow':
        return 'واو';
      case 'sad':
        return 'حزين';
      case 'angry':
        return 'غاضب';
      default:
        return 'إعجاب';
    }
  }

  // ============ Action Button ============
  Widget _actionButton({
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 18, color: color),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }
}