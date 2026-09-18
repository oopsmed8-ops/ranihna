import 'dart:io';
import 'package:flutter/material.dart';
import '../services/admin_service.dart';
import '../services/upload_service.dart';
import '../theme/app_colors.dart';
import '../theme/app_radius.dart';
import '../theme/app_text_styles.dart';
import '../widgets/admin/ad_card.dart';
import '../widgets/admin/image_picker_field.dart';
import '../widgets/common/app_button.dart';
import '../widgets/common/app_empty.dart';
import '../widgets/common/app_error.dart';
import '../widgets/common/app_loader.dart';
import '../widgets/common/app_text_field.dart';

class AdminAdsScreen extends StatefulWidget {
  const AdminAdsScreen({super.key});

  @override
  State<AdminAdsScreen> createState() => _AdminAdsScreenState();
}

class _AdminAdsScreenState extends State<AdminAdsScreen> {
  List<Map<String, dynamic>> _ads = [];
  bool _loading = true;
  String? _error;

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
    final ok = await _confirm('حذف الإعلان', 'حذف "${ad['title']}"؟');
    if (!ok) return;
    final res = await AdminService.deleteAd(ad['id']);
    if (!mounted) return;
    _snack(res['message']?.toString() ?? 'تم');
    _load();
  }

  Future<void> _toggle(Map<String, dynamic> ad) async {
    final res = await AdminService.toggleAd(ad['id']);
    if (!mounted) return;
    _snack(res['message']?.toString() ?? 'تم');
    _load();
  }

  Future<bool> _confirm(String title, String msg) async {
    return (await showDialog<bool>(
          context: context,
          builder: (_) => AlertDialog(
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppRadius.xl)),
            title: Text(title),
            content: Text(msg),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('إلغاء'),
              ),
              TextButton(
                onPressed: () => Navigator.pop(context, true),
                style: TextButton.styleFrom(foregroundColor: AppColors.error),
                child: const Text('تأكيد'),
              ),
            ],
          ),
        )) ??
        false;
  }

  void _snack(String msg) {
    if (msg.isEmpty) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg)),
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: AppBar(
        title: const Text('📢 إدارة الإعلانات'),
        backgroundColor: AppColors.flexy,
        foregroundColor: Colors.white,
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openEditor(),
        backgroundColor: AppColors.flexy,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add),
        label: const Text('إعلان جديد'),
      ),
      body: RefreshIndicator(
        color: AppColors.flexy,
        onRefresh: _load,
        child: _buildBody(),
      ),
    );
  }

  Widget _buildBody() {
    if (_loading) return const AppLoader();
    if (_error != null) {
      return ListView(children: [
        const SizedBox(height: 100),
        AppError(message: _error!, onRetry: _load),
      ]);
    }
    if (_ads.isEmpty) {
      return ListView(children: const [
        SizedBox(height: 100),
        AppEmpty(
          message: 'لا توجد إعلانات بعد',
          icon: Icons.campaign_outlined,
        ),
      ]);
    }

    return ListView.builder(
      padding: const EdgeInsets.all(12),
      itemCount: _ads.length,
      itemBuilder: (_, i) {
        final ad = _ads[i];
        return AdCard(
          ad: ad,
          onEdit: () => _openEditor(ad),
          onDelete: () => _delete(ad),
          onToggle: () => _toggle(ad),
        );
      },
    );
  }
}

// ============================================================
// Ad Editor Sheet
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

  File? _pickedFile;
  String? _existingImageUrl;
  bool _saving = false;

  bool get _isEdit => widget.ad != null;

  @override
  void initState() {
    super.initState();
    if (_isEdit) {
      final a = widget.ad!;
      _title.text = a['title']?.toString() ?? '';
      _desc.text = a['description']?.toString() ?? '';
      _existingImageUrl = a['image_url']?.toString();
    }
  }

  @override
  void dispose() {
    _title.dispose();
    _desc.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _saving = true);

    // ✅ رفع الصورة إن وُجدت
    String? imageUrl = _existingImageUrl;
    if (_pickedFile != null) {
      final uploaded = await UploadService.uploadImage(
        file: _pickedFile!,
        type: 'ad',
      );
      if (uploaded == null) {
        if (!mounted) return;
        setState(() => _saving = false);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('❌ فشل رفع الصورة')),
        );
        return;
      }
      imageUrl = uploaded;
    }

    final res = _isEdit
        ? await AdminService.updateAd(
            id: widget.ad!['id'],
            title: _title.text.trim(),
            description: _desc.text.trim(),
            imageUrl: imageUrl,
          )
        : await AdminService.addAd(
            title: _title.text.trim(),
            description: _desc.text.trim(),
            imageUrl: imageUrl,
          );

    if (!mounted) return;
    setState(() => _saving = false);

    if (res['success'] == true) {
      Navigator.pop(context);
      widget.onSaved();
      _snack(res['message']?.toString() ?? 'تم');
    } else {
      _snack(res['message']?.toString() ?? 'فشل');
    }
  }

  void _snack(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg)),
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
      decoration: const BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Handle
              Center(
                child: Container(
                  width: 44,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.border,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 16),

              Text(
                _isEdit ? '✏️ تعديل إعلان' : '➕ إعلان جديد',
                style: AppTextStyles.h3,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 20),

              // ✅ صورة الإعلان
              ImagePickerField(
                initialUrl: _existingImageUrl,
                onPicked: (file) => _pickedFile = file,
              ),
              const SizedBox(height: 16),

              AppTextField(
                controller: _title,
                label: 'العنوان',
                icon: Icons.title_rounded,
                validator: (v) =>
                    (v == null || v.trim().isEmpty) ? 'مطلوب' : null,
              ),
              const SizedBox(height: 12),

              AppTextField(
                controller: _desc,
                label: 'الوصف',
                icon: Icons.description_outlined,
                maxLines: 3,
              ),
              const SizedBox(height: 20),

              AppButton(
                label: _isEdit ? 'تحديث' : 'إضافة',
                icon: _isEdit ? Icons.save_rounded : Icons.add_rounded,
                color: AppColors.flexy,
                loading: _saving,
                onPressed: _save,
              ),
            ],
          ),
        ),
      ),
    );
  }
}