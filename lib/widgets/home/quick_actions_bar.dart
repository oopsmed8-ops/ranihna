import 'package:flutter/material.dart';
import '../../core/app_strings.dart';
import '../../theme/app_radius.dart';

class QuickActionsBar extends StatelessWidget {
  final VoidCallback onSearch;
  final VoidCallback onNotifications;
  final VoidCallback onProfile;

  /// عدد الإشعارات غير المقروءة (اختياري)
  final int notificationCount;

  const QuickActionsBar({
    super.key,
    required this.onSearch,
    required this.onNotifications,
    required this.onProfile,
    this.notificationCount = 0,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      padding: const EdgeInsets.all(6),
      decoration: BoxDecoration(
        color: cs.surface,
        borderRadius: BorderRadius.circular(AppRadius.pill),
        border: Border.all(
          color: cs.outlineVariant.withValues(alpha: isDark ? .30 : .55),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? .20 : .06),
            blurRadius: 14,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _action(
            context: context,
            icon: Icons.search_rounded,
            label: AppStrings.search,
            onTap: onSearch,
          ),
          _divider(cs),
          _action(
            context: context,
            icon: Icons.notifications_none_rounded,
            label: AppStrings.notifications,
            onTap: onNotifications,
            badge: notificationCount,
          ),
          _divider(cs),
          _action(
            context: context,
            icon: Icons.person_outline_rounded,
            label: AppStrings.profile,
            onTap: onProfile,
          ),
        ],
      ),
    );
  }

  Widget _action({
    required BuildContext context,
    required IconData icon,
    required String label,
    required VoidCallback onTap,
    int badge = 0,
  }) {
    final cs = Theme.of(context).colorScheme;

    return Expanded(
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(AppRadius.pill),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 10),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // Icon + Badge
                Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Icon(icon, size: 18, color: cs.primary),
                    if (badge > 0)
                      Positioned(
                        top: -6,
                        right: -8,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 5,
                            vertical: 1,
                          ),
                          constraints: const BoxConstraints(minWidth: 16),
                          decoration: BoxDecoration(
                            color: cs.error,
                            borderRadius: BorderRadius.circular(999),
                            border: Border.all(color: cs.surface, width: 1.4),
                          ),
                          alignment: Alignment.center,
                          child: Text(
                            badge > 99
                                ? '99+'
                                : badge > 9
                                ? '9+'
                                : '$badge',
                            style: TextStyle(
                              color: cs.onError,
                              fontSize: 9,
                              fontWeight: FontWeight.w800,
                              height: 1.1,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(width: 8),
                Flexible(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: cs.onSurface,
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

  Widget _divider(ColorScheme cs) => Container(
    width: 1,
    height: 22,
    color: cs.outlineVariant.withValues(alpha: .5),
  );
}
