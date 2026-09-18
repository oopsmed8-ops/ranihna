import 'package:flutter/material.dart';
import '../../models/user_admin_model.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_radius.dart';
import '../../theme/app_shadows.dart';
import '../../theme/app_text_styles.dart';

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
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        boxShadow: AppShadows.soft,
        border: Border.all(
          color: user.isActive
              ? Colors.transparent
              : AppColors.error.withValues(alpha: 0.3),
        ),
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        child: InkWell(
          borderRadius: BorderRadius.circular(AppRadius.lg),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              children: [
                Row(
                  children: [
                    // Avatar
                    _avatar(),
                    const SizedBox(width: 12),

                    // Info
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Flexible(
                                child: Text(
                                  user.name.isEmpty ? 'مستخدم' : user.name,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: AppTextStyles.title,
                                ),
                              ),
                              if (user.isVerified) ...[
                                const SizedBox(width: 4),
                                const Icon(Icons.verified_rounded,
                                    color: AppColors.info, size: 16),
                              ],
                              if (user.isAdmin) ...[
                                const SizedBox(width: 4),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 6, vertical: 2),
                                  decoration: BoxDecoration(
                                    color: AppColors.dashboard
                                        .withValues(alpha: 0.15),
                                    borderRadius: BorderRadius.circular(
                                        AppRadius.pill),
                                  ),
                                  child: const Text('👑 مدير',
                                      style: TextStyle(
                                        fontSize: 9,
                                        fontWeight: FontWeight.w700,
                                        color: AppColors.dashboard,
                                      )),
                                ),
                              ],
                            ],
                          ),
                          const SizedBox(height: 2),
                          Text('📞 ${user.phone}',
                              style: AppTextStyles.caption),
                          if (user.companyName.isNotEmpty)
                            Text('🏢 ${user.companyName}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: AppTextStyles.caption),
                        ],
                      ),
                    ),

                    // Status dot
                    Container(
                      width: 10,
                      height: 10,
                      decoration: BoxDecoration(
                        color: user.isActive
                            ? AppColors.success
                            : AppColors.error,
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: (user.isActive
                                    ? AppColors.success
                                    : AppColors.error)
                                .withValues(alpha: 0.4),
                            blurRadius: 6,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),

                const Divider(height: 20),

                // Actions row
                Row(
                  children: [
                    _action(
                      icon: user.isActive
                          ? Icons.toggle_on_rounded
                          : Icons.toggle_off_rounded,
                      label: user.isActive ? 'معطّل' : 'تفعيل',
                      color: user.isActive
                          ? AppColors.error
                          : AppColors.success,
                      onTap: onToggle,
                    ),
                    Container(
                        width: 1, height: 20, color: AppColors.divider),
                    _action(
                      icon: user.isVerified
                          ? Icons.verified_rounded
                          : Icons.verified_outlined,
                      label: user.isVerified ? 'إزالة الوسم' : 'وسم ✓',
                      color: user.isVerified
                          ? AppColors.textHint
                          : AppColors.info,
                      onTap: onVerify,
                    ),
                    Container(
                        width: 1, height: 20, color: AppColors.divider),
                    _action(
                      icon: Icons.edit_rounded,
                      label: 'تفاصيل',
                      color: AppColors.primary,
                      onTap: onTap,
                    ),
                    Container(
                        width: 1, height: 20, color: AppColors.divider),
                    _action(
                      icon: Icons.delete_rounded,
                      label: 'حذف',
                      color: AppColors.error,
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

  Widget _avatar() {
    return Container(
      width: 52,
      height: 52,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: user.isAdmin
              ? [AppColors.dashboard, const Color(0xFFE65100)]
              : [AppColors.primary, AppColors.primaryDark],
        ),
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(
            color: (user.isAdmin ? AppColors.dashboard : AppColors.primary)
                .withValues(alpha: 0.3),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      alignment: Alignment.center,
      child: Text(
        user.initial,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 22,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  Widget _action({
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
          borderRadius: BorderRadius.circular(AppRadius.sm),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, color: color, size: 18),
                const SizedBox(height: 2),
                Text(
                  label,
                  style: TextStyle(
                    color: color,
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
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