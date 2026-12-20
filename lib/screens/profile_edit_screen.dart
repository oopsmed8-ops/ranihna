import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:cached_network_image/cached_network_image.dart';

import '../core/app_strings.dart';
import '../core/app_locale.dart';
import '../services/profile_service.dart';
import '../services/upload_service.dart';
import '../theme/app_colors.dart';
import '../theme/app_radius.dart';
import '../widgets/common/app_button.dart';
import '../widgets/common/app_text_field.dart';

import 'package:test_flutter/widgets/common/safe_row.dart';
class ProfileEditScreen extends StatefulWidget {
  final Map<String, dynamic> profile;

  const ProfileEditScreen({super.key, required this.profile});

  @override
  State<ProfileEditScreen> createState() => _ProfileEditScreenState();
}

class _ProfileEditScreenState extends State<ProfileEditScreen> {
  final _formKey = GlobalKey<FormState>();

  // ─── Controllers ───
  final _name = TextEditingController();
  final _phone = TextEditingController();
  final _email = TextEditingController();
  final _address = TextEditingController();
  final _profession = TextEditingController();
  final _workplace = TextEditingController();
  final _bio = TextEditingController();
  final _password = TextEditingController();

  String _accountType = '';
  File? _pickedAvatar;
  String _existingAvatarUrl = '';
  bool _saving = false;
  bool _obscurePass = true;

  @override
  void initState() {
    super.initState();
    _loadFromProfile();
  }

  // ============================================================
  // Theme helpers
  // ============================================================
  ColorScheme get _cs => Theme.of(context).colorScheme;
  bool get _isDark => Theme.of(context).brightness == Brightness.dark;
  Color get _textPrimary => _cs.onSurface;
  Color get _textSecondary => _cs.onSurfaceVariant;

  // ============================================================
  // Load data
  // ============================================================
  void _loadFromProfile() {
    final p = widget.profile;
    _name.text = p['name']?.toString() ?? '';
    _phone.text = p['phone']?.toString() ?? '';
    _email.text = p['email']?.toString() ?? '';
    _address.text = p['address']?.toString() ?? '';
    _profession.text = p['profession']?.toString() ?? '';
    _workplace.text = p['workplace']?.toString() ?? '';
    _bio.text = p['bio']?.toString() ?? '';
    _accountType = p['account_type']?.toString() ?? '';
    _existingAvatarUrl = p['avatar_url']?.toString() ?? '';
  }

  // ============================================================
  // Avatar Picker
  // ============================================================
  Future<void> _pickAvatar() async {
    showModalBottomSheet(
      context: context,
      backgroundColor: _cs.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 12),
            Text(
              AppStrings.t(
                'صورة الملف الشخصي',
                'Profile picture',
                'Photo de profil',
              ),
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w900,
                color: _textPrimary,
              ),
            ),
            const SizedBox(height: 8),
            ListTile(
              leading: Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: _cs.primary.withValues(alpha: .12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(Icons.camera_alt_rounded, color: _cs.primary),
              ),
              title: Text(AppStrings.t('الكاميرا', 'Camera', 'Appareil photo')),
              onTap: () {
                Navigator.pop(context);
                _pickImage(ImageSource.camera);
              },
            ),
            ListTile(
              leading: Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: _cs.tertiary.withValues(alpha: .12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(Icons.photo_library_rounded, color: _cs.tertiary),
              ),
              title: Text(AppStrings.t('معرض الصور', 'Gallery', 'Galerie')),
              onTap: () {
                Navigator.pop(context);
                _pickImage(ImageSource.gallery);
              },
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }

  Future<void> _pickImage(ImageSource source) async {
    try {
      final picked = await ImagePicker().pickImage(
        source: source,
        imageQuality: 75,
        maxWidth: 1200,
      );
      if (picked == null) return;
      setState(() => _pickedAvatar = File(picked.path));
    } catch (e) {
      _snack(e.toString());
    }
  }

