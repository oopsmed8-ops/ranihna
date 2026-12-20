// lib/widgets/chat/chat_options_sheet.dart

import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../../models/conversation_model.dart';
import '../../core/app_strings.dart';
import '../../theme/app_radius.dart';

import 'package:test_flutter/widgets/common/safe_row.dart';
class ChatOptionsSheet extends StatelessWidget {
  final ConversationUser? otherUser;
  final bool isPinned;
  final bool isMuted;
  final bool isArchived;
  final bool isBlocked;
  final String? mutedUntil;

  final VoidCallback onViewProfile;
  final VoidCallback onSearch;
  final VoidCallback onPin;
  final VoidCallback onMute;
  final VoidCallback onArchive;
  final VoidCallback onBlock;
  final VoidCallback onDelete;

  const ChatOptionsSheet({
    super.key,
    required this.otherUser,
    required this.isPinned,
    required this.isMuted,
    this.isArchived = false,
    required this.isBlocked,
    this.mutedUntil,
    required this.onViewProfile,
    required this.onSearch,
    required this.onPin,
    required this.onMute,
    required this.onArchive,
    required this.onBlock,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    return Container(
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
              const SizedBox(height: 12),

              // Handle
              Container(
                width: 44,
                height: 4,
                decoration: BoxDecoration(
                  color: cs.outlineVariant,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),

              // User header
              if (otherUser != null) ...[
                const SizedBox(height: 20),
                _userHeader(context, cs),
              ],

              const SizedBox(height: 16),

              // ═══ Section 1: Actions on conversation ═══
              _tile(
                context,
                icon: Icons.person_rounded,
                color: cs.primary,
                title: AppStrings.t(
                  'عرض الملف الشخصي',
                  'View profile',
                  'Voir le profil',
                ),
                onTap: onViewProfile,
              ),
              _tile(
                context,
                icon: Icons.search_rounded,
                color: cs.tertiary,
                title: AppStrings.t(
                  'بحث في المحادثة',
                  'Search in chat',
                  'Rechercher dans la discussion',
                ),
                onTap: onSearch,
              ),
              _tile(
                context,
                icon: isPinned
                    ? Icons.push_pin_rounded
                    : Icons.push_pin_outlined,
                color: isPinned ? cs.primary : cs.onSurfaceVariant,
                title: isPinned
                    ? AppStrings.t('إلغاء التثبيت', 'Unpin', 'Désépingler')
                    : AppStrings.t('تثبيت المحادثة', 'Pin chat', 'Épingler'),
                subtitle: isPinned
                    ? AppStrings.t(
                        'المحادثة مثبتة في الأعلى',
                        'Chat is pinned on top',
                        'Discussion épinglée en haut',
                      )
                    : null,
                onTap: onPin,
              ),
              _tile(
                context,
                icon: isMuted
                    ? Icons.notifications_active_rounded
                    : Icons.notifications_off_rounded,
                color: isMuted ? cs.primary : cs.onSurfaceVariant,
                title: isMuted
                    ? AppStrings.t('إلغاء الكتم', 'Unmute', 'Réactiver')
                    : AppStrings.t(
                        'كتم الإشعارات',
                        'Mute notifications',
                        'Désactiver les notifications',
                      ),
                subtitle: isMuted && mutedUntil != null
                    ? _mutedUntilLabel(mutedUntil!)
                    : (isMuted
                          ? AppStrings.t(
                              'مكتوم حالياً',
                              'Currently muted',
                              'Actuellement en sourdine',
                            )
                          : null),
                onTap: onMute,
              ),
              _tile(
                context,
                icon: isArchived
                    ? Icons.unarchive_rounded
                    : Icons.archive_rounded,
                color: isArchived ? cs.primary : cs.onSurfaceVariant,
                title: isArchived
                    ? AppStrings.t('إلغاء الأرشفة', 'Unarchive', 'Désarchiver')
                    : AppStrings.t(
                        'أرشفة المحادثة',
                        'Archive chat',
                        'Archiver',
                      ),
                subtitle: isArchived
                    ? AppStrings.t(
                        'محفوظة في الأرشيف',
                        'Saved in archive',
                        'Enregistrée dans l\'archive',
                      )
                    : null,
                onTap: onArchive,
              ),

              // ═══ Divider ═══
              Divider(
                height: 24,
                indent: 20,
                endIndent: 20,
                color: cs.outlineVariant.withValues(alpha: .5),
              ),

              // ═══ Section 2: Danger zone ═══
              _tile(
                context,
                icon: isBlocked ? Icons.lock_open_rounded : Icons.block_rounded,
                color: isBlocked ? cs.primary : cs.error,
                title: isBlocked
                    ? AppStrings.t('إلغاء الحظر', 'Unblock user', 'Débloquer')
                    : AppStrings.t(
                        'حظر المستخدم',
                        'Block user',
                        'Bloquer l\'utilisateur',
                      ),
                subtitle: isBlocked
                    ? AppStrings.t(
                        'لن يتمكن من مراسلتك',
                        'They cannot message you',
                        'Ne pourra plus vous écrire',
                      )
                    : null,
                onTap: onBlock,
              ),
              _tile(
                context,
                icon: Icons.delete_forever_rounded,
                color: cs.error,
                title: AppStrings.t(
                  'حذف المحادثة',
                  'Delete chat',
                  'Supprimer la discussion',
                ),
                subtitle: AppStrings.t(
                  'سيتم الحذف من قائمتك فقط',
                  'Removed from your list only',
                  'Supprimée de votre liste uniquement',
                ),
                destructive: true,
                onTap: onDelete,
              ),

              const SizedBox(height: 12),
            ],
          ),
        ),
      ),
    );
  }

  // ============================================================
  // User Header
  // ============================================================
  Widget _userHeader(BuildContext context, ColorScheme cs) {
    final user = otherUser!;
    final avatar = user.avatarUrl;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Row(
        children: [
          // Avatar
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              color: cs.primary.withValues(alpha: .15),
              shape: BoxShape.circle,
              image: avatar.isNotEmpty
                  ? DecorationImage(
                      image: CachedNetworkImageProvider(avatar),
                      fit: BoxFit.cover,
                      onError: (_, __) {},
                    )
                  : null,
            ),
            alignment: Alignment.center,
            child: avatar.isEmpty
                ? Text(
                    user.name.isNotEmpty ? user.name[0].toUpperCase() : '?',
                    style: TextStyle(
                      color: cs.primary,
                      fontWeight: FontWeight.w900,
                      fontSize: 20,
                    ),
                  )
                : null,
          ),
          const SizedBox(width: 12),

          // Name + Verified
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
                          fontWeight: FontWeight.w800,
                          color: cs.onSurface,
                        ),
                      ),
                    ),
                    if (user.isVerified) ...[
                      const SizedBox(width: 4),
                      Icon(Icons.verified_rounded, size: 16, color: cs.primary),
                    ],
                  ],
                ),
                if (user.isOnline) ...[
                  const SizedBox(height: 3),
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
                        AppStrings.t('متصل الآن', 'Online now', 'En ligne'),
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                          color: cs.primary,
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
    );
  }

  // ============================================================
  // Tile
  // ============================================================
  Widget _tile(
    BuildContext context, {
    required IconData icon,
    required Color color,
    required String title,
    String? subtitle,
    required VoidCallback onTap,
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
              // Icon
              Container(
                width: 42,
                height: 42,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: .12),
                  borderRadius: BorderRadius.circular(13),
                ),
                child: Icon(icon, color: color, size: 20),
              ),
              const SizedBox(width: 14),

              // Title + Subtitle
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w700,
                        color: destructive ? cs.error : cs.onSurface,
                      ),
                    ),
                    if (subtitle != null && subtitle.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        subtitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w500,
                          color: cs.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ],
                ),
              ),

              // Arrow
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
  // Helpers
  // ============================================================
  String _mutedUntilLabel(String iso) {
    try {
      final dt = DateTime.parse(iso.replaceFirst(' ', 'T'));
      final now = DateTime.now();
      if (dt.isBefore(now)) {
        return AppStrings.t('انتهى الكتم', 'Mute expired', 'Sourdine expirée');
      }
      final diff = dt.difference(now);
      if (diff.inDays >= 1) {
        return AppStrings.t(
          'مكتوم حتى ${diff.inDays} يوم',
          'Muted for ${diff.inDays}d',
          'Sourdine ${diff.inDays}j',
        );
      }
      if (diff.inHours >= 1) {
        return AppStrings.t(
          'مكتوم حتى ${diff.inHours} ساعة',
          'Muted for ${diff.inHours}h',
          'Sourdine ${diff.inHours}h',
        );
      }
      return AppStrings.t(
        'مكتوم حتى ${diff.inMinutes} دقيقة',
        'Muted for ${diff.inMinutes}m',
        'Sourdine ${diff.inMinutes}min',
      );
    } catch (_) {
      return '';
    }
  }
}
