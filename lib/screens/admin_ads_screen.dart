import 'dart:io';
import 'package:flutter/material.dart';
import '../core/app_strings.dart';
import '../core/app_locale.dart';
import '../services/admin_service.dart';
import '../services/upload_service.dart';
import '../theme/app_colors.dart';
import '../theme/app_radius.dart';
import '../widgets/admin/image_picker_field.dart';
import '../widgets/common/app_button.dart';
import '../widgets/common/app_empty.dart';
import '../widgets/common/app_error.dart';
import '../widgets/common/app_loader.dart';
import '../widgets/common/app_text_field.dart';

import 'package:test_flutter/widgets/common/safe_row.dart';
class AdminAdsScreen extends StatefulWidget {
  const AdminAdsScreen({super.key});

  @override
  State<AdminAdsScreen> createState() => _AdminAdsScreenState();
}

class _AdminAdsScreenState extends State<AdminAdsScreen> {
  List<Map<String, dynamic>> _ads = [];
  bool _loading = true;
  String? _error;

  // ============================================================
  // Theme
  // ============================================================
  ColorScheme get _cs => Theme.of(context).colorScheme;
  bool get _isDark => Theme.of(context).brightness == Brightness.dark;
  Color get _surface => _cs.surface;
  Color get _surfaceAlt => _cs.surfaceContainerHighest;
  Color get _textPrimary => _cs.onSurface;
  Color get _textSecondary => _cs.onSurfaceVariant;
  Color get _textHint => _cs.onSurfaceVariant.withValues(alpha: .55);
  Color get _border => _cs.outlineVariant.withValues(alpha: .5);
  Color get _flexyColor => _isDark ? const Color(0xFF6CD3EC) : AppColors.flexy;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    final list = await AdminService.fetchAds();
    if (!mounted) return;
    setState(() {
      _ads = list;
      _loading = false;
    });
  }

  Future<void> _delete(Map<String, dynamic> ad) async {
    final ok = await _confirm(
      AppStrings.t('حذف الإعلان', 'Delete ad', 'Supprimer'),
      AppStrings.t(
        'حذف "${ad['title']}" نهائياً؟',
        'Delete "${ad['title']}" permanently?',
        'Supprimer "${ad['title']}" définitivement ?',
      ),
      confirmText: AppStrings.t('حذف', 'Delete', 'Supprimer'),
      confirmColor: _cs.error,
    );
    if (!ok) return;
    final res = await AdminService.deleteAd(ad['id']);
    if (!mounted) return;
    _snack(res['message']?.toString() ?? '');
    _load();
  }

  Future<void> _toggle(Map<String, dynamic> ad) async {
    final res = await AdminService.toggleAd(ad['id']);
    if (!mounted) return;
    _snack(res['message']?.toString() ?? '');
    _load();
  }

  Future<bool> _confirm(
    String title,
    String message, {
    String confirmText = '',
    Color confirmColor = AppColors.primary,
  }) async {
    final res = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.xl),
        ),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.w900)),
        content: Text(message, style: const TextStyle(height: 1.5)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(AppStrings.t('تراجع', 'Cancel', 'Annuler')),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: confirmColor),
            child: Text(
              confirmText.isEmpty
                  ? AppStrings.t('تأكيد', 'Confirm', 'Confirmer')
                  : confirmText,
              style: const TextStyle(fontWeight: FontWeight.w800),
            ),
          ),
        ],
      ),
    );
    return res ?? false;
  }

  void _snack(String msg) {
    if (msg.isEmpty || !mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg), behavior: SnackBarBehavior.floating),
    );
  }

  void _openEditor([Map<String, dynamic>? ad]) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _AdEditor(ad: ad, onSaved: _load),
    );
  }

  // ============================================================
  // Build
  // ============================================================
  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: AppLocaleController.instance.direction,
      child: Scaffold(
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        appBar: AppBar(
          leading: const BackButton(),
          title: Text(
            AppStrings.t('إدارة الإعلانات', 'Manage ads', 'Gérer les annonces'),
          ),
          backgroundColor: _surface,
          foregroundColor: _textPrimary,
          surfaceTintColor: Colors.transparent,
          elevation: 0,
          iconTheme: IconThemeData(color: _textPrimary),
          bottom: PreferredSize(
            preferredSize: const Size.fromHeight(1),
            child: Container(
              height: 1,
              color: _cs.outlineVariant.withValues(alpha: .4),
            ),
          ),
          actions: [
            IconButton(
              tooltip: AppStrings.t('تحديث', 'Refresh', 'Actualiser'),
              icon: const Icon(Icons.refresh_rounded),
              onPressed: _load,
            ),
          ],
        ),
        floatingActionButton: FloatingActionButton.extended(
          onPressed: () => _openEditor(),
          backgroundColor: _flexyColor,
          foregroundColor: Colors.white,
          icon: const Icon(Icons.add_rounded),
          label: Text(AppStrings.t('إعلان جديد', 'New ad', 'Nouvelle annonce')),
        ),
        body: SafeArea(
          child: RefreshIndicator(
            color: _flexyColor,
            onRefresh: _load,
            child: _buildBody(),
          ),
        ),
      ),
    );
  }

  Widget _buildBody() {
    if (_loading) return const AppLoader();

    if (_error != null) {
      return ListView(
        children: [
          const SizedBox(height: 100),
          AppError(message: _error!, onRetry: _load),
        ],
      );
    }

    if (_ads.isEmpty) {
      return ListView(
        children: [
          const SizedBox(height: 100),
          AppEmpty(
            message: AppStrings.t(
              'لا توجد إعلانات بعد\nاضغط الزر العائم لإضافة إعلان',
              'No ads yet\nTap the button to add one',
              'Aucune annonce\nAppuyez pour en ajouter',
            ),
            icon: Icons.campaign_outlined,
          ),
        ],
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 100),
      itemCount: _ads.length,
      itemBuilder: (_, i) => _adCard(_ads[i]),
    );
  }

  // ============================================================
  // Ad Card
  // ============================================================
  Widget _adCard(Map<String, dynamic> ad) {
    final id = ad['id'];
    final title = ad['title']?.toString() ?? '';
    final description = ad['description']?.toString() ?? '';
    final imageUrl = ad['image_url']?.toString() ?? '';
    final isActive = ad['is_active'] == true || ad['is_active'] == 1;
    final priority = ad['priority'] ?? 0;
    final clicks = ad['clicks_count'] ?? 0;
    final views = ad['views_count'] ?? 0;

    final statusColor = isActive
        ? (_isDark ? const Color(0xFF81C784) : AppColors.success)
        : _textHint;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: _surface,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(
          color: isActive ? _flexyColor.withValues(alpha: .35) : _border,
          width: isActive ? 1.3 : 1,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              // Image
              ClipRRect(
                borderRadius: const BorderRadius.only(
                  topRight: Radius.circular(AppRadius.lg),
                  bottomRight: Radius.circular(AppRadius.lg),
                ),
                child: SizedBox(
                  width: 110,
                  height: 110,
                  child: imageUrl.isEmpty
                      ? Container(
                          color: _surfaceAlt,
                          child: Icon(
                            Icons.image_outlined,
                            color: _textHint,
                            size: 36,
                          ),
                        )
                      : Image.network(
                          imageUrl,
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) => Container(
                            color: _surfaceAlt,
                            child: Icon(
                              Icons.broken_image_outlined,
                              color: _textHint,
                              size: 36,
                            ),
                          ),
                        ),
                ),
              ),

              // Info
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // Title + status
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              title,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w900,
                                color: _textPrimary,
                              ),
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: statusColor.withValues(alpha: .15),
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              isActive
                                  ? AppStrings.t('مفعّل', 'Active', 'Actif')
                                  : AppStrings.t(
                                      'معطّل',
                                      'Disabled',
                                      'Désactivé',
                                    ),
                              style: TextStyle(
                                color: statusColor,
                                fontSize: 10,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ],
                      ),

                      if (description.isNotEmpty) ...[
                        const SizedBox(height: 4),
                        Text(
                          description,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 11.5,
                            color: _textSecondary,
                            height: 1.4,
                          ),
                        ),
                      ],

                      const SizedBox(height: 8),

                      // Meta: priority + stats
                      Wrap(
                        spacing: 10,
                        runSpacing: 4,
                        children: [
                          _metaItem(
                            Icons.star_rounded,
                            AppStrings.t(
                              'الأولوية: $priority',
                              'Priority: $priority',
                              'Priorité : $priority',
                            ),
                            _isDark
                                ? const Color(0xFFFFC97A)
                                : AppColors.warning,
                          ),
                          if (views > 0)
                            _metaItem(
                              Icons.visibility_rounded,
                              '$views',
                              _textSecondary,
                            ),
                          if (clicks > 0)
                            _metaItem(
                              Icons.touch_app_rounded,
                              '$clicks',
                              _textSecondary,
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),

          // Actions
          Divider(height: 1, color: _cs.outlineVariant),
          Row(
            children: [
              Expanded(
                child: _actionBtn(
                  icon: isActive
                      ? Icons.visibility_off_rounded
                      : Icons.visibility_rounded,
                  label: isActive
                      ? AppStrings.t('تعطيل', 'Disable', 'Désactiver')
                      : AppStrings.t('تفعيل', 'Enable', 'Activer'),
                  color: isActive
                      ? _textHint
                      : (_isDark ? const Color(0xFF81C784) : AppColors.success),
                  onTap: () => _toggle(ad),
                ),
              ),
              Container(width: 1, height: 36, color: _cs.outlineVariant),
              Expanded(
                child: _actionBtn(
                  icon: Icons.edit_rounded,
                  label: AppStrings.t('تعديل', 'Edit', 'Modifier'),
                  color: _isDark ? const Color(0xFF64B5F6) : AppColors.info,
                  onTap: () => _openEditor(ad),
                ),
              ),
              Container(width: 1, height: 36, color: _cs.outlineVariant),
              Expanded(
                child: _actionBtn(
                  icon: Icons.delete_rounded,
                  label: AppStrings.t('حذف', 'Delete', 'Supprimer'),
                  color: _cs.error,
                  onTap: () => _delete(ad),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _metaItem(IconData icon, String text, Color color) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 12, color: color),
        const SizedBox(width: 3),
        Flexible(child: Text(
          text, maxLines: 1, overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: 10.5,
            color: color,
            fontWeight: FontWeight.w700,
          ),
        )),
      ],
    );
  }

  Widget _actionBtn({
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 10),
          child: SafeRow(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, color: color, size: 16),
              const SizedBox(width: 5),
              Text(
                label,
                style: TextStyle(
                  color: color,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ============================================================
// Ad Editor
// ============================================================
class _AdEditor extends StatefulWidget {
  final Map<String, dynamic>? ad;
  final VoidCallback onSaved;

  const _AdEditor({this.ad, required this.onSaved});

  @override
  State<_AdEditor> createState() => _AdEditorState();
}

class _AdEditorState extends State<_AdEditor> {
  final _formKey = GlobalKey<FormState>();
  final _title = TextEditingController();
  final _desc = TextEditingController();
  final _priority = TextEditingController(text: '0');

  File? _pickedFile;
  String? _existingImageUrl;
  bool _saving = false;

  ColorScheme get _cs => Theme.of(context).colorScheme;
  bool get _isDark => Theme.of(context).brightness == Brightness.dark;
  Color get _surface => _cs.surface;
  Color get _textPrimary => _cs.onSurface;
  Color get _textHint => _cs.onSurfaceVariant.withValues(alpha: .55);
  Color get _flexyColor => _isDark ? const Color(0xFF6CD3EC) : AppColors.flexy;

  bool get _isEdit => widget.ad != null;

  @override
  void initState() {
    super.initState();
    if (_isEdit) {
      final a = widget.ad!;
      _title.text = a['title']?.toString() ?? '';
      _desc.text = a['description']?.toString() ?? '';
      _priority.text = (a['priority'] ?? 0).toString();
      _existingImageUrl = a['image_url']?.toString();
    }
  }

  @override
  void dispose() {
    _title.dispose();
    _desc.dispose();
    _priority.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _saving = true);

    // رفع الصورة
    String? imageUrl = _existingImageUrl;
    if (_pickedFile != null) {
      final uploaded = await UploadService.uploadImage(
        file: _pickedFile!,
        type: 'ad',
      );
      if (uploaded == null) {
        if (!mounted) return;
        setState(() => _saving = false);
        _snack(AppStrings.t('فشل رفع الصورة', 'Upload failed', 'Échec'));
        return;
      }
      imageUrl = uploaded;
    }

    final priority = int.tryParse(_priority.text.trim()) ?? 0;

    final res = _isEdit
        ? await AdminService.updateAd(
            id: widget.ad!['id'],
            title: _title.text.trim(),
            description: _desc.text.trim(),
            imageUrl: imageUrl,
            priority: priority,
          )
        : await AdminService.addAd(
            title: _title.text.trim(),
            description: _desc.text.trim(),
            imageUrl: imageUrl,
            priority: priority,
          );

    if (!mounted) return;
    setState(() => _saving = false);

    if (res['success'] == true) {
      Navigator.pop(context);
      widget.onSaved();
      _snack(AppStrings.t('تم الحفظ', 'Saved', 'Enregistré'));
    } else {
      _snack(
        res['message']?.toString() ?? AppStrings.t('فشل', 'Failed', 'Échec'),
      );
    }
  }

  void _snack(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg), behavior: SnackBarBehavior.floating),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.only(
        left: 20,
        right: 20,
        top: 16,
        bottom: MediaQuery.of(context).viewInsets.bottom + 20,
      ),
      decoration: BoxDecoration(
        color: _surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
      ),
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.92,
      ),
      child: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 44,
                  height: 4,
                  decoration: BoxDecoration(
                    color: _cs.outlineVariant,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                _isEdit
                    ? AppStrings.t('تعديل إعلان', 'Edit ad', 'Modifier')
                    : AppStrings.t('إعلان جديد', 'New ad', 'Nouvelle annonce'),
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w900,
                  color: _textPrimary,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 6),
              Text(
                AppStrings.t(
                  'سيظهر الإعلان في الصفحة الرئيسية',
                  'The ad will appear on the home page',
                  'L\'annonce apparaîtra sur la page d\'accueil',
                ),
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 12, color: _textHint),
              ),
              const SizedBox(height: 20),

              _sectionLabel(AppStrings.t('صورة الإعلان', 'Ad image', 'Image')),
              const SizedBox(height: 8),
              ImagePickerField(
                initialUrl: _existingImageUrl,
                onPicked: (file) => _pickedFile = file,
              ),

              const SizedBox(height: 20),

              _sectionLabel(
                AppStrings.t(
                  'المعلومات الأساسية',
                  'Basic info',
                  'Informations',
                ),
              ),
              const SizedBox(height: 10),

              AppTextField(
                controller: _title,
                label: AppStrings.t('عنوان الإعلان', 'Ad title', 'Titre'),
                icon: Icons.title_rounded,
                validator: (v) => (v == null || v.trim().isEmpty)
                    ? AppStrings.t('مطلوب', 'Required', 'Requis')
                    : null,
              ),
              const SizedBox(height: 12),

              AppTextField(
                controller: _desc,
                label: AppStrings.t('الوصف', 'Description', 'Description'),
                icon: Icons.description_outlined,
                maxLines: 3,
              ),
              const SizedBox(height: 12),

              AppTextField(
                controller: _priority,
                label: AppStrings.t(
                  'الأولوية (رقم أعلى = يظهر أولاً)',
                  'Priority (higher = shows first)',
                  'Priorité (plus élevé = en premier)',
                ),
                icon: Icons.star_outline_rounded,
                keyboardType: TextInputType.number,
              ),

              const SizedBox(height: 24),

              AppButton(
                label: _isEdit
                    ? AppStrings.t('تحديث', 'Update', 'Mettre à jour')
                    : AppStrings.t('إضافة', 'Add', 'Ajouter'),
                icon: _isEdit ? Icons.save_rounded : Icons.add_rounded,
                color: _flexyColor,
                loading: _saving,
                onPressed: _save,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _sectionLabel(String text) {
    return SafeRow(
      children: [
        Container(
          width: 4,
          height: 16,
          decoration: BoxDecoration(
            color: _flexyColor,
            borderRadius: BorderRadius.circular(2),
          ),
        ),
        const SizedBox(width: 8),
        Text(
          text,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w900,
            color: _textPrimary,
          ),
        ),
      ],
    );
  }
}
