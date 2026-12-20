// lib/widgets/chat/chat_actions_sheet.dart

import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../../models/conversation_model.dart';
import '../../core/app_strings.dart';
import '../../core/app_locale.dart';

import 'package:test_flutter/widgets/common/safe_row.dart';
class ChatActionsSheet extends StatelessWidget {
  final ConversationModel? conversation;
  final ConversationUser? otherUser;

  final bool showViewProfile;
  final bool showSearch;
  final bool showMarkRead;

  final VoidCallback? onViewProfile;
  final VoidCallback? onSearch;
  final VoidCallback? onMarkRead;

  final VoidCallback onPin;
  final VoidCallback onMute;
  final VoidCallback onArchive;
  final VoidCallback onBlock;
  final VoidCallback onDelete;

  const ChatActionsSheet({
    super.key,
    this.conversation,
    this.otherUser,
    this.showViewProfile = true,
    this.showSearch = true,
    this.showMarkRead = false,
    this.onViewProfile,
    this.onSearch,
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
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final user = otherUser ?? conversation?.otherUser;
    final isPinned = conversation?.isPinned == true;
    final isMuted = conversation?.isMuteActive == true;
    final isArchived = conversation?.isArchived == true;
    final isBlocked = conversation?.isBlocked == true;
    final hasUnread = conversation?.hasUnread == true;

    return Directionality(
      textDirection: AppLocaleController.instance.direction,
      child: Container(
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
                _handle(context),

                if (user != null) _header(context, user, isDark),

                if (user != null)
                  Divider(
                    height: 1,
                    color: cs.outlineVariant.withValues(alpha: .5),
                  ),

                // ─── Navigation ───
                if (showViewProfile && onViewProfile != null)
                  _tile(
                    context,
                    icon: Icons.person_rounded,
                    label: AppStrings.t(
                      'عرض الملف الشخصي',
                      'View profile',
                      'Voir le profil',
                    ),
                    color: cs.primary,
                    onTap: onViewProfile!,
                  ),

                if (showSearch && onSearch != null)
                  _tile(
                    context,
                    icon: Icons.search_rounded,
                    label: AppStrings.t(
                      'بحث في المحادثة',
                      'Search in chat',
                      'Rechercher dans la discussion',
                    ),
                    color: cs.tertiary,
                    onTap: onSearch!,
                  ),

                if (showMarkRead && hasUnread && onMarkRead != null)
                  _tile(
                    context,
                    icon: Icons.mark_chat_read_rounded,
                    label: AppStrings.t(
                      'تعليم كمقروء',
                      'Mark as read',
                      'Marquer comme lu',
                    ),
                    color: cs.tertiary,
                    trailing: '${conversation?.unreadCount}',
                    onTap: onMarkRead!,
                  ),

                // ─── State toggles ───
                _tile(
                  context,
                  icon: isPinned
                      ? Icons.push_pin_rounded
                      : Icons.push_pin_outlined,
                  label: isPinned
                      ? AppStrings.t('إلغاء التثبيت', 'Unpin', 'Désépingler')
                      : AppStrings.t(
                          'تثبيت المحادثة',
                          'Pin conversation',
                          'Épingler la discussion',
                        ),
                  color: isDark
                      ? const Color(0xFFFFB74D)
                      : const Color(0xFFF57C00),
                  onTap: onPin,
                ),

                _tile(
                  context,
                  icon: isMuted
                      ? Icons.notifications_active_rounded
                      : Icons.notifications_off_rounded,
                  label: isMuted
                      ? AppStrings.t('إلغاء الكتم', 'Unmute', 'Réactiver')
                      : AppStrings.t(
                          'كتم الإشعارات',
                          'Mute notifications',
                          'Désactiver les notifications',
                        ),
                  color: isDark
                      ? const Color(0xFF6CD3EC)
                      : const Color(0xFF45B7D1),
                  subtitle: isMuted
                      ? _muteSubtitle(context, conversation?.mutedUntil)
                      : null,
                  onTap: onMute,
                ),

                _tile(
                  context,
                  icon: isArchived
                      ? Icons.unarchive_rounded
                      : Icons.archive_rounded,
                  label: isArchived
                      ? AppStrings.t(
                          'إلغاء الأرشفة',
                          'Unarchive',
                          'Désarchiver',
                        )
                      : AppStrings.t(
                          'أرشفة المحادثة',
                          'Archive conversation',
                          'Archiver la discussion',
                        ),
                  color: isArchived
                      ? (isDark
                            ? const Color(0xFF81C784)
                            : const Color(0xFF43A047))
                      : cs.onSurfaceVariant,
                  onTap: onArchive,
                ),

                Divider(
                  height: 1,
                  color: cs.outlineVariant.withValues(alpha: .5),
                ),

                // ─── Danger zone ───
                _tile(
                  context,
                  icon: isBlocked
                      ? Icons.lock_open_rounded
                      : Icons.block_rounded,
                  label: isBlocked
                      ? AppStrings.t('إلغاء الحظر', 'Unblock', 'Débloquer')
                      : AppStrings.t(
                          'حظر المستخدم',
                          'Block user',
                          'Bloquer l\'utilisateur',
                        ),
                  color: isDark
                      ? const Color(0xFFFFB74D)
                      : const Color(0xFFF57C00),
                  onTap: onBlock,
                ),

                _tile(
                  context,
                  icon: Icons.delete_forever_rounded,
                  label: AppStrings.t(
                    'حذف المحادثة',
                    'Delete conversation',
                    'Supprimer la discussion',
                  ),
                  color: cs.error,
                  destructive: true,
                  onTap: onDelete,
                ),

                const SizedBox(height: 8),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ============================================================
  Widget _handle(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Container(
      width: 44,
      height: 4,
      margin: const EdgeInsets.only(top: 12, bottom: 12),
      decoration: BoxDecoration(
        color: cs.outlineVariant,
        borderRadius: BorderRadius.circular(2),
      ),
    );
  }

  // ============================================================
  // ✅ إصلاح: يستقبل isDark parameter
  Widget _header(BuildContext context, ConversationUser user, bool isDark) {
    final cs = Theme.of(context).colorScheme;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
      child: Row(
        children: [
          Stack(
            children: [
              CircleAvatar(
                radius: 24,
                backgroundColor: cs.primary.withValues(alpha: .15),
                backgroundImage: user.avatarUrl.isNotEmpty
                    ? CachedNetworkImageProvider(user.avatarUrl)
                    : null,
                child: user.avatarUrl.isEmpty
                    ? Text(
                        user.name.isNotEmpty ? user.name[0].toUpperCase() : '?',
                        style: TextStyle(
                          color: cs.primary,
                          fontWeight: FontWeight.w900,
                          fontSize: 18,
                        ),
                      )
                    : null,
              ),
              if (user.isOnline)
                Positioned(
                  bottom: 0,
                  right: 0,
                  child: Container(
                    width: 14,
                    height: 14,
                    decoration: BoxDecoration(
                      color: isDark
                          ? const Color(0xFF81C784)
                          : const Color(0xFF43A047),
                      shape: BoxShape.circle,
                      border: Border.all(color: cs.surface, width: 2.5),
                    ),
                  ),
                ),
            ],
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
                        user.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w900,
                          color: cs.onSurface,
                        ),
                      ),
                    ),
                    if (user.isVerified) ...[
                      const SizedBox(width: 4),
                      Icon(Icons.verified_rounded, color: cs.primary, size: 15),
                    ],
                  ],
                ),
                const SizedBox(height: 2),
                if (user.isOnline)
                  SafeRow(
                    children: [
                      Container(
                        width: 6,
                        height: 6,
                        decoration: BoxDecoration(
                          color: isDark
                              ? const Color(0xFF81C784)
                              : const Color(0xFF43A047),
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 5),
                      Text(
                        AppStrings.t('متصل الآن', 'Online now', 'En ligne'),
                        style: TextStyle(
                          fontSize: 11,
                          color: isDark
                              ? const Color(0xFF81C784)
                              : const Color(0xFF43A047),
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
              ],
            ),
          ),
        ],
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
    String? subtitle,
    String? trailing,
    bool destructive = false,
  }) {
    final cs = Theme.of(context).colorScheme;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        child: Container(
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
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: destructive ? cs.error : cs.onSurface,
                      ),
                    ),
                    if (subtitle != null) ...[
                      const SizedBox(height: 2),
                      Text(
                        subtitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 11,
                          color: color.withValues(alpha: .85),
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ],
                ),
              ),

              if (trailing != null)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: cs.error,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    trailing,
                    style: TextStyle(
                      color: cs.onError,
                      fontSize: 11,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                )
              else
                Icon(
                  Icons.arrow_forward_ios_rounded,
                  size: 13,
                  color: cs.onSurfaceVariant.withValues(alpha: .5),
                ),
            ],
          ),
        ),
      ),
    );
  }

  // ============================================================
  String _muteSubtitle(BuildContext context, String? mutedUntil) {
    if (mutedUntil == null || mutedUntil.isEmpty) {
      return AppStrings.t('مكتوم دائماً', 'Muted indefinitely', 'En sourdine');
    }
    try {
      final dt = DateTime.parse(mutedUntil.replaceFirst(' ', 'T'));
      final now = DateTime.now();
      if (dt.isBefore(now)) {
        return AppStrings.t('انتهى', 'Expired', 'Expiré');
      }
      final diff = dt.difference(now);
      if (diff.inHours < 24) {
        return AppStrings.t(
          'مكتوم حتى ${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}',
          'Muted until ${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}',
          'En sourdine jusqu\'à ${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}',
        );
      }
      if (diff.inDays < 7) {
        return AppStrings.t(
          'مكتوم لمدة ${diff.inDays} يوم',
          'Muted for ${diff.inDays} days',
          'En sourdine pendant ${diff.inDays} jours',
        );
      }
      return AppStrings.t(
        'مكتوم حتى ${dt.day}/${dt.month}',
        'Muted until ${dt.day}/${dt.month}',
        'En sourdine jusqu\'au ${dt.day}/${dt.month}',
      );
    } catch (_) {
      return AppStrings.t('مكتوم', 'Muted', 'En sourdine');
    }
  }
}
