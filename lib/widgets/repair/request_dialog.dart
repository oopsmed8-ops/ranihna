// lib/widgets/repair/request_dialog.dart

import 'package:flutter/material.dart';
import '../../core/session_manager.dart';
import '../../core/upload_service_v2.dart';
import '../../models/pending_media_model.dart';
import '../../models/repair_limits_model.dart';
import '../../models/repair_service_model.dart';
import '../../services/repair_service.dart';
import '../../theme/app_radius.dart';
import '../../core/app_strings.dart';
import '../common/app_text_field.dart';
import '../social/upload_progress_dialog.dart';
import 'repair_media_picker.dart';

import 'package:test_flutter/widgets/common/safe_row.dart';
class RepairRequestDialog extends StatefulWidget {
  final List<RepairServiceModel> services;
  final int? initialServiceId;

  const RepairRequestDialog({
    super.key,
    required this.services,
    this.initialServiceId,
  });

  @override
  State<RepairRequestDialog> createState() => _RepairRequestDialogState();
}

class _RepairRequestDialogState extends State<RepairRequestDialog> {
  final _formKey = GlobalKey<FormState>();
  final _deviceTypeCtrl = TextEditingController();
  final _deviceModelCtrl = TextEditingController();
  final _extraDetailsCtrl = TextEditingController();
  final _issueCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();

  int? _selectedServiceId;
  RepairLimits _limits = RepairLimits.defaults;
  List<PendingMedia> _media = [];

  bool _loading = true;
  bool _submitting = false;
  String? _userName;
  int? _userId;

  // ============================================================
  ColorScheme get _cs => Theme.of(context).colorScheme;
  bool get _isDark => Theme.of(context).brightness == Brightness.dark;
  Color get _repairColor =>
      _isDark ? const Color(0xFF72DED4) : const Color(0xFF4ECDC4);

  @override
  void initState() {
    super.initState();
    _selectedServiceId = widget.initialServiceId;
    _init();
  }

  Future<void> _init() async {
    final u = await SessionManager.getUser();
    if (mounted) {
      _phoneCtrl.text = u?['phone']?.toString() ?? '';
      _userName = u?['name']?.toString();
      _userId = u?['id'] as int?;
    }

    final limits = await RepairService.fetchLimits();
    if (!mounted) return;

    setState(() {
      _limits = limits;
      _loading = false;
    });
  }

  @override
  void dispose() {
    _deviceTypeCtrl.dispose();
    _deviceModelCtrl.dispose();
    _extraDetailsCtrl.dispose();
    _issueCtrl.dispose();
    _phoneCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    if (_userId == null) {
      _snack(
        AppStrings.t(
          'يجب تسجيل الدخول',
          'Please sign in',
          'Veuillez vous connecter',
        ),
        isError: true,
      );
      return;
    }

    setState(() => _submitting = true);

    final res = await RepairService.submitRequest(
      userId: _userId!,
      userName: _userName ?? AppStrings.t('مستخدم', 'User', 'Utilisateur'),
      userPhone: _phoneCtrl.text.trim(),
      deviceType: _deviceTypeCtrl.text.trim(),
      deviceModel: _deviceModelCtrl.text.trim(),
      issueDescription: _issueCtrl.text.trim(),
      serviceId: _selectedServiceId,
      extraDetails: _extraDetailsCtrl.text.trim().isEmpty
          ? null
          : _extraDetailsCtrl.text.trim(),
    );

    if (!mounted) return;

    if (res['success'] != true) {
      setState(() => _submitting = false);
      _snack(
        res['message']?.toString() ??
            AppStrings.t(
              'فشل إرسال الطلب',
              'Failed to submit',
              'Échec de l\'envoi',
            ),
        isError: true,
      );
      return;
    }

    final requestId = res['request_id'] is int ? res['request_id'] as int : 0;
    if (requestId == 0) {
      setState(() => _submitting = false);
      _snack(
        AppStrings.t(
          'لم يتم استلام رقم الطلب',
          'Request ID not received',
          'ID de demande non reçu',
        ),
        isError: true,
      );
      return;
    }

    // رفع الوسائط
    if (_media.isNotEmpty) {
      final total = _media.length;
      int processed = 0;

      if (mounted) {
        showDialog(
          context: context,
          barrierDismissible: false,
          builder: (_) => StatefulBuilder(
            builder: (_, __) => UploadProgressDialog(
              progress: processed / total,
              currentIndex: processed,
              totalFiles: total,
              currentFilename:
                  _media[processed.clamp(0, total - 1)].originalName,
            ),
          ),
        );
      }

      for (int i = 0; i < _media.length; i++) {
        final m = _media[i];
        try {
          final uploadRes = await UploadServiceV2.uploadFile(
            file: m.file,
            type: 'repair_request',
          );

          if (uploadRes != null) {
            await RepairService.addRequestMedia(
              requestId: requestId,
              mediaType: m.mediaType,
              fileUrl: uploadRes.url,
              thumbnailUrl: uploadRes.thumbnailUrl,
              fileSize: uploadRes.size,
              originalFilename: m.originalName,
            );
          }
          processed++;
        } catch (_) {
          processed++;
        }
      }

      if (!mounted) return;
      Navigator.pop(context);
    }

    if (!mounted) return;
    setState(() => _submitting = false);
    Navigator.pop(context, true);
  }

