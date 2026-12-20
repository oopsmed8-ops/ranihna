// lib/widgets/chat/message_bubble.dart

import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../models/message_model.dart';
import '../../core/app_strings.dart';
import '../../theme/app_radius.dart';

class MessageBubble extends StatelessWidget {
  final MessageModel message;
  final bool isMine;
  final int? currentUserId;
  final String? otherAvatar;
  final bool isPinned;

  final VoidCallback? onReply;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;
  final VoidCallback? onDeleteForMe;
  final VoidCallback? onForward;
  final VoidCallback? onPin;
  final VoidCallback? onUnpin;
  final VoidCallback? onTapReplyPreview;
  final VoidCallback? onRetry;
  final ValueChanged<String>? onReact;
  final VoidCallback? onLongPress;

  const MessageBubble({
    super.key,
    required this.message,
    required this.isMine,
    this.currentUserId,
    this.otherAvatar,
    this.isPinned = false,
    this.onReply,
    this.onEdit,
    this.onDelete,
    this.onDeleteForMe,
    this.onForward,
    this.onPin,
    this.onUnpin,
    this.onTapReplyPreview,
    this.onRetry,
    this.onReact,
    this.onLongPress,
  });

  static const Map<String, String> _reactionEmojis = {
    'like': '👍',
    'love': '❤️',
    'haha': '😂',
    'wow': '😮',
    'sad': '😢',
    'angry': '😡',
  };

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final maxWidth = MediaQuery.of(context).size.width * 0.78;
    final isFailed = message.isFailed;

    // ألوان الفقاعة
    final myBubbleColor = isFailed
        ? cs.error
        : (isDark ? cs.primary : cs.primary);
    final otherBubbleColor = isDark ? cs.surfaceContainerHighest : cs.surface;

    final bubbleColor = isMine ? myBubbleColor : otherBubbleColor;

    // ألوان النص
    final textColor = isMine
        ? cs.onPrimary
        : (isDark ? cs.onSurface : cs.onSurface);

    final subtleTextColor = isMine
        ? cs.onPrimary.withValues(alpha: .75)
        : cs.onSurfaceVariant;

    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Row(
        textDirection: Directionality.of(context),
        mainAxisAlignment: isMine
            ? MainAxisAlignment.start
            : MainAxisAlignment.end,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          _buildAvatar(context, cs, isDark),
          const SizedBox(width: 6),
          Flexible(
            child: ConstrainedBox(
              constraints: BoxConstraints(maxWidth: maxWidth),
              child: GestureDetector(
                onLongPress: onLongPress,
                onDoubleTap: onReact != null ? () => onReact!('love') : null,
                child: Column(
                  crossAxisAlignment: isMine
                      ? CrossAxisAlignment.start
                      : CrossAxisAlignment.end,
                  children: [
                    Container(
                      decoration: BoxDecoration(
                        color: bubbleColor,
                        borderRadius: BorderRadius.only(
                          topLeft: const Radius.circular(16),
                          topRight: const Radius.circular(16),
                          bottomRight: Radius.circular(isMine ? 4 : 16),
                          bottomLeft: Radius.circular(isMine ? 16 : 4),
                        ),
                        border: !isMine
                            ? Border.all(
                                color: cs.outlineVariant.withValues(alpha: .4),
                              )
                            : null,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (isPinned)
                            _pinnedBadge(context, cs, isDark, textColor),
                          if (message.hasReply)
                            _replyPreview(context, cs, isDark, textColor),
                          if (message.isImage ||
                              message.isVideo ||
                              message.isAudio ||
                              message.isFile)
                            _buildMedia(context, cs, isDark),
                          if (message.isText && message.content.isNotEmpty)
                            _buildText(cs, textColor),
                          if (!message.isText && message.hasCaption)
                            _buildCaption(cs, textColor),
                          _buildFooter(cs, textColor, subtleTextColor),
                        ],
                      ),
                    ),
                    if (message.hasReactions)
                      _reactionsRow(context, cs, isDark),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(width: 6),
        ],
      ),
    );
  }

  // ============================================================
  // Avatar
  // ============================================================
  Widget _buildAvatar(BuildContext context, ColorScheme cs, bool isDark) {
    final url = isMine ? '' : (otherAvatar ?? '');
    final initial = message.senderName.isNotEmpty
        ? message.senderName[0].toUpperCase()
        : '?';

    return Container(
      width: 30,
      height: 30,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: cs.primary.withValues(alpha: .15),
      ),
      clipBehavior: Clip.antiAlias,
      child: url.isNotEmpty
          ? CachedNetworkImage(
              imageUrl: url,
              fit: BoxFit.cover,
              errorWidget: (_, __, ___) => Center(
                child: Text(
                  initial,
                  style: TextStyle(
                    color: cs.primary,
                    fontWeight: FontWeight.w800,
                    fontSize: 13,
                  ),
                ),
              ),
            )
          : Center(
              child: Text(
                initial,
                style: TextStyle(
                  color: cs.primary,
                  fontWeight: FontWeight.w800,
                  fontSize: 13,
                ),
              ),
            ),
    );
  }

