import 'package:flutter/material.dart';
import '../models/home_section_model.dart';
import '../services/admin_service.dart';
import '../theme/app_colors.dart';
import '../theme/app_radius.dart';
import '../theme/app_text_styles.dart';
import '../widgets/common/app_button.dart';
import '../widgets/common/app_empty.dart';
import '../widgets/common/app_loader.dart';
import '../widgets/common/app_text_field.dart';

class AdminSectionsScreen extends StatefulWidget {
  const AdminSectionsScreen({super.key});

  @override
  State<AdminSectionsScreen> createState() => _AdminSectionsScreenState();
}

class _AdminSectionsScreenState extends State<AdminSectionsScreen> {
  List<HomeSectionModel> _sections = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final list = await AdminService.fetchSections();
    if (!mounted) return;
    setState(() {
      _sections = list;
      _loading = false;
    });
  }

  Future<void> _delete(HomeSectionModel s) async {
    final ok = await _confirm('حذف القسم', 'حذف "${s.title}"؟');
    if (!ok) return;
    final res = await AdminService.deleteSection(s.id);
    if (!mounted) return;
    _snack(res['message']?.toString() ?? '');
    _load();
  }

  Future<void> _toggle(HomeSectionModel s) async {
    await AdminService.updateSection(id: s.id, isActive: !s.isActive);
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
                child: const Text('حذف'),
              ),
            ],
          ),
        )) ??
        false;
  }

  void _snack(String msg) {
    if (msg.isEmpty) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  void _openEditor([HomeSectionModel? section]) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _SectionEditor(section: section, onSaved: _load),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: AppBar(
        title: const Text('🗂️ إدارة الأقسام'),
        backgroundColor: AppColors.dashboard,
        foregroundColor: Colors.white,
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openEditor(),
        backgroundColor: AppColors.dashboard,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add),
        label: const Text('قسم جديد'),
      ),
      body: RefreshIndicator(
        color: AppColors.dashboard,
        onRefresh: _load,
        child: _buildBody(),
      ),
    );
  }

  Widget _buildBody() {
    if (_loading) return const AppLoader();
    if (_sections.isEmpty) {
      return ListView(children: const [
        SizedBox(height: 100),
        AppEmpty(message: 'لا توجد أقسام', icon: Icons.category_outlined),
      ]);
    }

    return ListView.builder(
      padding: const EdgeInsets.all(12),
      itemCount: _sections.length,
      itemBuilder: (_, i) {
        final s = _sections[i];
        return Container(
          margin: const EdgeInsets.only(bottom: 10),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(AppRadius.lg),
          ),
          child: Row(
            children: [
              Container(
                width: 48, height: 48,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: AppColors.dashboard.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(AppRadius.md),
                ),
                child: Text(s.icon,
                    style: const TextStyle(fontSize: 24)),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(s.title, style: AppTextStyles.title),
                    const SizedBox(height: 2),
                    Text(
                      '#${s.displayOrder + 1} • 🛒 ${s.maxProducts} منتج',
                      style: AppTextStyles.caption,
                    ),
                  ],
                ),
              ),
              IconButton(
                icon: Icon(
                  s.isActive
                      ? Icons.visibility_rounded
                      : Icons.visibility_off_rounded,
                  color: s.isActive ? AppColors.success : AppColors.textHint,
                ),
                onPressed: () => _toggle(s),
              ),
              IconButton(
                icon: const Icon(Icons.edit_rounded,
                    color: AppColors.info, size: 20),
                onPressed: () => _openEditor(s),
              ),
              IconButton(
                icon: const Icon(Icons.delete_rounded,
                    color: AppColors.error, size: 20),
                onPressed: () => _delete(s),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _SectionEditor extends StatefulWidget {
  final HomeSectionModel? section;
  final VoidCallback onSaved;

  const _SectionEditor({this.section, required this.onSaved});

  @override
  State<_SectionEditor> createState() => _SectionEditorState();
}

class _SectionEditorState extends State<_SectionEditor> {
  final _formKey = GlobalKey<FormState>();
  final _title = TextEditingController();
  final _icon = TextEditingController(text: '📂');
  final _max = TextEditingController(text: '10');
  bool _saving = false;

  bool get _isEdit => widget.section != null;

  @override
  void initState() {
    super.initState();
    if (_isEdit) {
      final s = widget.section!;
      _title.text = s.title;
      _icon.text = s.icon;
      _max.text = s.maxProducts.toString();
    }
  }

  @override
  void dispose() {
    _title.dispose();
    _icon.dispose();
    _max.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);

    final res = _isEdit
        ? await AdminService.updateSection(
            id: widget.section!.id,
            title: _title.text.trim(),
            icon: _icon.text.trim(),
            maxProducts: int.tryParse(_max.text) ?? 10,
          )
        : await AdminService.addSection(
            title: _title.text.trim(),
            icon: _icon.text.trim(),
            maxProducts: int.tryParse(_max.text) ?? 10,
          );

    if (!mounted) return;
    setState(() => _saving = false);

    if (res['success'] == true) {
      Navigator.pop(context);
      widget.onSaved();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.only(
        left: 20, right: 20, top: 16,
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
              Center(
                child: Container(
                  width: 44, height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.border,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text(_isEdit ? '✏️ تعديل قسم' : '➕ قسم جديد',
                  style: AppTextStyles.h3, textAlign: TextAlign.center),
              const SizedBox(height: 20),
              AppTextField(
                controller: _title,
                label: 'عنوان القسم',
                icon: Icons.title_rounded,
                validator: (v) =>
                    (v == null || v.trim().isEmpty) ? 'مطلوب' : null,
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: AppTextField(
                      controller: _icon,
                      label: 'الرمز (Emoji)',
                      icon: Icons.emoji_emotions_outlined,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: AppTextField(
                      controller: _max,
                      label: 'الحد الأقصى',
                      icon: Icons.format_list_numbered_rounded,
                      keyboardType: TextInputType.number,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              AppButton(
                label: _isEdit ? 'تحديث' : 'إضافة',
                color: AppColors.dashboard,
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