import 'package:flutter/material.dart';
import '../core/session_manager.dart';
import '../services/settings_service_v2.dart';
import '../theme/app_colors.dart';
import '../theme/app_radius.dart';
import '../theme/app_text_styles.dart';
import '../widgets/common/app_button.dart';
import '../widgets/common/app_loader.dart';

class AdminSettingsScreen extends StatefulWidget {
  const AdminSettingsScreen({super.key});

  @override
  State<AdminSettingsScreen> createState() => _AdminSettingsScreenState();
}

class _AdminSettingsScreenState extends State<AdminSettingsScreen> {
  Map<String, dynamic> _settings = {};
  Map<String, dynamic> _defaults = {};
  Map<String, TextEditingController> _controllers = {};
  Map<String, bool> _booleans = {};

  bool _loading = true;
  bool _saving = false;

  final _boolKeys = [
    'video_allow_upload',
    'video_allow_camera',
    'app_maintenance',
    'allow_registration',
  ];

  final _intKeys = [
    'max_video_size_mb',
    'max_image_size_mb',
    'max_audio_size_mb',
    'max_file_size_mb',
    'posts_per_page',
    'post_max_chars',
    'post_max_media',
    'video_thumbnail_seconds',
    'min_password_length',
  ];

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    for (final c in _controllers.values) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _load() async {
    setState(() => _loading = true);

    final res = await SettingsServiceV2.fetchAllSettings();

    if (!mounted) return;

    if (res['success'] == true) {
      final settings = (res['settings'] as Map?)?.cast<String, dynamic>() ?? {};
      final defaults = (res['defaults'] as Map?)?.cast<String, dynamic>() ?? {};

      _controllers.forEach((_, c) => c.dispose());
      _controllers.clear();
      _booleans.clear();

      for (final k in _intKeys) {
        final value = settings[k]?['value']?.toString() ??
            defaults[k]?.toString() ??
            '0';
        _controllers[k] = TextEditingController(text: value);
      }

      for (final k in _boolKeys) {
        final value = settings[k]?['value']?.toString() ??
            defaults[k]?.toString() ??
            '0';
        _booleans[k] = value == '1';
      }

      setState(() {
        _settings = settings;
        _defaults = defaults;
        _loading = false;
      });
    } else {
      setState(() => _loading = false);
    }
  }

  Future<void> _save() async {
    final u = await SessionManager.getUser();
    if (u == null) return;

    setState(() => _saving = true);

    final Map<String, dynamic> toUpdate = {};

    for (final k in _intKeys) {
      toUpdate[k] = _controllers[k]?.text.trim() ?? '0';
    }
    for (final k in _boolKeys) {
      toUpdate[k] = (_booleans[k] == true) ? '1' : '0';
    }

    final res = await SettingsServiceV2.updateBulk(
      settings: toUpdate,
      userId: u['id'],
    );

    if (!mounted) return;
    setState(() => _saving = false);

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(res['message']?.toString() ?? 'تم'),
        behavior: SnackBarBehavior.floating,
      ),
    );

    if (res['success'] == true) _load();
  }

  Future<void> _resetAll() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.xl)),
        title: const Text('إعادة تعيين'),
        content: const Text('إرجاع جميع الإعدادات للقيم الافتراضية؟'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('إلغاء'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: AppColors.error),
            child: const Text('تعيين'),
          ),
        ],
      ),
    );
    if (ok != true) return;

    final u = await SessionManager.getUser();
    if (u == null) return;

    final res = await SettingsServiceV2.resetAll(userId: u['id']);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(res['message']?.toString() ?? 'تم')),
    );
    if (res['success'] == true) _load();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: AppBar(
        title: const Text('⚙️ إعدادات التطبيق'),
        backgroundColor: AppColors.primaryDark,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            tooltip: 'إعادة تعيين',
            icon: const Icon(Icons.restore_rounded),
            onPressed: _resetAll,
          ),
        ],
      ),
      body: _loading
          ? const AppLoader()
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                _section('📹 الفيديو والوسائط'),
                _intField('max_video_size_mb', 'حد الفيديو (MB)',
                    hint: '0 = غير محدود', icon: Icons.videocam_rounded),
                _intField('max_image_size_mb', 'حد الصورة (MB)',
                    icon: Icons.image_rounded),
                _intField('max_audio_size_mb', 'حد الصوت (MB)',
                    icon: Icons.audiotrack_rounded),
                _intField('max_file_size_mb', 'حد الملفات العامة (MB)',
                    icon: Icons.insert_drive_file_rounded),
                _switchField('video_allow_upload', 'السماح برفع الفيديو',
                    icon: Icons.cloud_upload_rounded),
                _switchField('video_allow_camera', 'السماح بتصوير الفيديو',
                    icon: Icons.videocam_rounded),
                _intField('video_thumbnail_seconds', 'ثانية أخذ thumbnail',
                    icon: Icons.image_outlined),

                const SizedBox(height: 16),
                _section('📱 المنشورات'),
                _intField('posts_per_page', 'منشورات/صفحة',
                    icon: Icons.list_rounded),
                _intField('post_max_chars', 'أقصى أحرف للمنشور',
                    icon: Icons.text_fields_rounded),
                _intField('post_max_media', 'أقصى عدد وسائط للمنشور',
                    icon: Icons.collections_rounded),

                const SizedBox(height: 16),
                _section('🔐 الأمان والتسجيل'),
                _intField('min_password_length', 'الحد الأدنى لكلمة المرور',
                    icon: Icons.password_rounded),
                _switchField('allow_registration', 'السماح بالتسجيل',
                    icon: Icons.person_add_rounded),

                const SizedBox(height: 16),
                _section('🚧 الصيانة'),
                _switchField('app_maintenance', 'وضع الصيانة',
                    icon: Icons.build_rounded, warning: true),

                const SizedBox(height: 24),
                AppButton(
                  label: '💾 حفظ جميع الإعدادات',
                  icon: Icons.save_rounded,
                  loading: _saving,
                  onPressed: _save,
                ),
                const SizedBox(height: 20),
              ],
            ),
    );
  }

  Widget _section(String title) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Container(
            width: 4, height: 20,
            decoration: BoxDecoration(
              color: AppColors.primary,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(width: 8),
          Text(title, style: AppTextStyles.h3.copyWith(fontSize: 15)),
        ],
      ),
    );
  }

  Widget _intField(String key, String label,
      {String? hint, IconData? icon}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextField(
        controller: _controllers[key],
        keyboardType: TextInputType.number,
        decoration: InputDecoration(
          labelText: label,
          hintText: hint,
          prefixIcon: icon != null ? Icon(icon) : null,
        ),
      ),
    );
  }

  Widget _switchField(String key, String label,
      {IconData? icon, bool warning = false}) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(
          color: warning
              ? AppColors.warning.withValues(alpha: 0.3)
              : AppColors.border,
        ),
      ),
      child: SwitchListTile(
        value: _booleans[key] ?? false,
        onChanged: (v) => setState(() => _booleans[key] = v),
        activeColor: warning ? AppColors.warning : AppColors.primary,
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
        secondary: icon != null
            ? Icon(icon,
                color: warning ? AppColors.warning : AppColors.primary)
            : null,
        title: Text(label, style: AppTextStyles.title),
      ),
    );
  }
}