  void _snack(String msg, {bool isError = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        behavior: SnackBarBehavior.floating,
        backgroundColor: isError ? _cs.error : null,
      ),
    );
  }

  // ============================================================
  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.xl),
      ),
      backgroundColor: _cs.surface,
      insetPadding: const EdgeInsets.all(16),
      child: Container(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.9,
          maxWidth: 520,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _buildHeader(),
            Expanded(
              child: _loading
                  ? const Center(
                      child: Padding(
                        padding: EdgeInsets.all(40),
                        child: CircularProgressIndicator(),
                      ),
                    )
                  : SingleChildScrollView(
                      padding: const EdgeInsets.all(20),
                      child: Form(
                        key: _formKey,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            _sectionTitle(
                              Icons.build_circle_rounded,
                              AppStrings.t(
                                'نوع التصليح',
                                'Repair type',
                                'Type de réparation',
                              ),
                            ),
                            const SizedBox(height: 8),
                            _buildServicePicker(),
                            const SizedBox(height: 20),

                            _sectionTitle(
                              Icons.phone_android_rounded,
                              AppStrings.t(
                                'نوع الجهاز',
                                'Device type',
                                'Type d\'appareil',
                              ),
                            ),
                            const SizedBox(height: 8),
                            AppTextField(
                              controller: _deviceTypeCtrl,
                              label: AppStrings.t(
                                'مثال: هاتف، حاسوب، تابلت...',
                                'Example: phone, computer, tablet...',
                                'Exemple : téléphone, ordinateur, tablette...',
                              ),
                              icon: Icons.phone_android_rounded,
                              validator: (v) => (v == null || v.trim().isEmpty)
                                  ? AppStrings.t(
                                      'نوع الجهاز مطلوب',
                                      'Device type required',
                                      'Type requis',
                                    )
                                  : null,
                            ),
                            const SizedBox(height: 12),

                            AppTextField(
                              controller: _deviceModelCtrl,
                              label: AppStrings.t(
                                'الموديل (اختياري)',
                                'Model (optional)',
                                'Modèle (facultatif)',
                              ),
                              icon: Icons.memory_rounded,
                            ),
                            const SizedBox(height: 12),

                            AppTextField(
                              controller: _extraDetailsCtrl,
                              label: AppStrings.t(
                                'تفاصيل إضافية (نظام، رام، ذاكرة...)',
                                'Extra details (OS, RAM, storage...)',
                                'Détails supplémentaires (OS, RAM, stockage...)',
                              ),
                              icon: Icons.info_outline_rounded,
                              maxLines: 2,
                            ),
                            const SizedBox(height: 20),

                            _sectionTitle(
                              Icons.description_outlined,
                              AppStrings.t(
                                'وصف المشكلة',
                                'Issue description',
                                'Description du problème',
                              ),
                            ),
                            const SizedBox(height: 8),
                            AppTextField(
                              controller: _issueCtrl,
                              label: AppStrings.t(
                                'اشرح المشكلة بالتفصيل...',
                                'Describe the problem in detail...',
                                'Décrivez le problème en détail...',
                              ),
                              icon: Icons.description_outlined,
                              maxLines: 4,
                              validator: (v) =>
                                  (v == null || v.trim().length < 10)
                                  ? AppStrings.t(
                                      'اكتب وصفاً (10 أحرف على الأقل)',
                                      'Write a description (min 10 chars)',
                                      'Écrivez une description (min 10)',
                                    )
                                  : null,
                            ),
                            const SizedBox(height: 20),

                            _sectionTitle(
                              Icons.phone_rounded,
                              AppStrings.t(
                                'رقم التواصل',
                                'Contact number',
                                'Numéro de contact',
                              ),
                            ),
                            const SizedBox(height: 8),
                            AppTextField(
                              controller: _phoneCtrl,
                              label: AppStrings.t(
                                'رقم الهاتف',
                                'Phone number',
                                'Numéro de téléphone',
                              ),
                              icon: Icons.phone_rounded,
                              keyboardType: TextInputType.phone,
                              validator: (v) =>
                                  (v == null || v.trim().length < 10)
                                  ? AppStrings.t(
                                      'رقم غير صالح',
                                      'Invalid number',
                                      'Numéro invalide',
                                    )
                                  : null,
                            ),
                            const SizedBox(height: 20),

                            _sectionTitle(
                              Icons.attach_file_rounded,
                              AppStrings.t(
                                'المرفقات (اختياري)',
                                'Attachments (optional)',
                                'Pièces jointes (facultatif)',
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              AppStrings.t(
                                'أضف صوراً أو فيديو أو تسجيلاً صوتياً أو ملفاً',
                                'Add photos, video, voice or file',
                                'Ajoutez photos, vidéo, audio ou fichier',
                              ),
                              style: TextStyle(
                                fontSize: 11,
                                color: _cs.onSurfaceVariant,
                              ),
                            ),
                            const SizedBox(height: 10),
                            RepairMediaPicker(
                              limits: _limits,
                              media: _media,
                              onChanged: (list) {
                                setState(() => _media = list);
                              },
                            ),
                          ],
                        ),
                      ),
                    ),
            ),
            _buildFooter(),
          ],
        ),
      ),
    );
  }

  // ============================================================
  // Header
  // ============================================================
  Widget _buildHeader() {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 16, 16, 16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: AlignmentDirectional.topStart,
          end: AlignmentDirectional.bottomEnd,
          colors: _isDark
              ? [const Color(0xFF1A2332), const Color(0xFF0F1620)]
              : [const Color(0xFF4ECDC4), const Color(0xFF2AA89F)],
        ),
        borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(
              Icons.build_circle_rounded,
              color: Colors.white,
              size: 24,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  AppStrings.t(
                    'طلب تصليح جديد',
                    'New repair request',
                    'Nouvelle demande de réparation',
                  ),
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  AppStrings.t(
                    'املأ التفاصيل وسنتواصل معك',
                    'Fill the details and we will contact you',
                    'Remplissez les détails et nous vous contacterons',
                  ),
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: .75),
                    fontSize: 11,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            onPressed: () => Navigator.pop(context, false),
            icon: const Icon(Icons.close_rounded, color: Colors.white),
            tooltip: AppStrings.t('إغلاق', 'Close', 'Fermer'),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // Service Picker
  // ============================================================
  Widget _buildServicePicker() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
      decoration: BoxDecoration(
        color: _cs.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: _cs.outlineVariant),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<int?>(
          value: _selectedServiceId,
          isExpanded: true,
          dropdownColor: _cs.surface,
          borderRadius: BorderRadius.circular(AppRadius.md),
          hint: SafeRow(
            children: [
              Icon(
                Icons.category_outlined,
                color: _cs.onSurfaceVariant,
                size: 20,
              ),
              const SizedBox(width: 10),
              Text(
                AppStrings.t(
                  'اختر نوع التصليح',
                  'Choose repair type',
                  'Choisissez le type',
                ),
                style: TextStyle(color: _cs.onSurfaceVariant),
              ),
            ],
          ),
          items: [
            DropdownMenuItem<int?>(
              value: null,
              child: SafeRow(
                children: [
                  Icon(
                    Icons.help_outline_rounded,
                    color: _cs.onSurfaceVariant,
                    size: 20,
                  ),
                  const SizedBox(width: 10),
                  Text(
                    AppStrings.t(
                      'لم أحدد بعد',
                      'Not specified',
                      'Non spécifié',
                    ),
                  ),
                ],
              ),
            ),
            ...widget.services.map((s) {
              return DropdownMenuItem<int?>(
                value: s.id,
                child: Row(
                  children: [
                    Icon(
                      Icons.build_circle_rounded,
                      size: 20,
                      color: _repairColor,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            s.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          if (s.description.isNotEmpty)
                            Text(
                              s.description,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 10,
                                color: _cs.onSurfaceVariant,
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              );
            }),
          ],
          onChanged: (v) => setState(() => _selectedServiceId = v),
        ),
      ),
    );
  }

  // ============================================================
  // Footer
  // ============================================================
  Widget _buildFooter() {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
      decoration: BoxDecoration(
        color: _cs.surface,
        border: Border(top: BorderSide(color: _cs.outlineVariant)),
        borderRadius: const BorderRadius.vertical(bottom: Radius.circular(20)),
      ),
      child: Row(
        children: [
          Expanded(
            child: OutlinedButton(
              onPressed: _submitting
                  ? null
                  : () => Navigator.pop(context, false),
              style: OutlinedButton.styleFrom(
                minimumSize: const Size.fromHeight(48),
                side: BorderSide(color: _cs.outlineVariant),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppRadius.md),
                ),
              ),
              child: Text(
                AppStrings.t('إلغاء', 'Cancel', 'Annuler'),
                style: TextStyle(
                  color: _cs.onSurfaceVariant,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            flex: 2,
            child: ElevatedButton.icon(
              onPressed: _submitting ? null : _submit,
              icon: _submitting
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        color: Colors.white,
                        strokeWidth: 2,
                      ),
                    )
                  : const Icon(Icons.send_rounded, size: 18),
              label: Text(
                _submitting
                    ? AppStrings.t('جاري الإرسال...', 'Sending...', 'Envoi...')
                    : AppStrings.t(
                        'إرسال الطلب',
                        'Submit request',
                        'Envoyer la demande',
                      ),
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 14,
                ),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: _isDark
                    ? const Color(0xFF72DED4)
                    : const Color(0xFF4ECDC4),
                foregroundColor: _isDark
                    ? const Color(0xFF06213A)
                    : Colors.white,
                minimumSize: const Size.fromHeight(48),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppRadius.md),
                ),
                elevation: 0,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ============================================================
  Widget _sectionTitle(IconData icon, String text) {
    return SafeRow(
      children: [
        Container(
          width: 4,
          height: 16,
          decoration: BoxDecoration(
            color: _repairColor,
            borderRadius: BorderRadius.circular(2),
          ),
        ),
        const SizedBox(width: 8),
        Icon(icon, size: 15, color: _repairColor),
        const SizedBox(width: 6),
        Text(
          text,
          style: TextStyle(
            fontSize: 13.5,
            fontWeight: FontWeight.w800,
            color: _cs.onSurface,
          ),
        ),
      ],
    );
  }
}
