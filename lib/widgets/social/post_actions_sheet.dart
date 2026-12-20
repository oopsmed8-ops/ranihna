import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';

import '../../models/post_model.dart';
import '../../services/post_report_service.dart';
import '../../services/social_service.dart';
import '../../core/app_strings.dart';
import '../../theme/app_radius.dart';
import '../common/app_text_field.dart';

class PostActionsSheet extends StatefulWidget {
  final PostModel post;
  final bool isMine;
  final VoidCallback onUpdated;

  const PostActionsSheet({
    super.key,
    required this.post,
    required this.isMine,
    required this.onUpdated,
  });

  @override
  State<PostActionsSheet> createState() => _PostActionsSheetState();
}

class _PostActionsSheetState extends State<PostActionsSheet> {
  bool _reported = false;

  ColorScheme get _cs => Theme.of(context).colorScheme;

  @override
  void initState() {
    super.initState();
    _loadReportState();
  }

  Future<void> _loadReportState() async {
    final reported = await PostReportService.hasReported(widget.post.id);
    if (mounted) setState(() => _reported = reported);
  }

  Future<void> _edit(BuildContext context) async {
    final ctrl = TextEditingController(text: widget.post.content);
    final res = await showDialog<String>(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.xl),
        ),
        title: Text(
          AppStrings.t('تعديل المنشور', 'Edit post', 'Modifier'),
          style: const TextStyle(fontWeight: FontWeight.w900),
        ),
        content: AppTextField(
          controller: ctrl,
          label: AppStrings.t('المحتوى', 'Content', 'Contenu'),
          maxLines: 5,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(AppStrings.t('إلغاء', 'Cancel', 'Annuler')),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, ctrl.text.trim()),
            child: Text(AppStrings.t('حفظ', 'Save', 'Enregistrer')),
          ),
        ],
      ),
    );

    ctrl.dispose();
    if (res == null || res.isEmpty) return;

    final updateRes = await SocialService.updatePost(
      id: widget.post.id,
      content: res,
    );

    if (updateRes['success'] == true) widget.onUpdated();
  }

  Future<void> _delete(BuildContext context) async {
    final cs = _cs;
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.xl),
        ),
        title: Text(
          AppStrings.t('حذف المنشور', 'Delete post', 'Supprimer'),
          style: const TextStyle(fontWeight: FontWeight.w900),
        ),
        content: Text(
          AppStrings.t(
            'هل أنت متأكد من حذف المنشور نهائياً؟',
            'Are you sure you want to delete this post?',
            'Voulez-vous vraiment supprimer ce post ?',
          ),
          style: const TextStyle(height: 1.5),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(AppStrings.t('إلغاء', 'Cancel', 'Annuler')),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: cs.error),
            child: Text(
              AppStrings.t('حذف', 'Delete', 'Supprimer'),
              style: const TextStyle(fontWeight: FontWeight.w800),
            ),
          ),
        ],
      ),
    );

    if (ok != true) return;
    final res = await SocialService.deletePost(widget.post.id);
    if (!context.mounted) return;
    Navigator.pop(context);
    if (res['success'] == true) widget.onUpdated();
  }

  Future<void> _togglePin(BuildContext context) async {
    await SocialService.togglePin(widget.post.id);
    if (!context.mounted) return;
    Navigator.pop(context);
    widget.onUpdated();
  }

  void _copyText(BuildContext context) {
    Clipboard.setData(ClipboardData(text: widget.post.content));
    Navigator.pop(context);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          AppStrings.t('تم نسخ النص', 'Text copied', 'Texte copié'),
        ),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Future<void> _share() async {
    final mediaUrl = widget.post.media.isNotEmpty
        ? widget.post.media.first.fileUrl
        : '';
    final payload = [
      if (widget.post.content.trim().isNotEmpty) widget.post.content.trim(),
      if (mediaUrl.isNotEmpty) mediaUrl,
      '— Rani Hna',
    ].join('\n\n');

    try {
      await Share.share(
        payload,
        subject: AppStrings.t(
          'منشور من Rani Hna',
          'Post from Rani Hna',
          'Publication de Rani Hna',
        ),
      );
    } finally {
      if (mounted) Navigator.pop(context);
    }
  }

  Future<void> _report() async {
    if (_reported) return;

    final reasons = <String>[
      AppStrings.t(
        'محتوى غير مناسب',
        'Inappropriate content',
        'Contenu inapproprié',
      ),
      AppStrings.t(
        'معلومات مضللة',
        'Misleading info',
        'Informations trompeuses',
      ),
      AppStrings.t(
        'إساءة أو تنمر',
        'Abuse or harassment',
        'Abus ou harcèlement',
      ),
      AppStrings.t('انتحال شخصية', 'Impersonation', 'Usurpation d\'identité'),
      AppStrings.t('محتوى مزعج', 'Spam', 'Spam'),
      AppStrings.t('سبب آخر', 'Other reason', 'Autre raison'),
    ];

    final reason = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (_) => _ReportReasonSheet(reasons: reasons),
    );
    if (reason == null) return;

    await PostReportService.report(postId: widget.post.id, reason: reason);

    if (!mounted) return;
    setState(() => _reported = true);
    Navigator.pop(context);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          AppStrings.t(
            'تم تسجيل البلاغ على هذا الجهاز',
            'Report recorded locally',
            'Signalement enregistré localement',
          ),
        ),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final cs = _cs;

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12),
      decoration: BoxDecoration(
        color: cs.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 44,
              height: 4,
              margin: const EdgeInsets.only(bottom: 12),
              decoration: BoxDecoration(
                color: cs.outlineVariant,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            if (widget.isMine) ...[
              _tile(
                icon: Icons.edit_rounded,
                color: cs.primary,
                label: AppStrings.t('تعديل المنشور', 'Edit post', 'Modifier'),
                onTap: () => _edit(context),
              ),
              _tile(
                icon: widget.post.isPinned
                    ? Icons.push_pin_outlined
                    : Icons.push_pin_rounded,
                color: cs.tertiary,
                label: widget.post.isPinned
                    ? AppStrings.t('إلغاء التثبيت', 'Unpin', 'Désépingler')
                    : AppStrings.t('تثبيت المنشور', 'Pin post', 'Épingler'),
                onTap: () => _togglePin(context),
              ),
              Divider(height: 1, color: cs.outlineVariant),
              _tile(
                icon: Icons.delete_rounded,
                color: cs.error,
                label: AppStrings.t('حذف المنشور', 'Delete post', 'Supprimer'),
                onTap: () => _delete(context),
                destructive: true,
              ),
            ] else ...[
              if (widget.post.content.isNotEmpty)
                _tile(
                  icon: Icons.copy_rounded,
                  color: cs.primary,
                  label: AppStrings.t('نسخ نص المنشور', 'Copy text', 'Copier'),
                  onTap: () => _copyText(context),
                ),
              _tile(
                icon: Icons.share_rounded,
                color: cs.primary,
                label: AppStrings.t('مشاركة المنشور', 'Share post', 'Partager'),
                onTap: _share,
              ),
              _tile(
                icon: _reported ? Icons.flag_rounded : Icons.report_outlined,
                color: _reported ? cs.onSurfaceVariant : cs.error,
                label: _reported
                    ? AppStrings.t(
                        'تم الإبلاغ مسبقاً',
                        'Already reported',
                        'Déjà signalé',
                      )
                    : AppStrings.t(
                        'الإبلاغ عن المنشور',
                        'Report post',
                        'Signaler',
                      ),
                onTap: _report,
                destructive: !_reported,
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _tile({
    required IconData icon,
    required Color color,
    required String label,
    required VoidCallback onTap,
    bool destructive = false,
  }) {
    final cs = _cs;
    return ListTile(
      leading: Container(
        width: 42,
        height: 42,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: color.withValues(alpha: .12),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Icon(icon, color: color, size: 20),
      ),
      title: Text(
        label,
        style: TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w700,
          color: destructive ? cs.error : cs.onSurface,
        ),
      ),
      onTap: onTap,
    );
  }
}

class _ReportReasonSheet extends StatelessWidget {
  const _ReportReasonSheet({required this.reasons});
  final List<String> reasons;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 18),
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
              Container(
                width: 42,
                height: 4,
                decoration: BoxDecoration(
                  color: cs.outlineVariant,
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              const SizedBox(height: 14),
              Text(
                AppStrings.t(
                  'ما سبب الإبلاغ؟',
                  'Why are you reporting?',
                  'Pourquoi signaler ?',
                ),
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w900,
                  color: cs.onSurface,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                AppStrings.t(
                  'بلاغ محلي للمراجعة على هذا الجهاز',
                  'Local report for this device',
                  'Signalement local',
                ),
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 11.5,
                  color: cs.onSurfaceVariant,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 8),
              ...reasons.map(
                (reason) => ListTile(
                  dense: true,
                  leading: Icon(
                    Icons.radio_button_unchecked_rounded,
                    color: cs.onSurfaceVariant,
                  ),
                  title: Text(
                    reason,
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w600,
                      color: cs.onSurface,
                    ),
                  ),
                  onTap: () => Navigator.pop(context, reason),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
