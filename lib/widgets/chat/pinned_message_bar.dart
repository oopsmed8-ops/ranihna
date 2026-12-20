// lib/widgets/chat/pinned_message_bar.dart

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../core/app_strings.dart';
import '../../models/conversation_model.dart';
import '../../theme/app_radius.dart';

class PinnedMessageBar extends StatelessWidget {
  final PinnedMessage message;
  final int? currentUserId;
  final VoidCallback onTap;
  final VoidCallback? onUnpin;

  const PinnedMessageBar({
    super.key,
    required this.message,
    this.currentUserId,
    required this.onTap,
    this.onUnpin,
  });

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 320),
      curve: Curves.easeOutCubic,
      builder: (_, t, child) => Opacity(
        opacity: t,
        child: Transform.translate(
          offset: Offset(0, -12 * (1 - t)),
          child: child,
        ),
      ),
      child: _content(context),
    );
  }

  Widget _content(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isMine = currentUserId != null && message.senderId == currentUserId;

    // RTL-aware: border on the leading side (right in RTL)
    final isRtl = Directionality.of(context) == TextDirection.rtl;

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: isRtl ? Alignment.centerRight : Alignment.centerLeft,
          end: isRtl ? Alignment.centerLeft : Alignment.centerRight,
          colors: [
            cs.primary.withValues(alpha: isDark ? .15 : .08),
            cs.primary.withValues(alpha: isDark ? .04 : .02),
          ],
        ),
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border(
          right: isRtl
              ? BorderSide(color: cs.primary, width: 3)
              : BorderSide.none,
          left: !isRtl
              ? BorderSide(color: cs.primary, width: 3)
              : BorderSide.none,
        ),
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(AppRadius.md),
        child: InkWell(
          borderRadius: BorderRadius.circular(AppRadius.md),
          onTap: () {
            HapticFeedback.selectionClick();
            onTap();
          },
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            child: Row(
              children: [
                // ─── Icon ───
                Container(
                  width: 28,
                  height: 28,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: cs.primary.withValues(alpha: .14),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(
                    Icons.push_pin_rounded,
                    size: 14,
                    color: cs.primary,
                  ),
                ),
                const SizedBox(width: 10),

                // ─── Info ───
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              isMine
                                  ? AppStrings.t('أنت', 'You', 'Vous')
                                  : message.senderName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w800,
                                color: cs.primary,
                              ),
                            ),
                          ),
                          const SizedBox(width: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 1,
                            ),
                            decoration: BoxDecoration(
                              color: cs.primary.withValues(alpha: .12),
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              AppStrings.t('مثبّتة', 'Pinned', 'Épinglé'),
                              style: TextStyle(
                                fontSize: 9.5,
                                fontWeight: FontWeight.w800,
                                color: cs.primary,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 3),
                      Text(
                        message.preview,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12.5,
                          color: cs.onSurface,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),

                // ─── Unpin Button ───
                if (onUnpin != null)
                  Material(
                    color: Colors.transparent,
                    child: InkWell(
                      borderRadius: BorderRadius.circular(999),
                      onTap: () {
                        HapticFeedback.selectionClick();
                        onUnpin!();
                      },
                      child: Tooltip(
                        message: AppStrings.t(
                          'إلغاء التثبيت',
                          'Unpin',
                          'Désépingler',
                        ),
                        decoration: BoxDecoration(
                          color: cs.inverseSurface,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        textStyle: TextStyle(
                          color: cs.onInverseSurface,
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                        ),
                        child: Padding(
                          padding: const EdgeInsets.all(6),
                          child: Icon(
                            Icons.close_rounded,
                            size: 16,
                            color: cs.onSurfaceVariant,
                          ),
                        ),
                      ),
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
