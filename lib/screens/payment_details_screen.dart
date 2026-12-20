// lib/screens/payment_details_screen.dart

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

import '../core/app_locale.dart';
import '../core/app_strings.dart';
import '../core/attachment_downloader.dart';
import '../core/localized_text.dart';
import '../models/payment_request_model.dart';
import '../theme/app_colors.dart';
import '../theme/app_radius.dart';
import '../theme/app_shadows.dart';
import '../widgets/payment/qr_viewer_screen.dart';

import 'package:test_flutter/widgets/common/safe_row.dart';
class PaymentDetailsScreen extends StatelessWidget {
  final PaymentRequestModel request;

  const PaymentDetailsScreen({super.key, required this.request});

  // ============================================================
  // Helpers
  // ============================================================

  /// ✅ v2.1 — ترجمة الحالة
  String _statusLabel() => AppStrings.paymentStatus(request.statusKey);

  /// ✅ v2.1 — ترجمة الغرض (تجاهل الحقل القادم من السيرفر)
  String _purposeLabel() => AppStrings.paymentPurpose(request.purpose);

  /// ✅ v2.1 — ترجمة طريقة الدفع
  String _methodLabel() => AppStrings.paymentMethod(request.paymentMethod);

  Color _statusColor(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    switch (request.status) {
      case 'pending':
        return isDark ? const Color(0xFFFFB74D) : AppColors.warning;
      case 'confirmed':
        return isDark ? const Color(0xFF81C784) : AppColors.success;
      case 'failed':
        return isDark ? const Color(0xFFEF9A9A) : AppColors.error;
      case 'cancelled':
        return isDark ? const Color(0xFFB0BEC5) : AppColors.textHint;
      default:
        return Theme.of(context).colorScheme.onSurfaceVariant;
    }
  }

  Color _statusBgColor(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    switch (request.status) {
      case 'pending':
        return isDark ? const Color(0xFF3E2A0F) : const Color(0xFFFFF3E0);
      case 'confirmed':
        return isDark ? const Color(0xFF1B3320) : const Color(0xFFE8F5E9);
      case 'failed':
        return isDark ? const Color(0xFF3E1F1F) : const Color(0xFFFFEBEE);
      case 'cancelled':
        return isDark ? const Color(0xFF2A3138) : const Color(0xFFECEFF1);
      default:
        return Theme.of(context).colorScheme.surfaceContainerHighest;
    }
  }

  IconData get _statusIcon {
    switch (request.status) {
      case 'pending':
        return Icons.schedule_rounded;
      case 'confirmed':
        return Icons.check_circle_rounded;
      case 'failed':
        return Icons.cancel_rounded;
      case 'cancelled':
        return Icons.block_rounded;
      default:
        return Icons.info_outline_rounded;
    }
  }