  // ============================================================
  // Pinned Badge
  // ============================================================
  Widget _pinnedBadge(
    BuildContext context,
    ColorScheme cs,
    bool isDark,
    Color textColor,
  ) {
    return Container(
      margin: const EdgeInsets.fromLTRB(10, 8, 10, 2),
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: textColor.withValues(alpha: .15),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.push_pin_rounded, size: 10, color: textColor),
          const SizedBox(width: 4),
          Flexible(child: Text(
            AppStrings.t('مثبّتة', 'Pinned', 'Épinglé'), maxLines: 1, overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 9.5,
              fontWeight: FontWeight.w700,
              color: textColor,
            ),
          )),
        ],
      ),
    );
  }

  // ============================================================
  // Reply Preview
  // ============================================================
  Widget _replyPreview(
    BuildContext context,
    ColorScheme cs,
    bool isDark,
    Color textColor,
  ) {
    final r = message.replyTo!;
    final isMyReply = currentUserId != null && r.senderId == currentUserId;

    return InkWell(
      onTap: onTapReplyPreview,
      child: Container(
        margin: const EdgeInsets.fromLTRB(8, 8, 8, 4),
        padding: const EdgeInsets.fromLTRB(10, 6, 10, 6),
        decoration: BoxDecoration(
          color: textColor.withValues(alpha: .12),
          borderRadius: BorderRadius.circular(8),
          border: BorderDirectional(
            start: BorderSide(color: textColor.withValues(alpha: .6), width: 3),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                Icon(
                  Icons.reply_rounded,
                  size: 11,
                  color: textColor.withValues(alpha: .8),
                ),
                const SizedBox(width: 4),
                Flexible(
                  child: Text(
                    isMyReply
                        ? AppStrings.t('أنت', 'You', 'Vous')
                        : r.senderName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w700,
                      color: textColor,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 2),
            Text(
              r.preview,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 11,
                color: textColor.withValues(alpha: .8),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ============================================================
  // Text
  // ============================================================
  Widget _buildText(ColorScheme cs, Color textColor) {
    return Padding(
      padding: EdgeInsets.fromLTRB(12, message.hasReply ? 2 : 10, 12, 4),
      child: Text(
        message.content,
        style: TextStyle(color: textColor, fontSize: 14, height: 1.4),
      ),
    );
  }

  Widget _buildCaption(ColorScheme cs, Color textColor) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 6, 12, 4),
      child: Text(
        message.caption!,
        style: TextStyle(color: textColor, fontSize: 13, height: 1.35),
      ),
    );
  }

  // ============================================================
  // Media
  // ============================================================
  Widget _buildMedia(BuildContext context, ColorScheme cs, bool isDark) {
    if (message.isImage) return _buildImage(context, cs, isDark);
    if (message.isVideo) return _buildVideo(context, cs, isDark);
    if (message.isAudio) return _buildAudio(context, cs, isDark);
    if (message.isFile) return _buildFile(context, cs, isDark);
    return const SizedBox.shrink();
  }

  Widget _buildImage(BuildContext context, ColorScheme cs, bool isDark) {
    return ClipRRect(
      borderRadius: BorderRadius.vertical(
        top: Radius.circular(message.hasReply ? 8 : 15),
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxHeight: 280, maxWidth: 260),
        child: CachedNetworkImage(
          imageUrl: message.mediaUrl ?? '',
          fit: BoxFit.cover,
          placeholder: (_, __) => Container(
            width: 200,
            height: 150,
            color: cs.surfaceContainerHighest,
            child: Center(
              child: SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: cs.primary,
                ),
              ),
            ),
          ),
          errorWidget: (_, __, ___) => Container(
            width: 200,
            height: 150,
            color: cs.surfaceContainerHighest,
            child: Icon(Icons.broken_image_rounded, color: cs.onSurfaceVariant),
          ),
        ),
      ),
    );
  }

  Widget _buildVideo(BuildContext context, ColorScheme cs, bool isDark) {
    return GestureDetector(
      onTap: () {
        if (message.mediaUrl != null) _openUrl(message.mediaUrl!);
      },
      child: Container(
        width: 220,
        height: 150,
        decoration: BoxDecoration(
          color: Colors.black87,
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(message.hasReply ? 8 : 15),
          ),
        ),
        child: Stack(
          alignment: Alignment.center,
          children: [
            const Icon(
              Icons.play_circle_fill_rounded,
              color: Colors.white,
              size: 48,
            ),
            Positioned(
              bottom: 8,
              right: 8,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: .7),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Text(
                  AppStrings.t('فيديو', 'Video', 'Vidéo'),
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAudio(BuildContext context, ColorScheme cs, bool isDark) {
    return GestureDetector(
      onTap: () {
        if (message.mediaUrl != null) _openUrl(message.mediaUrl!);
      },
      child: Container(
        margin: const EdgeInsets.all(8),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: cs.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.play_circle_fill_rounded, color: cs.primary, size: 32),
            const SizedBox(width: 8),
            Flexible(child: Text(
              AppStrings.t('تسجيل صوتي', 'Audio', 'Audio'), maxLines: 1, overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: cs.onSurface,
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            )),
          ],
        ),
      ),
    );
  }

  Widget _buildFile(BuildContext context, ColorScheme cs, bool isDark) {
    return GestureDetector(
      onTap: () {
        if (message.mediaUrl != null) _openUrl(message.mediaUrl!);
      },
      child: Container(
        margin: const EdgeInsets.all(8),
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: cs.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.description_rounded, color: cs.tertiary, size: 28),
            const SizedBox(width: 8),
            Flexible(child: Text(
              AppStrings.t('ملف', 'File', 'Fichier'), maxLines: 1, overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: cs.onSurface,
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            )),
          ],
        ),
      ),
    );
  }

  Future<void> _openUrl(String url) async {
    try {
      final uri = Uri.parse(url);
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
      }
    } catch (_) {}
  }

  // ============================================================
  // Footer
  // ============================================================
  Widget _buildFooter(ColorScheme cs, Color textColor, Color subtleColor) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (message.isEdited) ...[
            Text(
              AppStrings.t('مُعدّلة', 'edited', 'modifié'),
              style: TextStyle(
                fontSize: 9.5,
                fontStyle: FontStyle.italic,
                color: subtleColor,
              ),
            ),
            const SizedBox(width: 4),
          ],
          Flexible(child: Text(
            message.time, maxLines: 1, overflow: TextOverflow.ellipsis,
            style: TextStyle(fontSize: 10, color: subtleColor),
          )),
          if (isMine) ...[const SizedBox(width: 4), _statusIcon(cs, textColor)],
        ],
      ),
    );
  }

  Widget _statusIcon(ColorScheme cs, Color textColor) {
    if (message.isPending) {
      return SizedBox(
        width: 11,
        height: 11,
        child: CircularProgressIndicator(
          strokeWidth: 1.4,
          color: textColor.withValues(alpha: .7),
        ),
      );
    }
    if (message.isFailed) {
      return InkWell(
        onTap: onRetry,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 2),
          child: Icon(Icons.refresh_rounded, size: 13, color: textColor),
        ),
      );
    }

    return Icon(
      message.isRead ? Icons.done_all_rounded : Icons.done_rounded,
      size: 12,
      color: message.isRead
          ? const Color(0xFF64B5F6)
          : textColor.withValues(alpha: .7),
    );
  }

  // ============================================================
  // Reactions
  // ============================================================
  Widget _reactionsRow(BuildContext context, ColorScheme cs, bool isDark) {
    return Padding(
      padding: const EdgeInsets.only(top: 4),
      child: Wrap(
        spacing: 3,
        runSpacing: 3,
        children: message.reactions.entries.map((e) {
          final emoji = _reactionEmojis[e.key] ?? '👍';
          final isMineReaction = message.myReaction == e.key;
          return Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
            decoration: BoxDecoration(
              color: isMineReaction
                  ? cs.primary.withValues(alpha: .15)
                  : cs.surface,
              borderRadius: BorderRadius.circular(999),
              border: Border.all(
                color: isMineReaction ? cs.primary : cs.outlineVariant,
                width: isMineReaction ? 1.2 : 1,
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Flexible(child: Text(emoji, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12))),
                if (e.value > 1) ...[
                  const SizedBox(width: 3),
                  Text(
                    '${e.value}',
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      color: cs.onSurfaceVariant,
                    ),
                  ),
                ],
              ],
            ),
          );
        }).toList(),
      ),
    );
  }
}
