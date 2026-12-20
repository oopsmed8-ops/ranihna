// lib/screens/repair_request_details_screen.dart

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/app_locale.dart';
import '../core/app_strings.dart';
import '../core/attachment_downloader.dart';
import '../core/localized_text.dart';
import '../models/repair_request_model.dart';
import '../models/repair_service_model.dart';
import '../services/repair_service.dart';
import '../theme/app_colors.dart';
import '../theme/app_radius.dart';
import '../theme/app_shadows.dart';
import '../widgets/common/app_error.dart';
import '../widgets/common/app_loader.dart';
import '../widgets/repair/repair_media_viewer_v2.dart';

/// ============================================================
/// RepairRequestDetailsScreen — تفاصيل طلب الصيانة
/// ============================================================
///
/// ✅ v2.2 — ترجمة كاملة + Dark Mode + تنزيل المرفقات
///           + عرض الأولوية بأيقونة Material
///           + تباعد موحّد
class RepairRequestDetailsScreen extends StatefulWidget {
  final RepairRequestModel request;

  /// يُستدعى عند نجاح إلغاء أو حذف
  final VoidCallback? onChanged;

  const RepairRequestDetailsScreen({
    super.key,
    required this.request,
    this.onChanged,
  });

  @override
  State<RepairRequestDetailsScreen> createState() =>
      _RepairRequestDetailsScreenState();
}

