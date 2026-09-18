import 'package:flutter/material.dart';
import '../../models/post_model.dart';
import '../../services/social_service.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_radius.dart';
import '../../theme/app_text_styles.dart';
import '../common/app_text_field.dart';

class PostActionsSheet extends StatelessWidget {
  final PostModel post;
  final bool isMine;
  final VoidCallback onUpdated;

  const PostActionsSheet({
    super.key,
    required this.post,
    required this.isMine,
    required this.onUpdated,
  });

  void _edit(BuildContext context) {
    final ctrl = TextEditingController(text: post.content);
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.xl)),
        title: const Text('✏️ تعديل المنشور'),
        content: AppTextField(
          controller: ctrl,
          label: 'المحتوى',
          maxLines: 5,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('إلغاء'),
          ),
          TextButton(
            onPressed: () async {
              final res = await SocialService.updatePost(
                id: post.id,
                content: ctrl.text.trim(),
              );
              if (!context.mounted) return;
              Navigator.pop(context);
              if (res['success'] == true) onUpdated();
            },
            child: const Text('حفظ'),
          ),
        ],
      ),
    );
  }

  Future<void> _delete(BuildContext context) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.xl)),
        title: const Text('🗑️ حذف المنشور'),
        content: const Text('هل أنت متأكد من حذف المنشور نهائياً؟'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('إلغاء'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: AppColors.error),
            child: const Text('حذف'),
          ),
        ],
      ),
    );

    if (ok != true) return;

    final res = await SocialService.deletePost(post.id);
    if (!context.mounted) return;
    Navigator.pop(context);
    if (res['success'] == true) onUpdated();
  }

  Future<void> _togglePin(BuildContext context) async {
    await SocialService.togglePin(post.id);
    if (!context.mounted) return;
    Navigator.pop(context);
    onUpdated();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12),
      decoration: const BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 44, height: 4,
              margin: const EdgeInsets.only(bottom: 12),
              decoration: BoxDecoration(
                color: AppColors.border,
                borderRadius: BorderRadius.circular(2),
              ),
            ),

            if (isMine) ...[
              ListTile(
                leading: const Icon(Icons.edit_rounded,
                    color: AppColors.primary),
                title: const Text('تعديل المنشور'),
                onTap: () => _edit(context),
              ),
              ListTile(
                leading: Icon(
                  post.isPinned
                      ? Icons.push_pin_outlined
                      : Icons.push_pin_rounded,
                  color: AppColors.warning,
                ),
                title: Text(post.isPinned ? 'إلغاء التثبيت' : 'تثبيت المنشور'),
                onTap: () => _togglePin(context),
              ),
              const Divider(height: 1),
              ListTile(
                leading: const Icon(Icons.delete_rounded,
                    color: AppColors.error),
                title: const Text('حذف المنشور',
                    style: TextStyle(color: AppColors.error)),
                onTap: () => _delete(context),
              ),
            ] else ...[
              ListTile(
                leading: const Icon(Icons.copy_rounded,
                    color: AppColors.info),
                title: const Text('نسخ نص المنشور'),
                onTap: () {
                  // Clipboard
                  Navigator.pop(context);
                },
              ),
              ListTile(
                leading: const Icon(Icons.share_rounded,
                    color: AppColors.success),
                title: const Text('مشاركة'),
                onTap: () => Navigator.pop(context),
              ),
              ListTile(
                leading: const Icon(Icons.report_outlined,
                    color: AppColors.error),
                title: const Text('إبلاغ عن المنشور'),
                onTap: () => Navigator.pop(context),
              ),
            ],
          ],
        ),
      ),
    );
  }
}