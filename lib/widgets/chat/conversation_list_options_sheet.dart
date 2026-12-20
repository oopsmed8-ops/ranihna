// lib/widgets/chat/conversation_list_options_sheet.dart

import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../../models/conversation_model.dart';
import '../../core/app_strings.dart';
import '../../theme/app_radius.dart';

import 'package:test_flutter/widgets/common/safe_row.dart';
class ConversationListOptionsSheet extends StatelessWidget {
  final ConversationModel conversation;
  final bool isArchived;

  final VoidCallback? onMarkRead;
  final VoidCallback onPin;
  final VoidCallback onMute;
  final VoidCallback onArchive;
  final VoidCallback onBlock;
  final VoidCallback onDelete;

  const ConversationListOptionsSheet({
    super.key,
    required this.conversation,
    this.isArchived = false,
    this.onMarkRead,
    required this.onPin,
    required this.onMute,
    required this.onArchive,
    required this.onBlock,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final other = conversation.otherUser;

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12),
      decoration: BoxDecoration(
        color: cs.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Handle
              Container(
                width: 44,
                height: 4,
                margin: const EdgeInsets.only(bottom: 12),
                decoration: BoxDecoration(
                  color: cs.outlineVariant,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),

              // ═══ Header ═══
              if (other != null)
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 6,
                  ),
                  child: Row(
                    children: [
                      CircleAvatar(
                        radius: 22,
                        backgroundColor: cs.primary.withValues(alpha: .15),
                        backgroundImage: other.avatarUrl.isNotEmpty
                            ? CachedNetworkImageProvider(other.avatarUrl)
                            : null,
                        child: other.avatarUrl.isEmpty
                            ? Text(
                                other.name.isNotEmpty
                                    ? other.name[0].toUpperCase()
                                    : '?',
                                style: TextStyle(
                                  color: cs.primary,
                                  fontWeight: FontWeight.w900,
                                  fontSize: 16,
                                ),
                              )
                            : null,
                      ),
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
                                      fontSize: 15,
                                      fontWeight: FontWeight.w800,
                                      color: cs.onSurface,
                                    ),
                                  ),
                                ),
                                if (other.isVerified) ...[
                                  const SizedBox(width: 4),
                                  Icon(
                                    Icons.verified_rounded,
                                    color: cs.primary,
                                    size: 14,
                                  ),
                                ],
                              ],
                            ),
                            if (other.isOnline) ...[
                              const SizedBox(height: 2),
                              SafeRow(
                                children: [
                                  Container(
                                    width: 7,
                                    height: 7,
                                    decoration: BoxDecoration(
                                      color: cs.primary,
                                      shape: BoxShape.circle,
                                    ),
                                  ),
                                  const SizedBox(width: 5),
                                  Text(
                                    AppStrings.t(
                                      'متصل الآن',
                                      'Online now',
                                      'En ligne',
                                    ),
                                    style: TextStyle(
                                      fontSize: 11,
                                      color: cs.primary,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ),
                ),

              const SizedBox(height: 8),
              Divider(
                height: 1,
                color: cs.outlineVariant.withValues(alpha: .5),
              ),

              // ═══ Actions ═══
              if (conversation.hasUnread && onMarkRead != null)
                _tile(
                  context,
                  icon: Icons.mark_chat_read_rounded,
                  label: AppStrings.t(
                    'تعليم كمقروء',
                    'Mark as read',
                    'Marquer comme lu',
                  ),
                  color: cs.primary,
                  onTap: onMarkRead!,
                  trailing: '${conversation.unreadCount}',
                  trailingColor: cs.error,
                ),

              _tile(
                context,
                icon: conversation.isPinned
                    ? Icons.push_pin_rounded
                    : Icons.push_pin_outlined,
                label: conversation.isPinned
                    ? AppStrings.t('إلغاء التثبيت', 'Unpin', 'Désépingler')
                    : AppStrings.t(
                        'تثبيت المحادثة',
                        'Pin conversation',
                        'Épingler la conversation',
                      ),
                color: cs.tertiary,
                onTap: onPin,
              ),

              _tile(
                context,
                icon: conversation.isMuteActive
                    ? Icons.notifications_active_rounded
                    : Icons.notifications_off_rounded,
                label: conversation.isMuteActive
                    ? AppStrings.t('إلغاء الكتم', 'Unmute', 'Réactiver')
                    : AppStrings.t(
                        'كتم الإشعارات',
                        'Mute notifications',
                        'Désactiver les notifications',
                      ),
                color: const Color(0xFF45B7D1),
                onTap: onMute,
              ),

              _tile(
                context,
                icon: isArchived
                    ? Icons.unarchive_rounded
                    : Icons.archive_rounded,
                label: isArchived
                    ? AppStrings.t('إلغاء الأرشفة', 'Unarchive', 'Désarchiver')
                    : AppStrings.t(
                        'أرشفة المحادثة',
                        'Archive conversation',
                        'Archiver la conversation',
                      ),
                color: isArchived ? cs.primary : cs.onSurfaceVariant,
                onTap: onArchive,
              ),

              Divider(
                height: 1,
                color: cs.outlineVariant.withValues(alpha: .5),
              ),

              _tile(
                context,
                icon: Icons.block_rounded,
                label: AppStrings.t(
                  'حظر المستخدم',
                  'Block user',
                  'Bloquer l\'utilisateur',
                ),
                color: cs.error,
                onTap: onBlock,
              ),

              _tile(
                context,
                icon: Icons.delete_forever_rounded,
                label: AppStrings.t(
                  'حذف المحادثة',
                  'Delete conversation',
                  'Supprimer la conversation',
                ),
                color: cs.error,
                onTap: onDelete,
                destructive: true,
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ============================================================
  Widget _tile(
    BuildContext context, {
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback onTap,
    String? trailing,
    Color? trailingColor,
    bool destructive = false,
  }) {
    final cs = Theme.of(context).colorScheme;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: .12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: color, size: 20),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Text(
                  label,
                  style: TextStyle(
                    fontSize: 14.5,
                    fontWeight: destructive ? FontWeight.w800 : FontWeight.w700,
                    color: destructive ? color : cs.onSurface,
                  ),
                ),
              ),
              if (trailing != null)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: (trailingColor ?? color).withValues(alpha: .15),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    trailing,
                    style: TextStyle(
                      color: trailingColor ?? color,
                      fontSize: 11,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
