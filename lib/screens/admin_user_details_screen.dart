import 'package:flutter/material.dart';
import '../models/company_model.dart';
import '../models/user_admin_model.dart';
import '../services/admin_service.dart';
import '../services/company_service.dart';
import '../theme/app_colors.dart';
import '../theme/app_radius.dart';
import '../theme/app_text_styles.dart';
import '../widgets/common/app_button.dart';
import '../widgets/common/app_text_field.dart';

class AdminUserDetailsScreen extends StatefulWidget {
  final UserAdminModel user;

  const AdminUserDetailsScreen({super.key, required this.user});

  @override
  State<AdminUserDetailsScreen> createState() =>
      _AdminUserDetailsScreenState();
}

class _AdminUserDetailsScreenState extends State<AdminUserDetailsScreen> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _phone = TextEditingController();
  final _password = TextEditingController();
  final _companyCode = TextEditingController();

  String _role = 'user';
  bool _isActive = true;
  bool _isVerified = false;
  bool _obscurePass = true;
  bool _saving = false;

  List<CompanyModel> _companies = [];
  bool _loadingCompanies = true;

  @override
  void initState() {
    super.initState();
    _loadUser();
    _loadCompanies();
  }

  void _loadUser() {
    final u = widget.user;
    _name.text = u.name;
    _phone.text = u.phone;
    _companyCode.text = u.companyCode;
    _role = u.role;
    _isActive = u.isActive;
    _isVerified = u.isVerified;
  }

  Future<void> _loadCompanies() async {
    final list = await CompanyService.fetchCompanies();
    if (!mounted) return;
    setState(() {
      _companies = list;
      _loadingCompanies = false;
    });
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);

    final res = await AdminService.updateUser(
      id: widget.user.id,
      name: _name.text.trim(),
      phone: _phone.text.trim(),
      password: _password.text.trim().isEmpty ? null : _password.text.trim(),
      companyCode: _companyCode.text.trim(),
      role: _role,
      isActive: _isActive,
      isVerified: _isVerified,
    );

    if (!mounted) return;
    setState(() => _saving = false);

    if (res['success'] == true) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(res['message']?.toString() ?? 'تم')),
      );
      Navigator.pop(context, true);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(res['message']?.toString() ?? 'فشل')),
      );
    }
  }

  Future<void> _delete() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.xl)),
        title: const Text('تأكيد الحذف'),
        content: Text(
            'هل أنت متأكد من حذف "${widget.user.name}" نهائياً؟\n\nسيتم حذف كل البيانات المرتبطة به.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('إلغاء'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style:
                TextButton.styleFrom(foregroundColor: AppColors.error),
            child: const Text('حذف نهائي'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    final res = await AdminService.deleteUser(widget.user.id);
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(res['message']?.toString() ?? 'تم')),
    );
    Navigator.pop(context, true);
  }

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    _password.dispose();
    _companyCode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: AppBar(
        title: Text(widget.user.name.isEmpty
            ? 'تفاصيل المستخدم'
            : widget.user.name),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        actions: [
          if (widget.user.id != 1)
            IconButton(
              icon: const Icon(Icons.delete_outline_rounded),
              onPressed: _delete,
            ),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // ==== Card: Avatar + status ====
                _headerCard(),
                const SizedBox(height: 16),

                // ==== Personal Info ====
                _sectionTitle('📋 المعلومات الشخصية'),
                const SizedBox(height: 10),
                AppTextField(
                  controller: _name,
                  label: 'الاسم',
                  icon: Icons.person_outline,
                  validator: (v) =>
                      (v == null || v.trim().isEmpty) ? 'مطلوب' : null,
                ),
                const SizedBox(height: 12),
                AppTextField(
                  controller: _phone,
                  label: 'رقم الهاتف',
                  icon: Icons.phone_android,
                  keyboardType: TextInputType.phone,
                  validator: (v) =>
                      (v == null || v.trim().length < 10) ? 'رقم غير صالح' : null,
                ),
                const SizedBox(height: 12),
                AppTextField(
                  controller: _password,
                  label: 'كلمة مرور جديدة (اتركها فارغة للإبقاء)',
                  icon: Icons.lock_outline,
                  obscure: _obscurePass,
                  suffix: IconButton(
                    icon: Icon(_obscurePass
                        ? Icons.visibility_off
                        : Icons.visibility),
                    onPressed: () =>
                        setState(() => _obscurePass = !_obscurePass),
                  ),
                ),

                const SizedBox(height: 20),
                _sectionTitle('🏢 الشركة والدور'),
                const SizedBox(height: 10),

                // ==== Company ====
                _buildCompanyDropdown(),

                const SizedBox(height: 12),

                // ==== Role ====
                DropdownButtonFormField<String>(
                  value: _role,
                  decoration: const InputDecoration(
                    labelText: 'الدور',
                    prefixIcon: Icon(Icons.badge_outlined),
                  ),
                  items: const [
                    DropdownMenuItem(value: 'user', child: Text('👤 مستخدم')),
                    DropdownMenuItem(value: 'admin', child: Text('👑 مدير')),
                  ],
                  onChanged: (v) => setState(() => _role = v ?? 'user'),
                ),

                const SizedBox(height: 20),
                _sectionTitle('⚙️ الحالة'),
                const SizedBox(height: 10),

                // ==== Status toggles ====
                _switchTile(
                  icon: Icons.toggle_on_rounded,
                  title: 'الحساب نشط',
                  value: _isActive,
                  color: AppColors.success,
                  onChanged: (v) => setState(() => _isActive = v),
                ),
                const SizedBox(height: 8),
                _switchTile(
                  icon: Icons.verified_rounded,
                  title: 'الحساب موثّق ✓',
                  value: _isVerified,
                  color: AppColors.info,
                  onChanged: (v) => setState(() => _isVerified = v),
                ),

                const SizedBox(height: 24),

                // ==== Save ====
                AppButton(
                  label: '💾 حفظ التغييرات',
                  icon: Icons.save_rounded,
                  loading: _saving,
                  onPressed: _save,
                ),

                const SizedBox(height: 12),

                // ==== Meta info ====
                _metaInfo(),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ============ Widgets ============

  Widget _headerCard() {
    final u = widget.user;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: u.isAdmin
              ? [AppColors.dashboard, const Color(0xFFE65100)]
              : [AppColors.primary, AppColors.primaryDark],
        ),
        borderRadius: BorderRadius.circular(AppRadius.xl),
      ),
      child: Row(
        children: [
          Container(
            width: 64, height: 64,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.2),
              shape: BoxShape.circle,
              border: Border.all(
                  color: Colors.white.withValues(alpha: 0.4), width: 2),
            ),
            alignment: Alignment.center,
            child: Text(
              u.initial,
              style: const TextStyle(
                  color: Colors.white,
                  fontSize: 28,
                  fontWeight: FontWeight.bold),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        u.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    if (u.isVerified) ...[
                      const SizedBox(width: 6),
                      const Icon(Icons.verified_rounded,
                          color: Colors.white, size: 20),
                    ],
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  '🆔 ${u.id}',
                  style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.85),
                      fontSize: 12),
                ),
                Text(
                  u.isActive ? '🟢 نشط' : '🔴 معطّل',
                  style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.9),
                      fontSize: 12),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _sectionTitle(String t) {
    return Text(t, style: AppTextStyles.h3);
  }

  Widget _buildCompanyDropdown() {
    if (_loadingCompanies) {
      return Container(
        height: 56,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: AppColors.surfaceAlt,
          borderRadius: BorderRadius.circular(AppRadius.md),
          border: Border.all(color: AppColors.border),
        ),
        child: const SizedBox(
          width: 22, height: 22,
          child: CircularProgressIndicator(strokeWidth: 2.4),
        ),
      );
    }

    final hasCurrent =
        _companies.any((c) => c.code == _companyCode.text.toUpperCase());

    return DropdownButtonFormField<String>(
      value: hasCurrent ? _companyCode.text.toUpperCase() : null,
      isExpanded: true,
      decoration: const InputDecoration(
        labelText: 'الشركة',
        prefixIcon: Icon(Icons.business_outlined),
      ),
      items: _companies
          .map((c) => DropdownMenuItem(
                value: c.code,
                child: Text('${c.name} (${c.code})',
                    overflow: TextOverflow.ellipsis),
              ))
          .toList(),
      onChanged: (v) {
        if (v != null) {
          setState(() => _companyCode.text = v);
        }
      },
    );
  }

  Widget _switchTile({
    required IconData icon,
    required String title,
    required bool value,
    required Color color,
    required ValueChanged<bool> onChanged,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: AppColors.border),
      ),
      child: SwitchListTile(
        value: value,
        onChanged: onChanged,
        activeColor: color,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
        secondary: Icon(icon, color: value ? color : AppColors.textHint),
        title: Text(title, style: AppTextStyles.title),
      ),
    );
  }

  Widget _metaInfo() {
    final u = widget.user;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surfaceAlt,
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('🔍 معلومات إضافية', style: AppTextStyles.title),
          const SizedBox(height: 8),
          _metaRow('تاريخ الإنشاء', u.createdAt ?? '—'),
          _metaRow('آخر دخول', u.lastLogin ?? '—'),
          _metaRow('الجهاز', u.deviceInfo ?? '—'),
          _metaRow('بصمة كلمة المرور',
              '${u.passwordHash.substring(0, u.passwordHash.length.clamp(0, 20))}...'),
        ],
      ),
    );
  }

  Widget _metaRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 110,
            child: Text(label,
                style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.textSecondary,
                    fontWeight: FontWeight.w600)),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(
                  fontSize: 12, color: AppColors.textPrimary),
            ),
          ),
        ],
      ),
    );
  }
}