  // ============================================================
  // Actions
  // ============================================================
  Future<void> _openReceipt(BuildContext context) async {
    if (!request.hasReceipt) return;

    if (request.isReceiptPdf) {
      final uri = Uri.parse(request.receiptUrl!);
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
      }
    } else {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => QrViewerScreen(
            imageUrl: request.receiptUrl!,
            title: request.orderCode.isEmpty
                ? AppStrings.t(
                    'دليل التحويل',
                    'Transfer proof',
                    'Justificatif du transfert',
                  )
                : request.orderCode,
          ),
        ),
      );
    }
  }

  /// ✅ v2.1 — تنزيل المرفق وحفظه حسب نوعه
  Future<void> _downloadReceipt(BuildContext context) async {
    if (!request.hasReceipt) return;

    // حدّد النوع
    final type = request.isReceiptImage ? 'image' : 'file';

    // عرض مؤشر تحميل
    _showLoadingDialog(context);

    final res = await AttachmentDownloader.save(
      url: request.receiptUrl!,
      type: type,
      filename: request.isReceiptImage
          ? null // سيُولَّد من URL
          : 'proof_${request.orderCode.isNotEmpty ? request.orderCode : request.id}.pdf',
    );

    if (!context.mounted) return;
    Navigator.pop(context); // إغلاق المؤشر

    _showSnack(context, res['message']?.toString() ?? '');
  }

  void _showLoadingDialog(BuildContext context) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => const Center(child: CircularProgressIndicator()),
    );
  }

  void _showSnack(BuildContext context, String msg) {
    if (msg.isEmpty) return;
    final scheme = Theme.of(context).colorScheme;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        behavior: SnackBarBehavior.floating,
        backgroundColor: scheme.surfaceContainerHighest,
        duration: const Duration(seconds: 3),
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
        appBar: _buildAppBar(context, scheme),
        body: SafeArea(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(14, 14, 14, 30),
            children: [
              _statusBanner(context),
              const SizedBox(height: 14),
              _amountCard(context),
              const SizedBox(height: 14),
              if (request.orderCode.isNotEmpty) ...[
                _orderCodeCard(context),
                const SizedBox(height: 14),
              ],
              _sectionTitle(
                context,
                Icons.credit_card_rounded,
                AppStrings.t(
                  'طريقة الدفع',
                  'Payment method',
                  'Mode de paiement',
                ),
              ),
              const SizedBox(height: 8),
              _methodCard(context),
              const SizedBox(height: 14),
              if (request.reference.isNotEmpty) ...[
                _sectionTitle(
                  context,
                  Icons.description_rounded,
                  AppStrings.t(
                    'تفاصيل العملية',
                    'Transaction details',
                    'Détails de la transaction',
                  ),
                ),
                const SizedBox(height: 8),
                _referenceCard(context),
                const SizedBox(height: 14),
              ],
              if (request.hasReceipt) ...[
                _sectionTitle(
                  context,
                  Icons.receipt_long_rounded,
                  AppStrings.t(
                    'الدليل المرفق',
                    'Attached proof',
                    'Justificatif joint',
                  ),
                ),
                const SizedBox(height: 8),
                _receiptCard(context),
                const SizedBox(height: 14),
              ],
              if (request.notes != null &&
                  request.notes!.trim().isNotEmpty) ...[
                _sectionTitle(
                  context,
                  Icons.edit_note_rounded,
                  AppStrings.t('ملاحظاتك', 'Your notes', 'Vos remarques'),
                ),
                const SizedBox(height: 8),
                _textCard(context, request.notes!),
                const SizedBox(height: 14),
              ],
              if (request.adminNotes != null &&
                  request.adminNotes!.trim().isNotEmpty) ...[
                _sectionTitle(
                  context,
                  Icons.support_agent_rounded,
                  AppStrings.t(
                    'رد الإدارة',
                    'Admin reply',
                    'Réponse de l’administration',
                  ),
                ),
                const SizedBox(height: 8),
                _adminReplyCard(context),
                const SizedBox(height: 14),
              ],
              _sectionTitle(
                context,
                Icons.access_time_rounded,
                AppStrings.t('التوقيت', 'Timing', 'Horodatage'),
              ),
              const SizedBox(height: 8),
              _timestampsCard(context),
            ],
          ),
        ),
      ),
    );
  }

  PreferredSizeWidget _buildAppBar(BuildContext context, ColorScheme scheme) {
    return AppBar(
      leading: const BackButton(),
      title: LText(
        AppStrings.t(
          'تفاصيل طلب الدفع',
          'Payment details',
          'Détails du paiement',
        ),
        style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 16),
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
    );
  }

  // ============================================================
  // Status Banner — مع ترجمة الحالة
  // ============================================================
  Widget _statusBanner(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final color = _statusColor(context);
    final bgColor = _statusBgColor(context);
    final scheme = Theme.of(context).colorScheme;

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(AppRadius.xl),
        border: Border.all(
          color: color.withValues(alpha: isDark ? 0.50 : 0.30),
          width: 1.5,
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 56,
            height: 56,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: color.withValues(alpha: isDark ? 0.20 : 0.15),
              shape: BoxShape.circle,
            ),
            child: Icon(_statusIcon, color: color, size: 30),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                LText(
                  _statusLabel(),
                  style: TextStyle(
                    color: color,
                    fontSize: 19,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 4),
                LText(
                  AppStrings.t(
                    'طلب دفع إلكتروني',
                    'Electronic payment request',
                    'Demande de paiement électronique',
                  ),
                  style: TextStyle(
                    color: scheme.onSurfaceVariant,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // Amount Card — مع ترجمة الغرض
  // ============================================================
  Widget _amountCard(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: isDark
            ? scheme.surfaceContainerHighest.withValues(alpha: 0.35)
            : scheme.surface,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(
          color: scheme.outlineVariant.withValues(alpha: isDark ? 0.30 : 0.55),
        ),
        boxShadow: isDark ? null : AppShadows.soft,
      ),
      child: Column(
        children: [
          LText(
            AppStrings.t(
              'المبلغ المُحوَّل',
              'Transferred amount',
              'Montant transféré',
            ),
            style: TextStyle(
              color: scheme.onSurfaceVariant,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 8),
          Directionality(
            textDirection: TextDirection.ltr,
            child: SafeRow(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                Text(
                  request.amount.toStringAsFixed(0),
                  style: TextStyle(
                    fontSize: 42,
                    fontWeight: FontWeight.w900,
                    color: isDark ? const Color(0xFF81C784) : AppColors.success,
                    letterSpacing: -1,
                  ),
                ),
                const SizedBox(width: 6),
                Text(
                  'DA',
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    color: isDark ? const Color(0xFF81C784) : AppColors.success,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
            decoration: BoxDecoration(
              color: scheme.primary.withValues(alpha: isDark ? 0.18 : 0.10),
              borderRadius: BorderRadius.circular(999),
            ),
            child: LText(
              _purposeLabel(),
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w800,
                color: scheme.primary,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // Order Code Card
  // ============================================================
  Widget _orderCodeCard(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: scheme.primary.withValues(alpha: isDark ? 0.10 : 0.05),
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(
          color: scheme.primary.withValues(alpha: isDark ? 0.35 : 0.20),
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: scheme.primary.withValues(alpha: isDark ? 0.20 : 0.12),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(Icons.qr_code_rounded, color: scheme.primary, size: 22),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                LText(
                  AppStrings.t(
                    'رقم الطلب',
                    'Order reference',
                    'Référence de commande',
                  ),
                  style: TextStyle(
                    color: scheme.onSurfaceVariant,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 3),
                Directionality(
                  textDirection: TextDirection.ltr,
                  child: Text(
                    request.orderCode,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: scheme.primary,
                      fontSize: 15,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 1.2,
                    ),
                  ),
                ),
              ],
            ),
          ),
          Material(
            color: Colors.transparent,
            child: InkWell(
              borderRadius: BorderRadius.circular(10),
              onTap: () {
                Clipboard.setData(ClipboardData(text: request.orderCode));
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
              },
              child: Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: scheme.primary.withValues(alpha: isDark ? 0.20 : 0.12),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  Icons.copy_rounded,
                  size: 16,
                  color: scheme.primary,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // Section Title
  // ============================================================
  Widget _sectionTitle(BuildContext context, IconData icon, String title) {
    final scheme = Theme.of(context).colorScheme;
    return Row(
      children: [
        Container(
          width: 4,
          height: 16,
          decoration: BoxDecoration(
            color: scheme.primary,
            borderRadius: BorderRadius.circular(2),
          ),
        ),
        const SizedBox(width: 8),
        Icon(icon, size: 15, color: scheme.primary),
        const SizedBox(width: 6),
        LText(
          title,
          style: TextStyle(
            color: scheme.onSurface,
            fontSize: 14,
            fontWeight: FontWeight.w900,
          ),
        ),
      ],
    );
  }

  // ============================================================
  // Base Card Wrapper
  // ============================================================
  Widget _baseCard(BuildContext context, Widget child) {
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: isDark
            ? scheme.surfaceContainerHighest.withValues(alpha: 0.35)
            : scheme.surface,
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
  // Reference Card — مع ترجمة المفاتيح
  // ============================================================
  Widget _referenceCard(BuildContext context) {
    return _baseCard(
      context,
      Column(
        children: request.reference.entries
            .where((e) => !e.key.endsWith('_data'))
            .map((e) {
              final label = _humanizeKey(e.key);
              final value = _humanizeValue(e.value);
              if (value.isEmpty) return const SizedBox.shrink();
              return _refRow(context, label, value);
            })
            .toList(),
      ),
    );
  }

  Widget _refRow(
    BuildContext context,
    String label,
    String value, {
    bool isPrimary = false,
  }) {
    final scheme = Theme.of(context).colorScheme;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 110,
            child: Text(
              label,
              style: TextStyle(
                color: scheme.onSurfaceVariant,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Directionality(
              textDirection: isPrimary
                  ? TextDirection.ltr
                  : AppLocaleController.instance.direction,
              child: Text(
                value,
                textAlign: isPrimary
                    ? TextAlign.start
                    : (AppLocaleController.instance.isRtl
                          ? TextAlign.right
                          : TextAlign.left),
                style: TextStyle(
                  color: scheme.onSurface,
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  letterSpacing: isPrimary ? 0.6 : 0,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // Method Card — مع ترجمة الطريقة
  // ============================================================
  Widget _methodCard(BuildContext context) {
    return _baseCard(
      context,
      Column(
        children: [
          _refRow(
            context,
            AppStrings.t('الطريقة', 'Method', 'Méthode'),
            _methodLabel(),
          ),
          _refRow(
            context,
            AppStrings.t(
              'صاحب الحساب',
              'Account holder',
              'Titulaire du compte',
            ),
            request.paymentAccountHolder,
          ),
          _refRow(
            context,
            AppStrings.t('رقم الحساب', 'Account number', 'Numéro de compte'),
            request.paymentAccountNumber,
            isPrimary: true,
          ),
        ],
      ),
    );
  }

  // ============================================================
  // Receipt Card — مع أزرار فتح + تنزيل
  // ============================================================
  Widget _receiptCard(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: isDark
            ? scheme.surfaceContainerHighest.withValues(alpha: 0.35)
            : scheme.surface,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(
          color: scheme.outlineVariant.withValues(alpha: isDark ? 0.30 : 0.55),
        ),
        boxShadow: isDark ? null : AppShadows.soft,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // ─── Preview + Info ───
          Row(
            children: [
              Container(
                width: 70,
                height: 70,
                decoration: BoxDecoration(
                  color: scheme.surfaceContainerHighest,
                  borderRadius: BorderRadius.circular(AppRadius.md),
                  border: Border.all(
                    color: scheme.outlineVariant.withValues(alpha: 0.5),
                  ),
                ),
                clipBehavior: Clip.antiAlias,
                child: request.isReceiptImage
                    ? CachedNetworkImage(
                        imageUrl: request.receiptUrl!,
                        fit: BoxFit.cover,
                        placeholder: (_, __) => Center(
                          child: SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          ),
                        ),
                        errorWidget: (_, __, ___) => Icon(
                          Icons.broken_image_rounded,
                          color: scheme.onSurfaceVariant,
                          size: 32,
                        ),
                      )
                    : Icon(
                        Icons.picture_as_pdf_rounded,
                        color: isDark
                            ? const Color(0xFFEF9A9A)
                            : AppColors.error,
                        size: 32,
                      ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    LText(
                      request.isReceiptImage
                          ? AppStrings.t(
                              'صورة الدليل',
                              'Image proof',
                              'Justificatif image',
                            )
                          : AppStrings.t('ملف PDF', 'PDF file', 'Fichier PDF'),
                      style: TextStyle(
                        color: scheme.onSurface,
                        fontSize: 13.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 4),
                    LText(
                      AppStrings.t(
                        'يمكنك عرضه أو حفظه على جهازك',
                        'You can view or save it on your device',
                        'Vous pouvez le consulter ou l’enregistrer',
                      ),
                      style: TextStyle(
                        color: scheme.onSurfaceVariant,
                        fontSize: 11,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),

          const SizedBox(height: 14),

          // ─── Action Buttons ───
          Row(
            children: [
              // زر الفتح
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => _openReceipt(context),
                  icon: Icon(
                    request.isReceiptImage
                        ? Icons.visibility_rounded
                        : Icons.open_in_new_rounded,
                    size: 18,
                  ),
                  label: LText(
                    request.isReceiptImage
                        ? AppStrings.t('عرض', 'View', 'Voir')
                        : AppStrings.t('فتح', 'Open', 'Ouvrir'),
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: scheme.primary,
                    side: BorderSide(
                      color: scheme.primary.withValues(alpha: 0.5),
                      width: 1.4,
                    ),
                    minimumSize: const Size.fromHeight(44),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(AppRadius.md),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              // زر التنزيل
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: () => _downloadReceipt(context),
                  icon: const Icon(Icons.download_rounded, size: 18),
                  label: LText(
                    AppStrings.t('تنزيل', 'Download', 'Télécharger'),
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: scheme.primary,
                    foregroundColor: Colors.white,
                    minimumSize: const Size.fromHeight(44),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(AppRadius.md),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ============================================================
  // Text Card
  // ============================================================
  Widget _textCard(BuildContext context, String text) {
    final scheme = Theme.of(context).colorScheme;
    return _baseCard(
      context,
      Text(
        text,
        style: TextStyle(
          color: scheme.onSurface,
          fontSize: 13.5,
          height: 1.65,
          fontWeight: FontWeight.w500,
        ),
      ),
    );
  }

  // ============================================================
  // Admin Reply Card
  // ============================================================
  Widget _adminReplyCard(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final adminColor = isDark ? const Color(0xFF64B5F6) : AppColors.info;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: adminColor.withValues(alpha: isDark ? 0.12 : 0.07),
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(
          color: adminColor.withValues(alpha: isDark ? 0.35 : 0.25),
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
              color: adminColor.withValues(alpha: isDark ? 0.22 : 0.15),
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.admin_panel_settings_rounded,
              color: adminColor,
              size: 20,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                LText(
                  AppStrings.t(
                    'رد الإدارة',
                    'Admin reply',
                    'Réponse de l’administration',
                  ),
                  style: TextStyle(
                    color: adminColor,
                    fontSize: 13,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  request.adminNotes!,
                  style: TextStyle(
                    color: scheme.onSurface,
                    fontSize: 13,
                    height: 1.65,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // Timestamps Card
  // ============================================================
  Widget _timestampsCard(BuildContext context) {
    return _baseCard(
      context,
      Column(
        children: [
          _refRow(
            context,
            AppStrings.t('الإرسال', 'Submitted', 'Soumis'),
            _formatDateTime(request.createdAt),
          ),
          if (request.updatedAt != null)
            _refRow(
              context,
              AppStrings.t('آخر تحديث', 'Last update', 'Dernière mise à jour'),
              _formatDateTime(request.updatedAt!),
            ),
        ],
      ),
    );
  }

  // ============================================================
  // Helpers — ترجمة المفاتيح
  // ============================================================
  String _humanizeKey(String key) {
    switch (key) {
      case 'product_name':
        return AppStrings.t('المنتج', 'Product', 'Produit');
      case 'product_id':
        return AppStrings.t('معرف المنتج', 'Product ID', 'ID produit');
      case 'unit_price':
        return AppStrings.t('السعر', 'Price', 'Prix');
      case 'quantity':
        return AppStrings.t('الكمية', 'Quantity', 'Quantité');
      case 'store_name':
        return AppStrings.t('المتجر', 'Store', 'Boutique');
      case 'order_ref':
        return AppStrings.t('رقم الطلب', 'Order reference', 'Référence');
      case 'recipient_name':
        return AppStrings.t('المستلم', 'Recipient', 'Destinataire');
      case 'device_type':
        return AppStrings.t('الجهاز', 'Device', 'Appareil');
      case 'network':
        return AppStrings.t('الشبكة', 'Network', 'Réseau');
      case 'phone_number':
        return AppStrings.t('الهاتف', 'Phone', 'Téléphone');
      case 'operation_type':
        return AppStrings.t('العملية', 'Operation', 'Opération');
      case 'months':
        return AppStrings.t('الأشهر', 'Months', 'Mois');
      case 'installment_reason':
        return AppStrings.t('السبب', 'Reason', 'Raison');
      case 'wallet_note':
        return AppStrings.t('ملاحظة', 'Note', 'Remarque');
      case 'description':
        return AppStrings.t('الوصف', 'Description', 'Description');
      default:
        return key;
    }
  }

  String _humanizeValue(dynamic value) {
    if (value == null) return '';
    if (value is Map) return '';
    if (value is List) return value.join(', ');
    return value.toString();
  }

  String _formatDateTime(String raw) {
    if (raw.isEmpty) return '';
    try {
      final dt = DateTime.parse(raw.replaceFirst(' ', 'T'));
      return '${dt.day}/${dt.month}/${dt.year} '
          '${dt.hour.toString().padLeft(2, '0')}:'
          '${dt.minute.toString().padLeft(2, '0')}';
    } catch (_) {
      return raw;
    }
  }
}