  // ============================================================
  // Save
  // ============================================================
  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);

    // رفع الصورة إن وُجدت
    String? avatarUrl = _existingAvatarUrl;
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
            'Image upload failed',
            'Échec du téléchargement',
          ),
        );
        return;
      }
      avatarUrl = uploaded;
    }

    final res = await ProfileService.updateProfile(
      id: widget.profile['id'],
      name: _name.text.trim(),
      phone: _phone.text.trim(),
      password: _password.text.trim(),
      email: _email.text.trim(),
      address: _address.text.trim(),
      bio: _bio.text.trim(),
      profession: _profession.text.trim(),
      workplace: _workplace.text.trim(),
      avatarUrl: avatarUrl,
    );

    if (!mounted) return;
    setState(() => _saving = false);

    if (res['success'] == true) {
      _snack(
        AppStrings.t(
          'تم حفظ التغييرات',
          'Changes saved',
          'Modifications enregistrées',
        ),
      );
      Navigator.pop(context, true);
    } else {
      _snack(
        res['message']?.toString() ??
            AppStrings.t('فشل الحفظ', 'Save failed', 'Échec'),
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
  void dispose() {
    _name.dispose();
    _phone.dispose();
    _email.dispose();
    _address.dispose();
    _profession.dispose();
    _workplace.dispose();
    _bio.dispose();
    _password.dispose();
    super.dispose();
  }

  // ============================================================
  // Build
  // ============================================================
  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: AppLocaleController.instance.direction,
      child: Scaffold(
        backgroundColor: _cs.surface,
        appBar: AppBar(
          leading: const BackButton(),
          title: Text(
            AppStrings.t('تعديل الملف', 'Edit profile', 'Modifier le profil'),
            style: TextStyle(fontWeight: FontWeight.w900, color: _cs.onSurface),
          ),
          backgroundColor: _cs.surface,
          foregroundColor: _cs.onSurface,
          surfaceTintColor: Colors.transparent,
          elevation: 0,
          iconTheme: IconThemeData(color: _cs.onSurface),
          bottom: PreferredSize(
            preferredSize: const Size.fromHeight(1),
            child: Container(
              height: 1,
              color: _cs.outlineVariant.withValues(alpha: .4),
            ),
          ),
        ),
        body: SafeArea(
          child: Form(
            key: _formKey,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 20, 16, 32),
              children: [
                // ═══════ Avatar ═══════
                _buildAvatarPicker(),
                const SizedBox(height: 28),

                // ═══════ معلومات أساسية ═══════
                _sectionTitle(
                  AppStrings.t(
                    'معلومات أساسية',
                    'Basic information',
                    'Informations de base',
                  ),
                  Icons.person_rounded,
                ),
                const SizedBox(height: 12),

                AppTextField(
                  controller: _name,
                  label: AppStrings.t(
                    'الاسم الكامل',
                    'Full name',
                    'Nom complet',
                  ),
                  icon: Icons.person_outline,
                  validator: (v) => (v == null || v.trim().length < 3)
                      ? AppStrings.t(
                          'الاسم مطلوب',
                          'Name required',
                          'Nom requis',
                        )
                      : null,
                ),
                const SizedBox(height: 12),

                AppTextField(
                  controller: _phone,
                  label: AppStrings.t(
                    'رقم الهاتف',
                    'Phone number',
                    'Numéro de téléphone',
                  ),
                  icon: Icons.phone_android,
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

                AppTextField(
                  controller: _email,
                  label: AppStrings.t('البريد الإلكتروني', 'Email', 'Email'),
                  icon: Icons.email_outlined,
                  keyboardType: TextInputType.emailAddress,
                ),
                const SizedBox(height: 12),

                AppTextField(
                  controller: _address,
                  label: AppStrings.t('العنوان', 'Address', 'Adresse'),
                  icon: Icons.location_on_outlined,
                ),

                const SizedBox(height: 24),

                // ═══════ معلومات مهنية ═══════
                _sectionTitle(
                  AppStrings.t(
                    'معلومات مهنية',
                    'Professional information',
                    'Informations professionnelles',
                  ),
                  Icons.work_rounded,
                ),
                const SizedBox(height: 12),

                AppTextField(
                  controller: _profession,
                  label: AppStrings.t(
                    'التخصص / المهنة',
                    'Profession',
                    'Profession',
                  ),
                  icon: Icons.work_outline_rounded,
                ),
                const SizedBox(height: 12),

                AppTextField(
                  controller: _workplace,
                  label: AppStrings.t(
                    'مكان العمل',
                    'Workplace',
                    'Lieu de travail',
                  ),
                  icon: Icons.business_center_outlined,
                ),
                const SizedBox(height: 12),

                AppTextField(
                  controller: _bio,
                  label: AppStrings.t(
                    'نبذة عنك',
                    'About you',
                    'À propos de vous',
                  ),
                  icon: Icons.description_outlined,
                  maxLines: 3,
                ),

                const SizedBox(height: 24),

                // ═══════ الأمان ═══════
                _sectionTitle(
                  AppStrings.t('الأمان', 'Security', 'Sécurité'),
                  Icons.lock_rounded,
                ),
                const SizedBox(height: 12),

                AppTextField(
                  controller: _password,
                  label: AppStrings.t(
                    'كلمة مرور جديدة (اتركها فارغة للإبقاء)',
                    'New password (leave empty to keep)',
                    'Nouveau mot de passe (laisser vide)',
                  ),
                  icon: Icons.lock_outline,
                  obscure: _obscurePass,
                  suffix: IconButton(
                    icon: Icon(
                      _obscurePass ? Icons.visibility_off : Icons.visibility,
                    ),
                    onPressed: () =>
                        setState(() => _obscurePass = !_obscurePass),
                  ),
                ),

                const SizedBox(height: 32),

                // ═══════ Save Button ═══════
                AppButton(
                  label: AppStrings.t(
                    'حفظ التغييرات',
                    'Save changes',
                    'Enregistrer',
                  ),
                  icon: Icons.save_rounded,
                  loading: _saving,
                  onPressed: _save,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ============================================================
  // Avatar Picker UI
  // ============================================================
  Widget _buildAvatarPicker() {
    return Center(
      child: GestureDetector(
        onTap: _pickAvatar,
        child: Stack(
          children: [
            Container(
              width: 120,
              height: 120,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: _cs.surfaceContainerHighest,
                border: Border.all(
                  color: _cs.primary.withValues(alpha: 0.3),
                  width: 3,
                ),
              ),
              child: ClipOval(
                child: _pickedAvatar != null
                    ? Image.file(_pickedAvatar!, fit: BoxFit.cover)
                    : _existingAvatarUrl.isEmpty
                    ? Icon(
                        Icons.person_rounded,
                        size: 60,
                        color: _cs.onSurfaceVariant,
                      )
                    : CachedNetworkImage(
                        imageUrl: _existingAvatarUrl,
                        fit: BoxFit.cover,
                        placeholder: (_, __) => Container(
                          color: _cs.surfaceContainerHighest,
                          child: const Center(
                            child: SizedBox(
                              width: 24,
                              height: 24,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            ),
                          ),
                        ),
                        errorWidget: (_, __, ___) => Icon(
                          Icons.person_rounded,
                          size: 60,
                          color: _cs.onSurfaceVariant,
                        ),
                      ),
              ),
            ),
            Positioned(
              bottom: 0,
              right: 0,
              child: Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: _cs.primary,
                  shape: BoxShape.circle,
                  border: Border.all(color: _cs.surface, width: 3),
                ),
                child: Icon(
                  Icons.camera_alt_rounded,
                  color: _cs.onPrimary,
                  size: 18,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ============================================================
  // Section Title
  // ============================================================
  Widget _sectionTitle(String title, IconData icon) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: SafeRow(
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
      ),
    );
  }
}
