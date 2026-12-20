import 'dart:io';
import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:image_picker/image_picker.dart';
import '../core/app_strings.dart';
import '../core/app_locale.dart';
import '../models/account_type_model.dart';
import '../models/user_admin_model.dart';
import '../services/admin_service.dart';
import '../services/upload_service.dart';
import '../theme/app_colors.dart';
import '../theme/app_radius.dart';

import 'package:test_flutter/widgets/common/safe_row.dart';
class AdminUserDetailsScreen extends StatefulWidget {
  final UserAdminModel user;

  const AdminUserDetailsScreen({super.key, required this.user});

  @override
  State<AdminUserDetailsScreen> createState() => _AdminUserDetailsScreenState();
}

class _AdminUserDetailsScreenState extends State<AdminUserDetailsScreen> {
  final _formKey = GlobalKey<FormState>();

  final _name = TextEditingController();
  final _phone = TextEditingController();
  final _password = TextEditingController();
  final _email = TextEditingController();
  final _profession = TextEditingController();
  final _workplace = TextEditingController();
  final _address = TextEditingController();
  final _bio = TextEditingController();

  String _role = 'user';
  String _accountType = '';
  bool _isActive = true;
  bool _isVerified = false;
  bool _obscurePass = true;
  bool _saving = false;

  File? _pickedAvatar;
  String _existingAvatar = '';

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

  @override
  void initState() {
    super.initState();
    _load();
  }