class _RepairRequestDetailsScreenState
    extends State<RepairRequestDetailsScreen> {
  late RepairRequestModel _request;
  RepairServiceModel? _service;
  bool _loading = true;
  bool _cancelling = false;
  bool _deleting = false;

  /// ✅ v2.2 — إدارة تنزيل المرفقات
  final Set<int> _downloadingIds = {};

  /// المسافة الموحّدة بين البطاقات
  static const double _gap = 12;

  @override
  void initState() {
    super.initState();
    _request = widget.request;
    _loadDetails();
  }

  // ============================================================
  // Load
  // ============================================================
  Future<void> _loadDetails() async {
    setState(() => _loading = true);

    try {
      final fresh = await RepairService.fetchRequestById(_request.id);
      if (fresh != null) {
        _request = fresh;
      }

      if (_request.serviceId != null) {
        try {
          _service = await RepairService.fetchServiceById(_request.serviceId!);
        } catch (_) {
          _service = null;
        }
      }
    } catch (_) {}

    if (mounted) setState(() => _loading = false);
  }

  // ============================================================
  // Helpers
  // ============================================================
  bool get _canCancel =>
      _request.status == 'pending' || _request.status == 'in_progress';

  bool get _canDelete => true;

  Color _repairColor(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return isDark ? const Color(0xFF72DED4) : AppColors.repair;
  }

  Color _statusColor(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    switch (_request.status) {
      case 'pending':
        return isDark ? const Color(0xFFFFB74D) : AppColors.pending;
      case 'in_progress':
        return isDark ? const Color(0xFFBA68C8) : AppColors.processing;
      case 'completed':
        return isDark ? const Color(0xFF81C784) : AppColors.success;
      case 'cancelled':
        return isDark ? const Color(0xFFEF9A9A) : AppColors.cancelled;
      default:
        return Theme.of(context).colorScheme.onSurfaceVariant;
    }
  }

  IconData _statusIcon() {
    switch (_request.status) {
      case 'pending':
        return Icons.schedule_rounded;
      case 'in_progress':
        return Icons.build_circle_rounded;
      case 'completed':
        return Icons.check_circle_rounded;
      case 'cancelled':
        return Icons.cancel_rounded;
      default:
        return Icons.info_outline_rounded;
    }
  }

  /// ✅ v2.2 — ترجمة الحالة عبر AppStrings
  String _statusLabel() => AppStrings.orderStatus(_request.statusKey);

  /// ✅ v2.2 — لون الأولوية
  Color _priorityColor(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    switch (_request.priority) {
      case 'urgent':
        return isDark ? const Color(0xFFEF9A9A) : AppColors.error;
      case 'high':
        return isDark ? const Color(0xFFFFB74D) : AppColors.warning;
      case 'low':
        return isDark ? const Color(0xFF81C784) : AppColors.success;
      default:
        return isDark ? const Color(0xFF64B5F6) : AppColors.info;
    }
  }

  String _formatDateTime(String raw) {
    if (raw.isEmpty) return '—';
    try {
      final dt = DateTime.parse(raw.replaceFirst(' ', 'T'));
      return '${dt.day.toString().padLeft(2, '0')}/'
          '${dt.month.toString().padLeft(2, '0')}/'
          '${dt.year} • '
          '${dt.hour.toString().padLeft(2, '0')}:'
          '${dt.minute.toString().padLeft(2, '0')}';
    } catch (_) {
      return raw;
    }
  }

  // ============================================================
  // Actions
  // ============================================================
  Future<void> _cancel() async {
    if (_cancelling || !_canCancel) return;

    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.xl),
        ),
        title: LText(
          AppStrings.t('إلغاء الطلب', 'Cancel request', 'Annuler la demande'),
        ),
        content: LText(
          AppStrings.t(
            'هل أنت متأكد من إلغاء طلب الصيانة؟\n'
                'لا يمكن التراجع عن هذا الإجراء.',
            'Are you sure you want to cancel this repair request?\n'
                'This action cannot be undone.',
            'Voulez-vous vraiment annuler cette demande de réparation ?\n'
                'Cette action est irréversible.',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: LText(AppStrings.t('إلغاء', 'Cancel', 'Annuler')),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: AppColors.warning),
            child: LText(
              AppStrings.t(
                'تأكيد الإلغاء',
                'Confirm cancellation',
                'Confirmer l’annulation',
              ),
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );

    if (ok != true) return;
    if (!mounted) return;

    setState(() => _cancelling = true);

    final res = await RepairService.cancelRequest(_request.id);

    if (!mounted) return;
    setState(() => _cancelling = false);

    if (res['success'] == true) {
      setState(() {
        _request = _request.copyWith(status: 'cancelled');
      });
      widget.onChanged?.call();
      _snack(
        AppStrings.t(
          '✅ تم إلغاء الطلب',
          '✅ Request cancelled',
          '✅ Demande annulée',
        ),
        isError: false,
      );
    } else {
      _snack(
        res['message']?.toString() ??
            AppStrings.t(
              '❌ فشل الإلغاء',
              '❌ Cancellation failed',
              '❌ Échec de l’annulation',
            ),
        isError: true,
      );
    }
  }

  Future<void> _delete() async {
    if (_deleting) return;

    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.xl),
        ),
        title: LText(
          AppStrings.t('حذف الطلب', 'Delete request', 'Supprimer la demande'),
        ),
        content: LText(
          AppStrings.t(
            'سيختفي الطلب من قائمتك نهائياً.\n'
                'سيتم إشعار الإدارة بذلك.',
            'The request will disappear permanently from your list.\n'
                'Admin will be notified.',
            'La demande disparaîtra définitivement de votre liste.\n'
                'L’administrateur sera notifié.',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: LText(AppStrings.t('إلغاء', 'Cancel', 'Annuler')),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: AppColors.error),
            child: LText(
              AppStrings.t('حذف', 'Delete', 'Supprimer'),
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );

    if (ok != true) return;
    if (!mounted) return;

    setState(() => _deleting = true);

    final res = await RepairService.userDeleteRequest(_request.id);

    if (!mounted) return;
    setState(() => _deleting = false);

    if (res['success'] == true) {
      widget.onChanged?.call();
      if (!mounted) return;
      Navigator.pop(context, true);
    } else {
      _snack(
        res['message']?.toString() ??
            AppStrings.t(
              '❌ فشل الحذف',
              '❌ Delete failed',
              '❌ Échec de la suppression',
            ),
        isError: true,
      );
    }
  }

  void _copyReference() {
    Clipboard.setData(ClipboardData(text: _request.displayReference));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: LText(
          AppStrings.t(
            '📋 تم نسخ رقم الطلب',
            '📋 Order reference copied',
            '📋 Référence copiée',
          ),
        ),
        behavior: SnackBarBehavior.floating,
        backgroundColor: AppColors.success,
        duration: const Duration(seconds: 2),
      ),
    );
  }

  // ============================================================
  // ✅ v2.2 — تنزيل المرفقات
  // ============================================================
  Future<void> _downloadMedia(RepairMediaModel m) async {
    if (_downloadingIds.contains(m.id)) return;

    setState(() => _downloadingIds.add(m.id));

    final type = m.isImage ? 'image' : (m.isVideo ? 'video' : 'file');

    final res = await AttachmentDownloader.save(
      url: m.fileUrl,
      type: type,
      filename: m.originalFilename,
    );

    if (!mounted) return;
    setState(() => _downloadingIds.remove(m.id));

    _snack(
      res['message']?.toString() ??
          AppStrings.t('✅ تم الحفظ', '✅ Saved', '✅ Enregistré'),
      isError: res['success'] != true,
    );
  }

  void _snack(String msg, {required bool isError}) {
    if (!mounted) return;
    final scheme = Theme.of(context).colorScheme;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        behavior: SnackBarBehavior.floating,
        backgroundColor: isError
            ? AppColors.error
            : scheme.surfaceContainerHighest,
        duration: const Duration(seconds: 2),
      ),
    );
  }

  // ============================================================
  // Build
  // ============================================================
  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Directionality(
      textDirection: AppLocaleController.instance.direction,
      child: Scaffold(
        backgroundColor: scheme.surface,
        appBar: AppBar(
          leading: const BackButton(),
          title: LText(
            AppStrings.t(
              'تفاصيل طلب الصيانة',
              'Repair request details',
              'Détails de la demande',
            ),
            style: TextStyle(
              fontWeight: FontWeight.w900,
              color: scheme.onSurface,
            ),
          ),
          backgroundColor: scheme.surface,
          foregroundColor: scheme.onSurface,
          surfaceTintColor: Colors.transparent,
          elevation: 0,
          iconTheme: IconThemeData(color: scheme.onSurface),
          bottom: PreferredSize(
            preferredSize: const Size.fromHeight(1),
            child: Container(
              height: 1,
              color: scheme.outlineVariant.withValues(alpha: 0.4),
            ),
          ),
          actions: [
            IconButton(
              tooltip: AppStrings.t('تحديث', 'Refresh', 'Actualiser'),
              onPressed: _loading ? null : _loadDetails,
              icon: const Icon(Icons.refresh_rounded),
            ),
          ],
        ),
        body: _loading && _request.media.isEmpty
            ? const AppLoader()
            : RefreshIndicator(
                onRefresh: _loadDetails,
                child: ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(14, 14, 14, 30),
                  children: [
                    _heroCard(context),
                    const SizedBox(height: _gap),
                    if (_canCancel || _canDelete) _actionsBar(context),
                    if (_canCancel || _canDelete) const SizedBox(height: _gap),
                    _deviceCard(context),
                    const SizedBox(height: _gap),
                    _issueCard(context),
                    if (_request.media.isNotEmpty) ...[
                      const SizedBox(height: _gap),
                      _mediaCard(context),
                    ],
                    const SizedBox(height: _gap),
                    _timelineCard(context),
                    if ((_request.notes ?? '').trim().isNotEmpty) ...[
                      const SizedBox(height: _gap),
                      _adminNotesCard(context),
                    ],
                  ],
                ),
              ),
      ),
    );
  }

  // ============================================================
  // Card Wrapper
  // ============================================================
  Widget _card(BuildContext context, {required Widget child}) {
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: isDark
            ? scheme.surfaceContainerHighest.withValues(alpha: 0.35)
            : scheme.surfaceContainerHighest.withValues(alpha: 0.45),
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(
          color: scheme.outlineVariant.withValues(alpha: isDark ? 0.30 : 0.55),
        ),
        boxShadow: isDark ? null : AppShadows.soft,
      ),
      child: child,
    );
  }

  // ============================================================
  // Section Title
  // ============================================================
  Widget _sectionTitle(BuildContext context, IconData icon, String title) {
    final scheme = Theme.of(context).colorScheme;
    final typeColor = _repairColor(context);

    return Row(
      children: [
        Container(
          width: 4,
          height: 18,
          decoration: BoxDecoration(
            color: typeColor,
            borderRadius: BorderRadius.circular(2),
          ),
        ),
        const SizedBox(width: 8),
        Icon(icon, size: 15, color: typeColor),
        const SizedBox(width: 5),
        Expanded(
          child: LText(
            title,
            style: TextStyle(
              fontWeight: FontWeight.w900,
              fontSize: 14.5,
              color: scheme.onSurface,
            ),
          ),
        ),
      ],
    );
  }

  // ============================================================
  // Hero Card
  // ============================================================
  Widget _heroCard(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final color = _statusColor(context);
    final priorityColor = _priorityColor(context);
    final isCancelled = _request.status == 'cancelled';

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: AlignmentDirectional.topStart,
          end: AlignmentDirectional.bottomEnd,
          colors: isDark
              ? [
                  color.withValues(alpha: 0.18),
                  scheme.surfaceContainerHighest.withValues(alpha: 0.55),
                ]
              : [
                  color.withValues(alpha: 0.12),
                  scheme.surfaceContainerHighest.withValues(alpha: 0.65),
                ],
        ),
        borderRadius: BorderRadius.circular(AppRadius.xl),
        border: Border.all(
          color: color.withValues(alpha: isDark ? 0.40 : 0.28),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // ─── Row 1: Icon + Status + Cancel Badge ───
          Row(
            children: [
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: isDark ? 0.20 : 0.15),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Icon(_statusIcon(), color: color, size: 26),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    LText(
                      _statusLabel(),
                      style: TextStyle(
                        color: color,
                        fontWeight: FontWeight.w900,
                        fontSize: 17,
                      ),
                    ),
                    const SizedBox(height: 4),
                    LText(
                      AppStrings.t(
                        'طلب صيانة',
                        'Repair request',
                        'Demande de réparation',
                      ),
                      style: TextStyle(
                        color: scheme.onSurfaceVariant,
                        fontWeight: FontWeight.w700,
                        fontSize: 11.5,
                      ),
                    ),
                  ],
                ),
              ),
              if (isCancelled)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.cancelled.withValues(
                      alpha: isDark ? 0.20 : 0.12,
                    ),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: LText(
                    AppStrings.orderStatusCancelled,
                    style: const TextStyle(
                      color: AppColors.cancelled,
                      fontWeight: FontWeight.w800,
                      fontSize: 11,
                    ),
                  ),
                ),
            ],
          ),

          const SizedBox(height: 14),

          Divider(
            height: 1,
            color: scheme.outlineVariant.withValues(alpha: 0.5),
          ),

          const SizedBox(height: 12),

          // ─── Row 2: Order Reference ───
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: scheme.surface.withValues(alpha: isDark ? 0.30 : 0.65),
              borderRadius: BorderRadius.circular(AppRadius.md),
              border: Border.all(
                color: color.withValues(alpha: isDark ? 0.35 : 0.22),
              ),
            ),
            child: Row(
              children: [
                Icon(Icons.qr_code_rounded, size: 16, color: color),
                const SizedBox(width: 8),
                LText(
                  AppStrings.t('رقم الطلب', 'Order ref', 'Réf.'),
                  style: TextStyle(
                    color: scheme.onSurfaceVariant,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Directionality(
                    textDirection: TextDirection.ltr,
                    child: Text(
                      _request.displayReference,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.end,
                      style: TextStyle(
                        color: color,
                        fontSize: 13,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 1.0,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 4),
                Material(
                  color: Colors.transparent,
                  child: InkWell(
                    borderRadius: BorderRadius.circular(8),
                    onTap: _copyReference,
                    child: Padding(
                      padding: const EdgeInsets.all(4),
                      child: Icon(Icons.copy_rounded, size: 14, color: color),
                    ),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 12),

          // ─── Row 3: Date + Priority (مترجمة) ───
          Row(
            children: [
              Icon(
                Icons.calendar_today_rounded,
                size: 13,
                color: scheme.onSurfaceVariant,
              ),
              const SizedBox(width: 5),
              Expanded(
                child: Text(
                  _formatDateTime(_request.createdAt),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: scheme.onSurfaceVariant,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: priorityColor.withValues(alpha: isDark ? 0.20 : 0.12),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      AppStrings.repairPriorityIcon(_request.priorityKey),
                      size: 11,
                      color: priorityColor,
                    ),
                    const SizedBox(width: 3),
                    LText(
                      AppStrings.repairPriority(_request.priorityKey),
                      style: TextStyle(
                        color: priorityColor,
                        fontWeight: FontWeight.w700,
                        fontSize: 10.5,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ============================================================
  // Actions Bar
  // ============================================================
  Widget _actionsBar(BuildContext context) {
    return Row(
      children: [
        if (_canCancel)
          Expanded(
            child: OutlinedButton.icon(
              onPressed: _cancelling ? null : _cancel,
              icon: _cancelling
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: AppColors.warning,
                      ),
                    )
                  : const Icon(Icons.cancel_outlined, size: 18),
              label: LText(
                AppStrings.t('إلغاء الطلب', 'Cancel request', 'Annuler'),
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.warning,
                side: const BorderSide(color: AppColors.warning, width: 1.4),
                minimumSize: const Size.fromHeight(48),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppRadius.md),
                ),
              ),
            ),
          ),
        if (_canCancel && _canDelete) const SizedBox(width: 10),
        if (_canDelete)
          Expanded(
            child: OutlinedButton.icon(
              onPressed: _deleting ? null : _delete,
              icon: _deleting
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: AppColors.error,
                      ),
                    )
                  : const Icon(Icons.delete_outline_rounded, size: 18),
              label: LText(
                AppStrings.t('حذف', 'Delete', 'Supprimer'),
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.error,
                side: const BorderSide(color: AppColors.error, width: 1.4),
                minimumSize: const Size.fromHeight(48),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppRadius.md),
                ),
              ),
            ),
          ),
      ],
    );
  }

  // ============================================================
  // Device Card
  // ============================================================
  Widget _deviceCard(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final typeColor = _repairColor(context);

    return _card(
      context,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _sectionTitle(
            context,
            Icons.phone_android_rounded,
            AppStrings.t('الجهاز', 'Device', 'Appareil'),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Container(
                width: 54,
                height: 54,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: typeColor.withValues(alpha: isDark ? 0.18 : 0.10),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Text(
                  _request.deviceIcon,
                  style: const TextStyle(fontSize: 26),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      _request.deviceType,
                      style: TextStyle(
                        color: scheme.onSurface,
                        fontWeight: FontWeight.w800,
                        fontSize: 15,
                      ),
                    ),
                    if (_request.deviceModel.trim().isNotEmpty) ...[
                      const SizedBox(height: 3),
                      Text(
                        _request.deviceModel,
                        style: TextStyle(
                          color: scheme.onSurfaceVariant,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
          if (_service != null) ...[
            const SizedBox(height: 14),
            Divider(
              height: 1,
              color: scheme.outlineVariant.withValues(alpha: 0.5),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: typeColor.withValues(alpha: isDark ? 0.18 : 0.10),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    _service!.icon,
                    style: const TextStyle(fontSize: 20),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      LText(
                        AppStrings.t('الخدمة', 'Service', 'Service'),
                        style: TextStyle(
                          color: scheme.onSurfaceVariant,
                          fontSize: 10.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        _service!.name,
                        style: TextStyle(
                          color: scheme.onSurface,
                          fontSize: 13.5,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  // ============================================================
  // Issue Card
  // ============================================================
  Widget _issueCard(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final hasExtra = (_request.extraDetails ?? '').trim().isNotEmpty;
    final infoColor = isDark ? const Color(0xFF64B5F6) : AppColors.info;

    return _card(
      context,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _sectionTitle(
            context,
            Icons.description_outlined,
            AppStrings.t(
              'وصف المشكلة',
              'Issue description',
              'Description du problème',
            ),
          ),
          const SizedBox(height: 10),
          Text(
            _request.issueDescription,
            style: TextStyle(
              color: scheme.onSurface,
              fontSize: 13.5,
              height: 1.6,
              fontWeight: FontWeight.w500,
            ),
          ),
          if (hasExtra) ...[
            const SizedBox(height: 14),
            Divider(
              height: 1,
              color: scheme.outlineVariant.withValues(alpha: 0.5),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Container(
                  width: 4,
                  height: 14,
                  decoration: BoxDecoration(
                    color: infoColor,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                const SizedBox(width: 6),
                Icon(Icons.info_outline_rounded, size: 13, color: infoColor),
                const SizedBox(width: 5),
                LText(
                  AppStrings.t(
                    'تفاصيل إضافية',
                    'Additional details',
                    'Détails supplémentaires',
                  ),
                  style: TextStyle(
                    color: infoColor,
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              _request.extraDetails!,
              style: TextStyle(
                color: scheme.onSurfaceVariant,
                fontSize: 13,
                height: 1.5,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ],
      ),
    );
  }

  // ============================================================
  // Media Card
  // ============================================================
  Widget _mediaCard(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final media = _request.media;

    final images = media.where((m) => m.isImage).toList();
    final videos = media.where((m) => m.isVideo).toList();
    final audios = media.where((m) => m.isAudio).toList();
    final files = media.where((m) => m.isFile).toList();

    final typeColor = _repairColor(context);

    return _card(
      context,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 4,
                height: 18,
                decoration: BoxDecoration(
                  color: typeColor,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(width: 8),
              Icon(Icons.attach_file_rounded, size: 15, color: typeColor),
              const SizedBox(width: 5),
              Expanded(
                child: LText(
                  AppStrings.t('المرفقات', 'Attachments', 'Pièces jointes'),
                  style: TextStyle(
                    fontWeight: FontWeight.w900,
                    fontSize: 14.5,
                    color: scheme.onSurface,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: typeColor.withValues(alpha: isDark ? 0.18 : 0.12),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  '${media.length}',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    color: typeColor,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          if (images.isNotEmpty) ...[
            _mediaGroupLabel(
              context,
              AppStrings.t('صور', 'Images', 'Images'),
              images.length,
              isDark ? const Color(0xFFFF8A8A) : AppColors.store,
              Icons.image_rounded,
            ),
            const SizedBox(height: 8),
            _imagesGrid(context, images),
            const SizedBox(height: 14),
          ],

          if (videos.isNotEmpty) ...[
            _mediaGroupLabel(
              context,
              AppStrings.t('فيديو', 'Videos', 'Vidéos'),
              videos.length,
              isDark ? const Color(0xFFEF9A9A) : AppColors.error,
              Icons.videocam_rounded,
            ),
            const SizedBox(height: 8),
            ...videos.map((v) => _videoTile(context, v)),
            const SizedBox(height: 14),
          ],

          if (audios.isNotEmpty) ...[
            _mediaGroupLabel(
              context,
              AppStrings.t(
                'تسجيلات صوتية',
                'Audio recordings',
                'Enregistrements audio',
              ),
              audios.length,
              isDark ? const Color(0xFFFFB74D) : AppColors.warning,
              Icons.mic_rounded,
            ),
            const SizedBox(height: 8),
            ...audios.map((a) => _audioTile(context, a)),
            const SizedBox(height: 14),
          ],

          if (files.isNotEmpty) ...[
            _mediaGroupLabel(
              context,
              AppStrings.t('ملفات', 'Files', 'Fichiers'),
              files.length,
              isDark ? const Color(0xFF64B5F6) : AppColors.info,
              Icons.description_rounded,
            ),
            const SizedBox(height: 8),
            ...files.map((f) => _fileTile(context, f)),
          ],
        ],
      ),
    );
  }

  Widget _mediaGroupLabel(
    BuildContext context,
    String label,
    int count,
    Color color,
    IconData icon,
  ) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Row(
      children: [
        Icon(icon, size: 14, color: color),
        const SizedBox(width: 5),
        LText(
          label,
          style: TextStyle(
            color: color,
            fontSize: 12,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(width: 6),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
          decoration: BoxDecoration(
            color: color.withValues(alpha: isDark ? 0.20 : 0.12),
            borderRadius: BorderRadius.circular(999),
          ),
          child: Text(
            '$count',
            style: TextStyle(
              color: color,
              fontSize: 10,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
      ],
    );
  }

  Widget _imagesGrid(BuildContext context, List<RepairMediaModel> images) {
    final count = images.length;

    if (count == 1) {
      return _imageTile(context, images.first, height: 180);
    }

    if (count <= 3) {
      return SizedBox(
        height: 120,
        child: Row(
          children: List.generate(count, (i) {
            return Expanded(
              child: Padding(
                padding: EdgeInsetsDirectional.only(
                  end: i == count - 1 ? 0 : 6,
                ),
                child: _imageTile(context, images[i], height: 120),
              ),
            );
          }),
        ),
      );
    }

    return GridView.count(
      crossAxisCount: 3,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      mainAxisSpacing: 6,
      crossAxisSpacing: 6,
      childAspectRatio: 1.0,
      children: images
          .take(9)
          .map((m) => _imageTile(context, m, height: 100))
          .toList(),
    );
  }

  Widget _imageTile(
    BuildContext context,
    RepairMediaModel m, {
    double height = 100,
  }) {
    final scheme = Theme.of(context).colorScheme;
    final isDownloading = _downloadingIds.contains(m.id);

    return GestureDetector(
      onTap: () => _openMediaViewer(
        context,
        allMedia: _request.media,
        initialIndex: _request.media.indexOf(m),
      ),
      onLongPress: () => _downloadMedia(m),
      child: Stack(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(AppRadius.md),
            child: SizedBox(
              height: height,
              width: double.infinity,
              child: CachedNetworkImage(
                imageUrl: m.fileUrl,
                fit: BoxFit.cover,
                placeholder: (_, __) => Container(
                  color: scheme.surfaceContainerHighest,
                  child: const Center(
                    child: SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                  ),
                ),
                errorWidget: (_, __, ___) => Container(
                  color: scheme.surfaceContainerHighest,
                  alignment: Alignment.center,
                  child: Icon(
                    Icons.broken_image_rounded,
                    color: scheme.onSurfaceVariant,
                    size: 28,
                  ),
                ),
              ),
            ),
          ),
          // ✅ v2.2 — زر تنزيل على الصورة
          Positioned(
            top: 6,
            right: 6,
            child: Material(
              color: Colors.black.withValues(alpha: 0.55),
              borderRadius: BorderRadius.circular(999),
              child: InkWell(
                borderRadius: BorderRadius.circular(999),
                onTap: isDownloading ? null : () => _downloadMedia(m),
                child: Padding(
                  padding: const EdgeInsets.all(6),
                  child: isDownloading
                      ? const SizedBox(
                          width: 14,
                          height: 14,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(
                          Icons.download_rounded,
                          color: Colors.white,
                          size: 16,
                        ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _videoTile(BuildContext context, RepairMediaModel m) {
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final thumb = m.thumbnailUrl;
    final typeColor = isDark ? const Color(0xFFEF9A9A) : AppColors.error;
    final isDownloading = _downloadingIds.contains(m.id);

    return Container(
      margin: const EdgeInsets.only(bottom: 6),
      decoration: BoxDecoration(
        color: scheme.surface.withValues(alpha: isDark ? 0.30 : 0.60),
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(
          color: scheme.outlineVariant.withValues(alpha: isDark ? 0.30 : 0.55),
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () => _openMediaViewer(
            context,
            allMedia: _request.media,
            initialIndex: _request.media.indexOf(m),
          ),
          child: Padding(
            padding: const EdgeInsets.all(8),
            child: Row(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(AppRadius.sm),
                  child: SizedBox(
                    width: 80,
                    height: 60,
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        if (thumb != null && thumb.isNotEmpty)
                          CachedNetworkImage(
                            imageUrl: thumb,
                            fit: BoxFit.cover,
                            placeholder: (_, __) =>
                                Container(color: Colors.black87),
                            errorWidget: (_, __, ___) =>
                                Container(color: Colors.black87),
                          )
                        else
                          Container(color: Colors.black87),
                        const Center(
                          child: Icon(
                            Icons.play_circle_fill_rounded,
                            color: Colors.white,
                            size: 28,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      LText(
                        AppStrings.t('فيديو', 'Video', 'Vidéo'),
                        style: TextStyle(
                          color: scheme.onSurface,
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        m.sizeLabel,
                        style: TextStyle(
                          color: scheme.onSurfaceVariant,
                          fontSize: 10.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: AppStrings.t('تنزيل', 'Download', 'Télécharger'),
                  onPressed: isDownloading ? null : () => _downloadMedia(m),
                  icon: isDownloading
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : Icon(
                          Icons.download_rounded,
                          color: typeColor,
                          size: 22,
                        ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _audioTile(BuildContext context, RepairMediaModel m) {
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final typeColor = isDark ? const Color(0xFFFFB74D) : AppColors.warning;
    final isDownloading = _downloadingIds.contains(m.id);

    return Container(
      margin: const EdgeInsets.only(bottom: 6),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: scheme.surface.withValues(alpha: isDark ? 0.30 : 0.60),
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(
          color: scheme.outlineVariant.withValues(alpha: isDark ? 0.30 : 0.55),
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: typeColor.withValues(alpha: isDark ? 0.20 : 0.12),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(Icons.audiotrack_rounded, color: typeColor, size: 22),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  m.originalFilename ??
                      AppStrings.t(
                        'تسجيل صوتي',
                        'Audio recording',
                        'Enregistrement audio',
                      ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: scheme.onSurface,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  m.sizeLabel,
                  style: TextStyle(
                    color: scheme.onSurfaceVariant,
                    fontSize: 10.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: AppStrings.t('تشغيل', 'Play', 'Lire'),
            onPressed: () => _openMediaViewer(
              context,
              allMedia: _request.media,
              initialIndex: _request.media.indexOf(m),
            ),
            icon: Icon(Icons.play_circle_rounded, color: typeColor, size: 26),
          ),
          IconButton(
            tooltip: AppStrings.t('تنزيل', 'Download', 'Télécharger'),
            onPressed: isDownloading ? null : () => _downloadMedia(m),
            icon: isDownloading
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : Icon(Icons.download_rounded, color: typeColor, size: 22),
          ),
        ],
      ),
    );
  }

  Widget _fileTile(BuildContext context, RepairMediaModel m) {
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final typeColor = isDark ? const Color(0xFF64B5F6) : AppColors.info;
    final isDownloading = _downloadingIds.contains(m.id);

    return Container(
      margin: const EdgeInsets.only(bottom: 6),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: scheme.surface.withValues(alpha: isDark ? 0.30 : 0.60),
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(
          color: scheme.outlineVariant.withValues(alpha: isDark ? 0.30 : 0.55),
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: typeColor.withValues(alpha: isDark ? 0.20 : 0.12),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(Icons.description_rounded, color: typeColor, size: 22),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  m.originalFilename ?? AppStrings.t('ملف', 'File', 'Fichier'),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: scheme.onSurface,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  m.sizeLabel,
                  style: TextStyle(
                    color: scheme.onSurfaceVariant,
                    fontSize: 10.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: AppStrings.t('فتح', 'Open', 'Ouvrir'),
            onPressed: () => _openMediaViewer(
              context,
              allMedia: _request.media,
              initialIndex: _request.media.indexOf(m),
            ),
            icon: Icon(Icons.open_in_new_rounded, color: typeColor, size: 22),
          ),
          IconButton(
            tooltip: AppStrings.t('تنزيل', 'Download', 'Télécharger'),
            onPressed: isDownloading ? null : () => _downloadMedia(m),
            icon: isDownloading
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : Icon(Icons.download_rounded, color: typeColor, size: 22),
          ),
        ],
      ),
    );
  }

  void _openMediaViewer(
    BuildContext context, {
    required List<RepairMediaModel> allMedia,
    required int initialIndex,
  }) {
    final items = allMedia
        .map(
          (m) => {
            'file_url': m.fileUrl,
            'media_type': m.mediaType,
            'thumbnail_url': m.thumbnailUrl,
            'original_filename': m.originalFilename,
            'file_size': m.fileSize,
          },
        )
        .toList();

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => RepairMediaViewerV2(
          items: items,
          initialIndex: initialIndex < 0 ? 0 : initialIndex,
          title: _request.displayReference,
        ),
      ),
    );
  }

  // ============================================================
  // Timeline Card
  // ============================================================
  Widget _timelineCard(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    const steps = [
      {'key': 'pending', 'icon': Icons.schedule_rounded},
      {'key': 'in_progress', 'icon': Icons.build_circle_rounded},
      {'key': 'completed', 'icon': Icons.check_circle_rounded},
    ];

    final currentIndex = steps.indexWhere((s) => s['key'] == _request.status);

    final isCancelled = _request.status == 'cancelled';

    return _card(
      context,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _sectionTitle(
            context,
            Icons.timeline_rounded,
            AppStrings.t(
              'مراحل الطلب',
              'Request stages',
              'Étapes de la demande',
            ),
          ),
          const SizedBox(height: 14),

          if (isCancelled)
            _cancelledStep(context)
          else
            ...List.generate(steps.length, (i) {
              final step = steps[i];
              final isDone = i < currentIndex;
              final isActive = i == currentIndex;
              final isPending = i > currentIndex;

              final color = isDone
                  ? (isDark ? const Color(0xFF81C784) : AppColors.success)
                  : isActive
                  ? _repairColor(context)
                  : scheme.outlineVariant;

              return _timelineRow(
                context,
                label: AppStrings.orderStatus(step['key'] as String),
                icon: step['icon'] as IconData,
                color: color,
                isDone: isDone,
                isActive: isActive,
                isPending: isPending,
                isLast: i == steps.length - 1,
              );
            }),
        ],
      ),
    );
  }

  Widget _timelineRow(
    BuildContext context, {
    required String label,
    required IconData icon,
    required Color color,
    required bool isDone,
    required bool isActive,
    required bool isPending,
    required bool isLast,
  }) {
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Column(
            children: [
              Container(
                width: 34,
                height: 34,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: isPending
                      ? scheme.surfaceContainerHighest
                      : color.withValues(alpha: isDark ? 0.20 : 0.15),
                  shape: BoxShape.circle,
                  border: Border.all(color: color, width: isActive ? 2.5 : 1.5),
                ),
                child: isDone
                    ? Icon(Icons.check_rounded, color: color, size: 18)
                    : Icon(icon, color: color, size: 16),
              ),
              if (!isLast)
                Expanded(
                  child: Container(
                    width: 2,
                    margin: const EdgeInsets.symmetric(vertical: 3),
                    decoration: BoxDecoration(
                      color: isDone
                          ? (isDark
                                ? const Color(0xFF81C784)
                                : AppColors.success)
                          : scheme.outlineVariant,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(top: 8, bottom: isLast ? 0 : 22),
              child: Row(
                children: [
                  Expanded(
                    child: LText(
                      label,
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: isActive
                            ? FontWeight.w800
                            : FontWeight.w700,
                        color: isPending
                            ? scheme.onSurfaceVariant
                            : scheme.onSurface,
                      ),
                    ),
                  ),
                  if (isActive) ...[
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: color.withValues(alpha: isDark ? 0.20 : 0.15),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: LText(
                        AppStrings.t('الآن', 'Now', 'Maintenant'),
                        style: TextStyle(
                          fontSize: 9.5,
                          fontWeight: FontWeight.w900,
                          color: color,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _cancelledStep(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.cancelled.withValues(alpha: isDark ? 0.14 : 0.08),
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(
          color: AppColors.cancelled.withValues(alpha: isDark ? 0.35 : 0.25),
        ),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.cancel_rounded,
            color: AppColors.cancelled,
            size: 26,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: LText(
              AppStrings.t(
                'تم إلغاء هذا الطلب',
                'This request was cancelled',
                'Cette demande a été annulée',
              ),
              style: const TextStyle(
                color: AppColors.cancelled,
                fontWeight: FontWeight.w800,
                fontSize: 13.5,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // Admin Notes Card
  // ============================================================
  Widget _adminNotesCard(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final typeColor = isDark ? const Color(0xFF64B5F6) : AppColors.info;

    return _card(
      context,
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: typeColor.withValues(alpha: isDark ? 0.12 : 0.06),
          borderRadius: BorderRadius.circular(AppRadius.md),
          border: Border.all(
            color: typeColor.withValues(alpha: isDark ? 0.30 : 0.20),
          ),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 40,
              height: 40,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: typeColor.withValues(alpha: isDark ? 0.22 : 0.15),
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.support_agent_rounded,
                color: typeColor,
                size: 22,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  LText(
                    AppStrings.t(
                      'ملاحظات الإدارة',
                      'Admin notes',
                      'Notes de l’administration',
                    ),
                    style: TextStyle(
                      color: scheme.onSurface,
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    _request.notes!,
                    style: TextStyle(
                      color: scheme.onSurface,
                      fontSize: 12.5,
                      height: 1.55,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
