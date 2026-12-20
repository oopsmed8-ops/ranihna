// lib/widgets/chat/message_options_sheet.dart

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../core/app_strings.dart';
import '../../models/message_model.dart';
import '../../theme/app_radius.dart';

class MessageOptionsSheet extends StatelessWidget {
  final MessageModel message;
  final bool isMine;
  final bool isPinned;

  final VoidCallback onReply;
  final ValueChanged<String> onReact;
  final VoidCallback? onEdit;
  final VoidCallback onCopy;
  final VoidCallback onForward;
  final VoidCallback onDelete;
  final VoidCallback onDeleteForMe;
  final VoidCallback? onPin;
  final VoidCallback? onUnpin;

  const MessageOptionsSheet({
    super.key,
    required this.message,
    required this.isMine,
    this.isPinned = false,
    required this.onReply,
    required this.onReact,
    this.onEdit,
    required this.onCopy,
    required this.onForward,
    required this.onDelete,
    required this.onDeleteForMe,
    this.onPin,
    this.onUnpin,
  });

  static const _reactions = {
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

    final currentReaction = message.myReaction;
    final canEdit = onEdit != null && message.isText;

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 16),
      decoration: BoxDecoration(
        color: cs.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _handle(cs),
            _reactionsRow(context, currentReaction),

            const SizedBox(height: 14),
            _divider(cs),
            const SizedBox(height: 4),

            // ─── مجموعة: التفاعل ───
            _tile(
              context,
              icon: Icons.reply_rounded,
              label: AppStrings.t('رد', 'Reply', 'Répondre'),
              color: cs.primary,
              onTap: onReply,
            ),
            _tile(
              context,
              icon: Icons.copy_rounded,
              label: AppStrings.t('نسخ', 'Copy', 'Copier'),
              color: cs.tertiary,
              onTap: onCopy,
            ),
            _tile(
              context,
              icon: Icons.forward_rounded,
              label: AppStrings.t('إعادة توجيه', 'Forward', 'Transférer'),
              color: cs.primary,
              onTap: onForward,
            ),

            // ─── مجموعة: التحكم ───
            if (canEdit)
              _tile(
                context,
                icon: Icons.edit_rounded,
                label: AppStrings.t('تعديل', 'Edit', 'Modifier'),
                color: cs.tertiary,
                onTap: onEdit!,
              ),

            if (isPinned && onUnpin != null)
              _tile(
                context,
                icon: Icons.push_pin_outlined,
                label: AppStrings.t('إلغاء التثبيت', 'Unpin', 'Désépingler'),
                color: cs.error,
                onTap: onUnpin!,
              )
            else if (!isPinned && onPin != null)
              _tile(
                context,
                icon: Icons.push_pin_rounded,
                label: AppStrings.t('تثبيت الرسالة', 'Pin message', 'Épingler'),
                color: cs.tertiary,
                onTap: onPin!,
              ),

            // ─── مجموعة: الحذف ───
            const SizedBox(height: 4),
            _divider(cs),
            const SizedBox(height: 4),

            _tile(
              context,
              icon: Icons.visibility_off_rounded,
              label: AppStrings.t(
                'حذف عندي فقط',
                'Delete for me',
                'Supprimer pour moi',
              ),
              color: cs.onSurfaceVariant,
              onTap: onDeleteForMe,
            ),
            if (isMine)
              _tile(
                context,
                icon: Icons.delete_forever_rounded,
                label: AppStrings.t(
                  'حذف للجميع',
                  'Delete for everyone',
                  'Supprimer pour tous',
                ),
                color: cs.error,
                destructive: true,
                onTap: onDelete,
              ),
          ],
        ),
      ),
    );
  }

  // ============================================================
  // Handle
  // ============================================================
  Widget _handle(ColorScheme cs) => Container(
    width: 44,
    height: 4,
    margin: const EdgeInsets.only(bottom: 16),
    decoration: BoxDecoration(
      color: cs.outlineVariant,
      borderRadius: BorderRadius.circular(2),
    ),
  );

  Widget _divider(ColorScheme cs) =>
      Divider(height: 1, color: cs.outlineVariant.withValues(alpha: .5));

  // ============================================================
  // Reactions Row
  // ============================================================
  Widget _reactionsRow(BuildContext context, String? currentReaction) {
    final cs = Theme.of(context).colorScheme;

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
      decoration: BoxDecoration(
        color: cs.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: cs.outlineVariant.withValues(alpha: .5)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: _reactions.entries.map((e) {
          final isSelected = currentReaction == e.key;
          return Expanded(
            child: GestureDetector(
              onTap: () {
                HapticFeedback.selectionClick();
                onReact(e.key);
              },
              behavior: HitTestBehavior.opaque,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                padding: const EdgeInsets.symmetric(vertical: 6),
                decoration: BoxDecoration(
                  color: isSelected
                      ? cs.primary.withValues(alpha: .15)
                      : Colors.transparent,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Flexible(child: Text(e.value, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 24))),
                    if (isSelected)
                      Container(
                        margin: const EdgeInsets.only(top: 2),
                        width: 5,
                        height: 5,
                        decoration: BoxDecoration(
                          color: cs.primary,
                          shape: BoxShape.circle,
                        ),
                      )
                    else
                      const SizedBox(height: 7),
                  ],
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  // ============================================================
  // Tile
  // ============================================================
  Widget _tile(
    BuildContext context, {
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback onTap,
    bool destructive = false,
  }) {
    final cs = Theme.of(context).colorScheme;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () {
          HapticFeedback.selectionClick();
          onTap();
        },
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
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
                    fontWeight: FontWeight.w700,
                    color: destructive ? cs.error : cs.onSurface,
                  ),
                ),
              ),
              if (destructive)
                Icon(
                  Icons.warning_amber_rounded,
                  size: 16,
                  color: cs.error.withValues(alpha: .7),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