  void _load() {
    final u = widget.user;
    _name.text = u.name;
    _phone.text = u.phone;
    _role = u.role;
    _isActive = u.isActive;
    _isVerified = u.isVerified;

    final d = u as dynamic;
    try {
      _email.text = d.email?.toString() ?? '';
      _profession.text = d.profession?.toString() ?? '';
      _workplace.text = d.workplace?.toString() ?? '';
      _address.text = d.address?.toString() ?? '';
      _bio.text = d.bio?.toString() ?? '';
      _accountType = d.accountType?.toString() ?? '';
      _existingAvatar = d.avatarUrl?.toString() ?? '';
    } catch (_) {}
  }

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    _password.dispose();
    _email.dispose();
    _profession.dispose();
    _workplace.dispose();
    _address.dispose();
    _bio.dispose();
    super.dispose();
  }

  // ============================================================
  // Avatar
  // ============================================================
  Future<void> _pickAvatar() async {
    showModalBottomSheet(
      context: context,
      backgroundColor: _surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: _cs.outlineVariant,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                AppStrings.t(
                  'صورة الملف الشخصي',
                  'Profile picture',
                  'Photo de profil',
                ),
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w900,
                  color: _textPrimary,
                ),
              ),
              const SizedBox(height: 16),
              ListTile(
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                leading: Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: _cs.primary.withValues(alpha: .12),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(
                    Icons.camera_alt_rounded,
                    color: _cs.primary,
                    size: 20,
                  ),
                ),
                title: Text(
                  AppStrings.t('الكاميرا', 'Camera', 'Appareil photo'),
                ),
                onTap: () {
                  Navigator.pop(context);
                  _pickImage(ImageSource.camera);
                },
              ),
              ListTile(
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                leading: Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: _cs.tertiary.withValues(alpha: .12),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(
                    Icons.photo_library_rounded,
                    color: _cs.tertiary,
                    size: 20,
                  ),
                ),
                title: Text(AppStrings.t('معرض الصور', 'Gallery', 'Galerie')),
                onTap: () {
                  Navigator.pop(context);
                  _pickImage(ImageSource.gallery);
                },
              ),
              if (_existingAvatar.isNotEmpty || _pickedAvatar != null)
                ListTile(
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  leading: Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: _cs.error.withValues(alpha: .12),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(
                      Icons.delete_rounded,
                      color: _cs.error,
                      size: 20,
                    ),
                  ),
                  title: Text(
                    AppStrings.t('حذف الصورة', 'Delete', 'Supprimer'),
                    style: TextStyle(color: _cs.error),
                  ),
                  onTap: () {
                    Navigator.pop(context);
                    setState(() {
                      _pickedAvatar = null;
                      _existingAvatar = '';
                    });
                  },
                ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _pickImage(ImageSource source) async {
    try {
      final picked = await ImagePicker().pickImage(
        source: source,
        imageQuality: 75,
        maxWidth: 1000,
      );
      if (picked == null) return;
      setState(() => _pickedAvatar = File(picked.path));
    } catch (e) {
      _snack(e.toString(), isError: true);
    }
  }

  // ============================================================
  // Save
  // ============================================================
  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);

    String? newAvatar;
    if (_pickedAvatar != null) {
      final uploaded = await UploadService.uploadImage(
        file: _pickedAvatar!,
        type: 'profile',
      );
      if (uploaded == null) {
        if (!mounted) return;
        setState(() => _saving = false);
        _snack(
          AppStrings.t(
            'فشل رفع الصورة',
            'Failed to upload image',
            'Échec du téléchargement',
          ),
          isError: true,
        );
        return;
      }
      newAvatar = uploaded;
    }

    final res = await AdminService.updateUser(
      id: widget.user.id,
      name: _name.text.trim(),
      phone: _phone.text.trim(),
      password: _password.text.trim().isEmpty ? null : _password.text.trim(),
      companyCode: null,
      role: _role,
      isActive: _isActive,
      isVerified: _isVerified,
    );

    if (!mounted) return;
    setState(() => _saving = false);

    if (res['success'] == true) {
      _snack(AppStrings.t('تم الحفظ', 'Saved', 'Enregistré'));
      Navigator.pop(context, true);
    } else {
      _snack(
        res['message']?.toString() ??
            AppStrings.t('فشل الحفظ', 'Failed', 'Échec'),
        isError: true,
      );
    }
  }

  Future<void> _delete() async {
    final ok = await _confirm(
      AppStrings.t('تأكيد الحذف', 'Confirm delete', 'Confirmer'),
      AppStrings.t(
        'حذف "${widget.user.name}" نهائياً؟\n\n'
            'سيتم حذف كل البيانات المرتبطة به.',
        'Delete "${widget.user.name}" permanently?\n\n'
            'All related data will be removed.',
        'Supprimer "${widget.user.name}" définitivement ?\n\n'
            'Toutes les données associées seront supprimées.',
      ),
      confirmText: AppStrings.t('حذف', 'Delete', 'Supprimer'),
      confirmColor: _cs.error,
    );
    if (!ok) return;

    final res = await AdminService.deleteUser(widget.user.id);
    if (!mounted) return;

    _snack(res['message']?.toString() ?? '');
    if (res['success'] == true) Navigator.pop(context, true);
  }

  // ============================================================
  // Build
  // ============================================================
  @override
  Widget build(BuildContext context) {
    final u = widget.user;

    return Directionality(
      textDirection: AppLocaleController.instance.direction,
      child: Scaffold(
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        appBar: AppBar(
          leading: const BackButton(),
          title: Text(
            u.name.isEmpty
                ? AppStrings.t('تفاصيل المستخدم', 'User details', 'Détails')
                : u.name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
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
            if (u.id != 1)
              IconButton(
                tooltip: AppStrings.t('حذف', 'Delete', 'Supprimer'),
                onPressed: _delete,
                icon: Icon(Icons.delete_outline_rounded, color: _cs.error),
              ),
          ],
        ),
        body: SafeArea(
          child: Form(
            key: _formKey,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
              children: [
                _headerCard(u),
                const SizedBox(height: 20),

                _sectionTitle(
                  Icons.person_rounded,
                  AppStrings.t(
                    'المعلومات الشخصية',
                    'Personal info',
                    'Informations',
                  ),
                ),
                const SizedBox(height: 10),
                _field(
                  controller: _name,
                  label: AppStrings.t(
                    'الاسم الكامل',
                    'Full name',
                    'Nom complet',
                  ),
                  icon: Icons.person_outline_rounded,
                  validator: (v) => (v == null || v.trim().isEmpty)
                      ? AppStrings.t('مطلوب', 'Required', 'Requis')
                      : null,
                ),
                const SizedBox(height: 12),
                _field(
                  controller: _phone,
                  label: AppStrings.t(
                    'رقم الهاتف',
                    'Phone number',
                    'Téléphone',
                  ),
                  icon: Icons.phone_android_rounded,
                  keyboardType: TextInputType.phone,
                  validator: (v) => (v == null || v.trim().length < 10)
                      ? AppStrings.t(
                          'رقم غير صالح',
                          'Invalid number',
                          'Numéro invalide',
                        )
                      : null,
                ),
                const SizedBox(height: 12),
                _field(
                  controller: _email,
                  label: AppStrings.t('البريد الإلكتروني', 'Email', 'E-mail'),
                  icon: Icons.email_outlined,
                  keyboardType: TextInputType.emailAddress,
                ),
                const SizedBox(height: 12),
                _field(
                  controller: _password,
                  label: AppStrings.t(
                    'كلمة مرور جديدة',
                    'New password',
                    'Nouveau mot de passe',
                  ),
                  hint: AppStrings.t(
                    'اتركها فارغة للإبقاء',
                    'Leave empty to keep',
                    'Laisser vide pour garder',
                  ),
                  icon: Icons.lock_outline_rounded,
                  obscure: _obscurePass,
                  suffix: IconButton(
                    icon: Icon(
                      _obscurePass
                          ? Icons.visibility_off_outlined
                          : Icons.visibility_outlined,
                      size: 20,
                    ),
                    onPressed: () =>
                        setState(() => _obscurePass = !_obscurePass),
                  ),
                ),

                const SizedBox(height: 24),

                _sectionTitle(
                  Icons.work_rounded,
                  AppStrings.t(
                    'المعلومات المهنية',
                    'Professional info',
                    'Professionnel',
                  ),
                ),
                const SizedBox(height: 10),
                _field(
                  controller: _profession,
                  label: AppStrings.t('المهنة', 'Profession', 'Profession'),
                  icon: Icons.work_outline_rounded,
                ),
                const SizedBox(height: 12),
                _field(
                  controller: _workplace,
                  label: AppStrings.t(
                    'مكان العمل',
                    'Workplace',
                    'Lieu de travail',
                  ),
                  icon: Icons.business_center_outlined,
                ),
                const SizedBox(height: 12),
                _field(
                  controller: _address,
                  label: AppStrings.t('العنوان', 'Address', 'Adresse'),
                  icon: Icons.location_on_outlined,
                ),
                const SizedBox(height: 12),
                _field(
                  controller: _bio,
                  label: AppStrings.t('نبذة', 'Bio', 'Biographie'),
                  icon: Icons.description_outlined,
                  maxLines: 3,
                ),

                const SizedBox(height: 24),

                _sectionTitle(
                  Icons.shield_rounded,
                  AppStrings.t('إعدادات الحساب', 'Account settings', 'Compte'),
                ),
                const SizedBox(height: 10),

                _dropdown<String>(
                  label: AppStrings.t('الدور', 'Role', 'Rôle'),
                  icon: Icons.badge_outlined,
                  value: _role,
                  items: [
                    DropdownMenuItem(
                      value: 'user',
                      child: Text(
                        AppStrings.t('مستخدم', 'User', 'Utilisateur'),
                      ),
                    ),
                    DropdownMenuItem(
                      value: 'admin',
                      child: Text(
                        AppStrings.t('مدير', 'Admin', 'Administrateur'),
                      ),
                    ),
                  ],
                  onChanged: (v) => setState(() => _role = v ?? 'user'),
                ),
                const SizedBox(height: 12),

                _dropdown<String>(
                  label: AppStrings.t(
                    'نوع الحساب',
                    'Account type',
                    'Type de compte',
                  ),
                  icon: Icons.category_outlined,
                  value: _accountType,
                  items: [
                    DropdownMenuItem(
                      value: '',
                      child: Text(AppStrings.t('لا شيء', 'None', 'Aucun')),
                    ),
                    ...kAccountTypes
                        .where((t) => t.key.isNotEmpty)
                        .map(
                          (t) => DropdownMenuItem(
                            value: t.key,
                            child: Text(t.label),
                          ),
                        ),
                  ],
                  onChanged: (v) => setState(() => _accountType = v ?? ''),
                ),

                const SizedBox(height: 14),

                _switchTile(
                  icon: Icons.toggle_on_rounded,
                  title: AppStrings.t(
                    'الحساب نشط',
                    'Account active',
                    'Compte actif',
                  ),
                  subtitle: _isActive
                      ? AppStrings.t(
                          'يستطيع تسجيل الدخول',
                          'Can sign in',
                          'Peut se connecter',
                        )
                      : AppStrings.t(
                          'معطّل حالياً',
                          'Currently disabled',
                          'Actuellement désactivé',
                        ),
                  value: _isActive,
                  color: _isDark ? const Color(0xFF81C784) : AppColors.success,
                  onChanged: (v) => setState(() => _isActive = v),
                ),
                const SizedBox(height: 8),
                _switchTile(
                  icon: Icons.verified_rounded,
                  title: AppStrings.t(
                    'حساب موثّق',
                    'Verified account',
                    'Compte vérifié',
                  ),
                  subtitle: _isVerified
                      ? AppStrings.t(
                          'يظهر علامة التوثيق',
                          'Shows verification badge',
                          'Affiche le badge',
                        )
                      : AppStrings.t(
                          'غير موثّق',
                          'Not verified',
                          'Non vérifié',
                        ),
                  value: _isVerified,
                  color: _isDark ? const Color(0xFF64B5F6) : AppColors.info,
                  onChanged: (v) => setState(() => _isVerified = v),
                ),

                const SizedBox(height: 24),

                SizedBox(
                  height: 54,
                  child: ElevatedButton.icon(
                    onPressed: _saving ? null : _save,
                    icon: _saving
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2.5,
                              color: Colors.white,
                            ),
                          )
                        : const Icon(Icons.save_rounded),
                    label: Text(
                      _saving
                          ? AppStrings.t(
                              'جاري الحفظ...',
                              'Saving...',
                              'Enregistrement...',
                            )
                          : AppStrings.t(
                              'حفظ التغييرات',
                              'Save changes',
                              'Enregistrer',
                            ),
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _cs.primary,
                      foregroundColor: _cs.onPrimary,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(AppRadius.md),
                      ),
                    ),
                  ),
                ),

                const SizedBox(height: 24),

                _metaCard(u),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ============================================================
  // Header Card
  // ============================================================
  Widget _headerCard(UserAdminModel u) {
    final isAdmin = u.isAdmin;
    final accentColor = isAdmin
        ? (_isDark ? const Color(0xFFBA68C8) : AppColors.processing)
        : _cs.primary;

    final avatar = _pickedAvatar != null
        ? null
        : (_existingAvatar.isNotEmpty ? _existingAvatar : null);

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: _isDark
              ? [
                  accentColor.withValues(alpha: .18),
                  _surfaceAlt.withValues(alpha: .65),
                ]
              : [
                  accentColor.withValues(alpha: .12),
                  _surfaceAlt.withValues(alpha: .85),
                ],
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: accentColor.withValues(alpha: _isDark ? .35 : .22),
        ),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Stack(
                children: [
                  Container(
                    width: 84,
                    height: 84,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: accentColor.withValues(alpha: .15),
                      border: Border.all(
                        color: accentColor.withValues(alpha: .4),
                        width: 2.5,
                      ),
                      image: _pickedAvatar != null
                          ? DecorationImage(
                              image: FileImage(_pickedAvatar!),
                              fit: BoxFit.cover,
                            )
                          : (avatar != null
                                ? DecorationImage(
                                    image: CachedNetworkImageProvider(avatar),
                                    fit: BoxFit.cover,
                                    onError: (_, __) {},
                                  )
                                : null),
                    ),
                    child: (_pickedAvatar == null && avatar == null)
                        ? Center(
                            child: Text(
                              u.initial,
                              style: TextStyle(
                                color: accentColor,
                                fontSize: 34,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                          )
                        : null,
                  ),
                  Positioned(
                    bottom: 0,
                    right: 0,
                    child: GestureDetector(
                      onTap: _pickAvatar,
                      child: Container(
                        width: 30,
                        height: 30,
                        decoration: BoxDecoration(
                          color: _cs.primary,
                          shape: BoxShape.circle,
                          border: Border.all(color: _surface, width: 2),
                        ),
                        child: Icon(
                          Icons.camera_alt_rounded,
                          color: _cs.onPrimary,
                          size: 15,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            u.name.isEmpty ? '—' : u.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w900,
                              color: _textPrimary,
                            ),
                          ),
                        ),
                        if (u.isVerified) ...[
                          const SizedBox(width: 5),
                          Icon(
                            Icons.verified_rounded,
                            color: _isDark
                                ? const Color(0xFF64B5F6)
                                : AppColors.info,
                            size: 18,
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 6),
                    if (isAdmin)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: accentColor.withValues(alpha: .15),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          AppStrings.t('مدير', 'Admin', 'Administrateur'),
                          style: TextStyle(
                            color: accentColor,
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    const SizedBox(height: 6),
                    SafeRow(
                      children: [
                        Icon(
                          Icons.circle,
                          size: 9,
                          color: u.isActive
                              ? (_isDark
                                    ? const Color(0xFF81C784)
                                    : AppColors.success)
                              : _textHint,
                        ),
                        const SizedBox(width: 5),
                        Text(
                          u.isActive
                              ? AppStrings.t('نشط الآن', 'Active', 'Actif')
                              : AppStrings.t('معطّل', 'Disabled', 'Désactivé'),
                          style: TextStyle(
                            color: u.isActive
                                ? (_isDark
                                      ? const Color(0xFF81C784)
                                      : AppColors.success)
                                : _textHint,
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Divider(color: _cs.outlineVariant.withValues(alpha: .4)),
          const SizedBox(height: 10),
          Row(
            children: [_idChip(AppStrings.t('المعرف', 'ID', 'ID'), '#${u.id}')],
          ),
        ],
      ),
    );
  }

  Widget _idChip(String label, String value) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: _surfaceAlt.withValues(alpha: .7),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Flexible(child: Text(
            '$label: ', maxLines: 1, overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: _textHint,
              fontSize: 11,
              fontWeight: FontWeight.w700,
            ),
          )),
          Flexible(child: Text(
            value, maxLines: 1, overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: _textPrimary,
              fontSize: 12,
              fontWeight: FontWeight.w900,
              letterSpacing: .5,
            ),
          )),
        ],
      ),
    );
  }

  // ============================================================
  // Section Title
  // ============================================================
  Widget _sectionTitle(IconData icon, String title) {
    return SafeRow(
      children: [
        Container(
          width: 4,
          height: 18,
          decoration: BoxDecoration(
            color: _cs.primary,
            borderRadius: BorderRadius.circular(2),
          ),
        ),
        const SizedBox(width: 8),
        Icon(icon, size: 16, color: _cs.primary),
        const SizedBox(width: 6),
        Text(
          title,
          style: TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w900,
            color: _textPrimary,
          ),
        ),
      ],
    );
  }

  // ============================================================
  // Field
  // ============================================================
  Widget _field({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    String? hint,
    int maxLines = 1,
    bool obscure = false,
    Widget? suffix,
    TextInputType? keyboardType,
    String? Function(String?)? validator,
  }) {
    return TextFormField(
      controller: controller,
      maxLines: obscure ? 1 : maxLines,
      obscureText: obscure,
      keyboardType: keyboardType,
      validator: validator,
      textDirection: AppLocaleController.instance.direction,
      style: TextStyle(
        color: _textPrimary,
        fontSize: 14,
        fontWeight: FontWeight.w600,
      ),
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        labelStyle: TextStyle(
          color: _textSecondary,
          fontSize: 12.5,
          fontWeight: FontWeight.w600,
        ),
        floatingLabelStyle: TextStyle(
          color: _cs.primary,
          fontSize: 12.5,
          fontWeight: FontWeight.w800,
        ),
        hintStyle: TextStyle(color: _textHint, fontSize: 12),
        prefixIcon: Icon(icon, color: _textHint, size: 20),
        suffixIcon: suffix,
        filled: true,
        fillColor: _surfaceAlt,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 14,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: _border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: _cs.primary, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: _cs.error.withValues(alpha: .8)),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: _cs.error, width: 1.5),
        ),
      ),
    );
  }

  Widget _dropdown<T>({
    required String label,
    required IconData icon,
    required T value,
    required List<DropdownMenuItem<T>> items,
    required ValueChanged<T?> onChanged,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: _surfaceAlt,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: _border),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
      child: Row(
        children: [
          Icon(icon, color: _textHint, size: 20),
          const SizedBox(width: 12),
          Expanded(
            child: DropdownButtonHideUnderline(
              child: DropdownButton<T>(
                value: value,
                isExpanded: true,
                dropdownColor: _surface,
                borderRadius: BorderRadius.circular(14),
                icon: Icon(Icons.expand_more_rounded, color: _textHint),
                hint: Text(
                  label,
                  style: TextStyle(
                    color: _textSecondary,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                items: items,
                onChanged: onChanged,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _switchTile({
    required IconData icon,
    required String title,
    required String subtitle,
    required bool value,
    required Color color,
    required ValueChanged<bool> onChanged,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: _surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: value ? color.withValues(alpha: .35) : _border,
          width: value ? 1.3 : 1,
        ),
      ),
      child: SwitchListTile(
        value: value,
        onChanged: onChanged,
        activeColor: color,
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        secondary: Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: color.withValues(alpha: .12),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(icon, color: color, size: 20),
        ),
        title: Text(
          title,
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w800,
            color: _textPrimary,
          ),
        ),
        subtitle: Text(
          subtitle,
          style: TextStyle(fontSize: 11.5, color: _textHint),
        ),
      ),
    );
  }

  // ============================================================
  // Meta Card
  // ============================================================
  Widget _metaCard(UserAdminModel u) {
    final d = u as dynamic;
    final createdAt = u.createdAt ?? '';
    final lastLogin = u.lastLogin ?? '';
    final deviceInfo = u.deviceInfo ?? '';

    String passwordHash = '';
    try {
      passwordHash = d.passwordHash?.toString() ?? '';
      if (passwordHash.length > 20) {
        passwordHash = '${passwordHash.substring(0, 20)}…';
      }
    } catch (_) {}

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _surfaceAlt.withValues(alpha: .6),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SafeRow(
            children: [
              Icon(Icons.info_outline_rounded, size: 16, color: _textSecondary),
              const SizedBox(width: 6),
              Text(
                AppStrings.t('معلومات إضافية', 'Extra info', 'Informations'),
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                  color: _textSecondary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (createdAt.isNotEmpty)
            _metaRow(
              AppStrings.t('تاريخ الإنشاء', 'Created at', 'Créé le'),
              _formatDate(createdAt),
            ),
          if (lastLogin.isNotEmpty)
            _metaRow(
              AppStrings.t('آخر دخول', 'Last login', 'Dernière connexion'),
              _formatDate(lastLogin),
            ),
          if (deviceInfo.isNotEmpty)
            _metaRow(AppStrings.t('الجهاز', 'Device', 'Appareil'), deviceInfo),
          if (passwordHash.isNotEmpty)
            _metaRow(
              AppStrings.t('بصمة كلمة المرور', 'Password hash', 'Hachage'),
              passwordHash,
            ),
        ],
      ),
    );
  }

  Widget _metaRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 130,
            child: Text(
              label,
              style: TextStyle(
                fontSize: 12,
                color: _textHint,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value.isEmpty ? '—' : value,
              style: TextStyle(
                fontSize: 12.5,
                color: _textPrimary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ============================================================
  String _formatDate(String raw) {
    if (raw.isEmpty) return '—';
    try {
      final d = DateTime.parse(raw.replaceFirst(' ', 'T'));
      return '${d.day}/${d.month}/${d.year} • '
          '${d.hour.toString().padLeft(2, '0')}:'
          '${d.minute.toString().padLeft(2, '0')}';
    } catch (_) {
      return raw;
    }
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

  void _snack(String msg, {bool isError = false}) {
    if (!mounted || msg.isEmpty) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        behavior: SnackBarBehavior.floating,
        backgroundColor: isError ? _cs.error : null,
      ),
    );
  }
}
