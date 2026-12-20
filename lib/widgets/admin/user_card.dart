import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../../models/user_admin_model.dart';
import '../../core/app_strings.dart';
import '../../theme/app_radius.dart';

import 'package:test_flutter/widgets/common/safe_row.dart';
class UserCard extends StatelessWidget {
  final UserAdminModel user;
  final VoidCallback onTap;
  final VoidCallback onToggle;
  final VoidCallback onVerify;
  final VoidCallback onDelete;

  const UserCard({
    super.key,
    required this.user,
    required this.onTap,
    required this.onToggle,
    required this.onVerify,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isAdmin = user.isAdmin;

    final accent = isAdmin
        ? (isDark ? const Color(0xFFFFB74D) : const Color(0xFFF57C00))
        : cs.primary;

    final borderColor = !user.isActive
        ? cs.error.withValues(alpha: .35)
        : user.isVerified
        ? cs.primary.withValues(alpha: .35)
        : cs.outlineVariant.withValues(alpha: isDark ? .35 : .55);

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: cs.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: borderColor, width: 1.2),
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(20),
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: onTap,
          onLongPress: () => _showQuickActions(context),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // ═══ Row 1: Avatar + Name + Badges + Status Dot ═══
                Row(
                  children: [
                    _avatar(context, accent, isAdmin),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Name + Verified + Admin
                          Row(
                            children: [
                              Flexible(
                                child: Text(
                                  user.name.isEmpty
                                      ? AppStrings.t(
                                          'مستخدم',
                                          'User',
                                          'Utilisateur',
                                        )
                                      : user.name,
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
                                Icon(
                                  Icons.verified_rounded,
                                  color: cs.primary,
                                  size: 16,
                                ),
                              ],
                              if (isAdmin) ...[
                                const SizedBox(width: 6),
                                _pill(
                                  label: AppStrings.t('مدير', 'Admin', 'Admin'),
                                  icon: Icons.shield_rounded,
                                  color: accent,
                                  cs: cs,
                                ),
                              ],
                            ],
                          ),
                          const SizedBox(height: 4),

                          // Phone
                          SafeRow(
                            children: [
                              Icon(
                                Icons.phone_rounded,
                                size: 12,
                                color: cs.onSurfaceVariant,
                              ),
                              const SizedBox(width: 5),
                              Text(
                                user.phone.isEmpty ? '—' : user.phone,
                                style: TextStyle(
                                  color: cs.onSurfaceVariant,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),

                          // Email (if exists)
                          if ((user.email ?? '').isNotEmpty) ...[
                            const SizedBox(height: 2),
                            Row(
                              children: [
                                Icon(
                                  Icons.email_rounded,
                                  size: 12,
                                  color: cs.onSurfaceVariant,
                                ),
                                const SizedBox(width: 5),
                                Expanded(
                                  child: Text(
                                    user.email!,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      color: cs.onSurfaceVariant,
                                      fontSize: 12,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ],
                      ),
                    ),

                    // Status Dot
                    _statusDot(cs, isDark),
                  ],
                ),

                // ═══ Row 2: Meta Chips ═══
                if (_hasMetaInfo()) ...[
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: _metaChips(context, cs, accent),
                  ),
                ],

                // ═══ Row 3: Account Type / Company ═══
                if (user.companyName.isNotEmpty ||
                    (user.accountType ?? '').isNotEmpty) ...[
                  const SizedBox(height: 10),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: cs.surfaceContainerHighest,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      children: [
                        if (user.companyName.isNotEmpty) ...[
                          Icon(
                            Icons.business_rounded,
                            size: 14,
                            color: cs.onSurfaceVariant,
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              user.companyName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: cs.onSurface,
                                fontSize: 11.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                        if (user.companyName.isNotEmpty &&
                            (user.accountType ?? '').isNotEmpty)
                          Container(
                            width: 1,
                            height: 14,
                            margin: const EdgeInsets.symmetric(horizontal: 8),
                            color: cs.outlineVariant,
                          ),
                        if ((user.accountType ?? '').isNotEmpty)
                          _accountTypeChip(cs, accent),
                      ],
                    ),
                  ),
                ],

                // ═══ Row 4: Actions ═══
                const SizedBox(height: 12),
                Divider(
                  height: 1,
                  color: cs.outlineVariant.withValues(alpha: .5),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    _action(
                      context: context,
                      icon: user.isActive
                          ? Icons.block_rounded
                          : Icons.check_circle_rounded,
                      label: user.isActive
                          ? AppStrings.t('تعطيل', 'Disable', 'Désactiver')
                          : AppStrings.t('تفعيل', 'Enable', 'Activer'),
                      color: user.isActive ? cs.error : cs.primary,
                      onTap: onToggle,
                    ),
                    _divider(cs),
                    _action(
                      context: context,
                      icon: user.isVerified
                          ? Icons.verified_rounded
                          : Icons.verified_outlined,
                      label: user.isVerified
                          ? AppStrings.t('إزالة', 'Unverify', 'Retirer')
                          : AppStrings.t('توثيق', 'Verify', 'Vérifier'),
                      color: user.isVerified ? cs.onSurfaceVariant : cs.primary,
                      onTap: onVerify,
                    ),
                    _divider(cs),
                    _action(
                      context: context,
                      icon: Icons.edit_rounded,
                      label: AppStrings.t('تفاصيل', 'Details', 'Détails'),
                      color: cs.primary,
                      onTap: onTap,
                    ),
                    _divider(cs),
                    _action(
                      context: context,
                      icon: Icons.delete_rounded,
                      label: AppStrings.t('حذف', 'Delete', 'Supprimer'),
                      color: cs.error,
                      onTap: onDelete,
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

  // ============================================================
  // Avatar
  // ============================================================
  Widget _avatar(BuildContext context, Color accent, bool isAdmin) {
    final cs = Theme.of(context).colorScheme;
    final avatar = user.avatarUrl ?? '';

    return Stack(
      children: [
        Container(
          width: 54,
          height: 54,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: isAdmin
                  ? [accent, Color.lerp(accent, Colors.black, .30)!]
                  : [cs.primary, Color.lerp(cs.primary, Colors.black, .25)!],
            ),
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
                  user.initial,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 22,
                    fontWeight: FontWeight.w900,
                  ),
                )
              : null,
        ),
        // Verified badge on avatar
        if (user.isVerified)
          Positioned(
            bottom: 0,
            right: 0,
            child: Container(
              padding: const EdgeInsets.all(2),
              decoration: BoxDecoration(
                color: cs.surface,
                shape: BoxShape.circle,
              ),
              child: Icon(Icons.verified_rounded, color: cs.primary, size: 15),
            ),
          ),
      ],
    );
  }

  // ============================================================
  // Status Dot
  // ============================================================
  Widget _statusDot(ColorScheme cs, bool isDark) {
    final color = user.isActive ? cs.primary : cs.error;
    return Container(
      width: 10,
      height: 10,
      decoration: BoxDecoration(
        color: color,
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(
            color: color.withValues(alpha: .45),
            blurRadius: 8,
            spreadRadius: 1,
          ),
        ],
      ),
    );
  }

  // ============================================================
  // Pill
  // ============================================================
  Widget _pill({
    required String label,
    required IconData icon,
    required Color color,
    required ColorScheme cs,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: .15),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: color.withValues(alpha: .30)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 10, color: color),
          const SizedBox(width: 3),
          Flexible(child: Text(
            label, maxLines: 1, overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 9.5,
              fontWeight: FontWeight.w800,
              color: color,
            ),
          )),
        ],
      ),
    );
  }

  // ============================================================
  // Meta Info Check
  // ============================================================
  bool _hasMetaInfo() {
    return (user.profession ?? '').isNotEmpty ||
        (user.workplace ?? '').isNotEmpty ||
        (user.locationName ?? '').isNotEmpty ||
        (user.lastLogin ?? '').isNotEmpty;
  }

  List<Widget> _metaChips(BuildContext context, ColorScheme cs, Color accent) {
    final chips = <Widget>[];

    if ((user.profession ?? '').isNotEmpty) {
      chips.add(
        _chip(
          icon: Icons.work_rounded,
          label: user.profession!,
          color: cs.primary,
          cs: cs,
        ),
      );
    }

    if ((user.workplace ?? '').isNotEmpty) {
      chips.add(
        _chip(
          icon: Icons.business_center_rounded,
          label: user.workplace!,
          color: accent,
          cs: cs,
        ),
      );
    }

    if ((user.locationName ?? '').isNotEmpty) {
      chips.add(
        _chip(
          icon: Icons.location_on_rounded,
          label: user.locationName!,
          color: cs.tertiary,
          cs: cs,
        ),
      );
    }

    if ((user.lastLogin ?? '').isNotEmpty) {
      chips.add(
        _chip(
          icon: Icons.access_time_rounded,
          label: _formatLastLogin(user.lastLogin!),
          color: cs.onSurfaceVariant,
          cs: cs,
        ),
      );
    }

    return chips;
  }

  Widget _chip({
    required IconData icon,
    required String label,
    required Color color,
    required ColorScheme cs,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: .10),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: color.withValues(alpha: .25)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 11, color: color),
          const SizedBox(width: 4),
          Flexible(child: Text(
            label, maxLines: 1, overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 10.5,
              fontWeight: FontWeight.w700,
              color: color,
            ),
          )),
        ],
      ),
    );
  }

  Widget _accountTypeChip(ColorScheme cs, Color accent) {
    final type = user.accountType ?? '';
    String label;
    IconData icon;

    switch (type) {
      case 'employee':
        label = AppStrings.t('موظف', 'Employee', 'Employé');
        icon = Icons.badge_rounded;
        break;
      case 'student':
        label = AppStrings.t('طالب', 'Student', 'Étudiant');
        icon = Icons.school_rounded;
        break;
      case 'freelancer':
        label = AppStrings.t('عامل حر', 'Freelancer', 'Indépendant');
        icon = Icons.laptop_mac_rounded;
        break;
      case 'other':
        label = AppStrings.t('أخرى', 'Other', 'Autre');
        icon = Icons.more_horiz_rounded;
        break;
      default:
        label = type;
        icon = Icons.person_rounded;
    }

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 13, color: accent),
        const SizedBox(width: 4),
        Flexible(child: Text(
          label, maxLines: 1, overflow: TextOverflow.ellipsis,
          style: TextStyle(
            color: accent,
            fontSize: 11,
            fontWeight: FontWeight.w700,
          ),
        )),
      ],
    );
  }

  // ============================================================
  // Actions
  // ============================================================
  Widget _action({
    required BuildContext context,
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback onTap,
  }) {
    return Expanded(
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(8),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, color: color, size: 18),
                const SizedBox(height: 3),
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: color,
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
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

  // ============================================================
  // Quick Actions (long-press)
  // ============================================================
  void _showQuickActions(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      backgroundColor: cs.surface,
      builder: (_) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 8),
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: cs.outlineVariant,
                borderRadius: BorderRadius.circular(4),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              user.name,
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w900,
                color: cs.onSurface,
              ),
            ),
            const SizedBox(height: 8),
            ListTile(
              leading: Icon(
                user.isActive
                    ? Icons.block_rounded
                    : Icons.check_circle_rounded,
                color: user.isActive ? cs.error : cs.primary,
              ),
              title: Text(
                user.isActive
                    ? AppStrings.t('تعطيل', 'Disable', 'Désactiver')
                    : AppStrings.t('تفعيل', 'Enable', 'Activer'),
              ),
              onTap: () {
                Navigator.pop(context);
                onToggle();
              },
            ),
            ListTile(
              leading: Icon(
                user.isVerified
                    ? Icons.verified_rounded
                    : Icons.verified_outlined,
                color: user.isVerified ? cs.onSurfaceVariant : cs.primary,
              ),
              title: Text(
                user.isVerified
                    ? AppStrings.t(
                        'إزالة التوثيق',
                        'Unverify',
                        'Retirer vérif.',
                      )
                    : AppStrings.t('توثيق', 'Verify', 'Vérifier'),
              ),
              onTap: () {
                Navigator.pop(context);
                onVerify();
              },
            ),
            ListTile(
              leading: Icon(Icons.delete_rounded, color: cs.error),
              title: Text(AppStrings.t('حذف', 'Delete', 'Supprimer')),
              onTap: () {
                Navigator.pop(context);
                onDelete();
              },
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }

  // ============================================================
  String _formatLastLogin(String iso) {
    try {
      final dt = DateTime.parse(iso.replaceFirst(' ', 'T'));
      final diff = DateTime.now().difference(dt);
      if (diff.inMinutes < 1)
        return AppStrings.t('الآن', 'Now', 'À l\'instant');
      if (diff.inMinutes < 60) {
        return AppStrings.t(
          'منذ ${diff.inMinutes} د',
          '${diff.inMinutes}m ago',
          'il y a ${diff.inMinutes}m',
        );
      }
      if (diff.inHours < 24) {
        return AppStrings.t(
          'منذ ${diff.inHours} س',
          '${diff.inHours}h ago',
          'il y a ${diff.inHours}h',
        );
      }
      if (diff.inDays < 30) {
        return AppStrings.t(
          'منذ ${diff.inDays} يوم',
          '${diff.inDays}d ago',
          'il y a ${diff.inDays}j',
        );
      }
      return '${dt.day}/${dt.month}/${dt.year}';
    } catch (_) {
      return iso;
    }
  }
}
