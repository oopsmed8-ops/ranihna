import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../models/company_model.dart';
import '../services/company_service.dart';
import '../services/profile_service.dart';
import '../services/upload_service.dart';
import '../theme/app_colors.dart';
import '../theme/app_radius.dart';
import '../theme/app_text_styles.dart';
import '../widgets/common/app_button.dart';
import '../widgets/common/app_text_field.dart';

class ProfileEditScreen extends StatefulWidget {
  final Map<String, dynamic> profile;

  const ProfileEditScreen({super.key, required this.profile});

  @override
  State<ProfileEditScreen> createState() => _ProfileEditScreenState();
}

class _ProfileEditScreenState extends State<ProfileEditScreen> {
  final _formKey = GlobalKey<FormState>();

  final _name = TextEditingController();
  final _phone = TextEditingController();
  final _email = TextEditingController();
  final _address = TextEditingController();
  final _profession = TextEditingController();
  final _workplace = TextEditingController();
  final _bio = TextEditingController();
  final _password = TextEditingController();

  String _companyCode = '';
  File? _pickedAvatar;
  String _existingAvatarUrl = '';
  bool _saving = false;
  bool _obscurePass = true;

  List<CompanyModel> _companies = [];

  @override
  void initState() {
    super.initState();
    _loadFromProfile();
    _loadCompanies();
  }

  void _loadFromProfile() {
    final p = widget.profile;
    _name.text = p['name']?.toString() ?? '';
    _phone.text = p['phone']?.toString() ?? '';
    _email.text = p['email']?.toString() ?? '';
    _address.text = p['address']?.toString() ?? '';
    _profession.text = p['profession']?.toString() ?? '';
    _workplace.text = p['workplace']?.toString() ?? '';
    _bio.text = p['bio']?.toString() ?? '';
    _companyCode = p['company_code']?.toString() ?? '';
    _existingAvatarUrl = p['avatar_url']?.toString() ?? '';
  }

  Future<void> _loadCompanies() async {
    final list = await CompanyService.fetchCompanies();
    if (!mounted) return;
    setState(() => _companies = list);
  }

  Future<void> _pickAvatar() async {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 12),
            const Text('صورة الملف الشخصي', style: AppTextStyles.h3),
            const SizedBox(height: 8),
            ListTile(
              leading: const Icon(Icons.camera_alt_rounded,
                  color: AppColors.primary),
              title: const Text('📷 الكاميرا'),
              onTap: () {
                Navigator.pop(context);
                _pickImage(ImageSource.camera);
              },
            ),
            ListTile(
              leading: const Icon(Icons.photo_library_rounded,
                  color: AppColors.store),
              title: const Text('🖼️ معرض الصور'),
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
      _snack('❌ ${e.toString()}');
    }
  }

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
        _snack('❌ فشل رفع الصورة');
        return;
      }
      avatarUrl = uploaded;
    }

    final res = await ProfileService.updateProfile(
      id: widget.profile['id'],
      name: _name.text.trim(),
      phone: _phone.text.trim(),
      password: _password.text.trim(),
      companyCode: _companyCode,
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
      _snack('✅ تم حفظ التغييرات');
      Navigator.pop(context, true);
    } else {
      _snack('❌ ${res['message'] ?? 'فشل الحفظ'}');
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: AppBar(
        title: const Text('✏️ تعديل الملف'),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Avatar
                _buildAvatarPicker(),
                const SizedBox(height: 20),

                // Section: معلومات أساسية
                _sectionTitle('📋 معلومات أساسية'),
                const SizedBox(height: 10),
                AppTextField(
                  controller: _name,
                  label: 'الاسم الكامل',
                  icon: Icons.person_outline,
                  validator: (v) =>
                      (v == null || v.trim().length < 3) ? 'الاسم مطلوب' : null,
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
                  controller: _email,
                  label: 'البريد الإلكتروني',
                  icon: Icons.email_outlined,
                  keyboardType: TextInputType.emailAddress,
                ),
                const SizedBox(height: 12),
                _buildCompanyDropdown(),
                const SizedBox(height: 20),

                // Section: معلومات مهنية
                _sectionTitle('💼 معلومات مهنية'),
                const SizedBox(height: 10),
                AppTextField(
                  controller: _profession,
                  label: 'التخصص / المهنة',
                  icon: Icons.work_outline_rounded,
                ),
                const SizedBox(height: 12),
                AppTextField(
                  controller: _workplace,
                  label: 'مكان العمل',
                  icon: Icons.business_center_outlined,
                ),
                const SizedBox(height: 12),
                AppTextField(
                  controller: _address,
                  label: 'العنوان',
                  icon: Icons.location_on_outlined,
                ),
                const SizedBox(height: 12),
                AppTextField(
                  controller: _bio,
                  label: 'نبذة عنك',
                  icon: Icons.description_outlined,
                  maxLines: 3,
                ),
                const SizedBox(height: 20),

                // Section: الأمان
                _sectionTitle('🔒 الأمان'),
                const SizedBox(height: 10),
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
                const SizedBox(height: 24),

                // Save
                AppButton(
                  label: '💾 حفظ التغييرات',
                  icon: Icons.save_rounded,
                  loading: _saving,
                  onPressed: _save,
                ),
                const SizedBox(height: 20),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _sectionTitle(String t) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: Text(t, style: AppTextStyles.h3.copyWith(fontSize: 15)),
    );
  }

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
                color: AppColors.surfaceAlt,
                border: Border.all(
                  color: AppColors.primary.withValues(alpha: 0.3),
                  width: 3,
                ),
              ),
              child: ClipOval(
                child: _pickedAvatar != null
                    ? Image.file(_pickedAvatar!, fit: BoxFit.cover)
                    : _existingAvatarUrl.isEmpty
                        ? Icon(Icons.person_rounded,
                            size: 60, color: AppColors.textHint)
                        : CachedNetworkImage(
                            imageUrl: _existingAvatarUrl,
                            fit: BoxFit.cover,
                            errorWidget: (_, __, ___) => Icon(
                              Icons.person_rounded,
                              size: 60,
                              color: AppColors.textHint,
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
                  color: AppColors.primary,
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white, width: 2),
                ),
                child: const Icon(Icons.camera_alt_rounded,
                    color: Colors.white, size: 18),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCompanyDropdown() {
    final hasCurrent =
        _companies.any((c) => c.code == _companyCode.toUpperCase());
    return DropdownButtonFormField<String>(
      value: hasCurrent ? _companyCode.toUpperCase() : null,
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
        if (v != null) setState(() => _companyCode = v);
      },
    );
  }
}