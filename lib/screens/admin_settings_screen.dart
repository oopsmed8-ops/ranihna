import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../core/app_strings.dart';
import '../core/app_locale.dart';
import '../core/session_manager.dart';
import '../services/settings_service_v2.dart';
import '../services/notification_center_service.dart';
import '../theme/app_radius.dart';
import '../widgets/common/app_button.dart';
import '../widgets/common/app_loader.dart';

import 'package:test_flutter/widgets/common/safe_row.dart';
class AdminSettingsScreen extends StatefulWidget {
  const AdminSettingsScreen({super.key});

  @override
  State<AdminSettingsScreen> createState() => _AdminSettingsScreenState();
}

class _AdminSettingsScreenState extends State<AdminSettingsScreen> {
  // ============================================================
  Map<String, dynamic> _settings = {};
  Map<String, dynamic> _defaults = {};
  final Map<String, TextEditingController> _controllers = {};
  final Map<String, bool> _booleans = {};

  bool _loading = true;
  bool _saving = false;
  bool _adminFloatingVisible = true;

  // ============================================================
  // Color helpers
  // ============================================================
  ColorScheme get _cs => Theme.of(context).colorScheme;
  bool get _isDark => Theme.of(context).brightness == Brightness.dark;

  // ============================================================
  // Countries
  // ============================================================
  static const List<Map<String, String>> _countries = [
    {
      'code': 'DZ',
      'name': 'الجزائر',
      'nameEn': 'Algeria',
      'nameFr': 'Algérie',
      'flag': '🇩🇿',
      'intl': '+213',
      'local_zero': '0',
      'default_prefixes': '5,6,7',
      'default_length': '9',
    },
    {
      'code': 'MA',
      'name': 'المغرب',
      'nameEn': 'Morocco',
      'nameFr': 'Maroc',
      'flag': '🇲🇦',
      'intl': '+212',
      'local_zero': '0',
      'default_prefixes': '5,6,7',
      'default_length': '9',
    },
    {
      'code': 'TN',
      'name': 'تونس',
      'nameEn': 'Tunisia',
      'nameFr': 'Tunisie',
      'flag': '🇹🇳',
      'intl': '+216',
      'local_zero': '',
      'default_prefixes': '2,4,5,9',
      'default_length': '8',
    },
    {
      'code': 'EG',
      'name': 'مصر',
      'nameEn': 'Egypt',
      'nameFr': 'Égypte',
      'flag': '🇪🇬',
      'intl': '+20',
      'local_zero': '0',
      'default_prefixes': '1',
      'default_length': '10',
    },
    {
      'code': 'SA',
      'name': 'السعودية',
      'nameEn': 'Saudi Arabia',
      'nameFr': 'Arabie Saoudite',
      'flag': '🇸🇦',
      'intl': '+966',
      'local_zero': '0',
      'default_prefixes': '5',
      'default_length': '9',
    },
    {
      'code': 'AE',
      'name': 'الإمارات',
      'nameEn': 'UAE',
      'nameFr': 'Émirats',
      'flag': '🇦🇪',
      'intl': '+971',
      'local_zero': '0',
      'default_prefixes': '5',
      'default_length': '9',
    },
    {
      'code': 'FR',
      'name': 'فرنسا',
      'nameEn': 'France',
      'nameFr': 'France',
      'flag': '🇫🇷',
      'intl': '+33',
      'local_zero': '0',
      'default_prefixes': '6,7',
      'default_length': '9',
    },
    {
      'code': 'TR',
      'name': 'تركيا',
      'nameEn': 'Turkey',
      'nameFr': 'Turquie',
      'flag': '🇹🇷',
      'intl': '+90',
      'local_zero': '0',
      'default_prefixes': '5',
      'default_length': '10',
    },
    {
      'code': 'US',
      'name': 'الولايات المتحدة',
      'nameEn': 'United States',
      'nameFr': 'États-Unis',
      'flag': '🇺🇸',
      'intl': '+1',
      'local_zero': '',
      'default_prefixes': '',
      'default_length': '10',
    },
    {
      'code': 'GB',
      'name': 'بريطانيا',
      'nameEn': 'United Kingdom',
      'nameFr': 'Royaume-Uni',
      'flag': '🇬🇧',
      'intl': '+44',
      'local_zero': '0',
      'default_prefixes': '7',
      'default_length': '10',
    },
    {
      'code': 'CUSTOM',
      'name': 'مخصص',
      'nameEn': 'Custom',
      'nameFr': 'Personnalisé',
      'flag': '🌍',
      'intl': '+000',
      'local_zero': '',
      'default_prefixes': '',
      'default_length': '10',
    },
  ];

  // ============================================================
  // Keys
  // ============================================================
  final _boolKeys = [
    'video_allow_upload',
    'video_allow_camera',
    'app_maintenance',
    'allow_registration',
    'signup_password_require_digit',
    'signup_password_require_letter',
    'signup_password_require_special',
    'signup_phone_allow_plus',
    'signup_phone_allow_double_zero',
    'security_enable_ip_block',
    'security_enable_phone_block',
    'payment_require_receipt',
    'notification_reminder_enabled',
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
    'repair_request_max_images',
    'repair_request_max_videos',
    'repair_request_max_audios',
    'repair_request_max_files',
    'repair_service_max_media',
    'repair_request_image_mb',
    'repair_request_video_mb',
    'repair_request_audio_mb',
    'repair_request_file_mb',
    'signup_name_min_length',
    'signup_name_max_length',
    'signup_password_min_length',
    'signup_password_max_length',
    'security_login_max_attempts',
    'security_login_window_minutes',
    'security_login_block_minutes',
    'security_signup_max_attempts',
    'security_signup_window_minutes',
    'security_signup_block_minutes',
    'payment_min_amount_da',
    'payment_max_amount_da',
    'payment_max_receipt_mb',
    'payment_rate_limit_minutes',
    'product_max_secondary_images',
    'notification_reminder_interval_hours',
  ];

  final _textKeys = [
    'signup_phone_country',
    'signup_phone_intl_prefix',
    'signup_phone_local_zero',
    'signup_phone_allowed_prefixes',
    'signup_phone_length',
    'signup_account_types',
    'signup_phone_pattern',
    'signup_phone_hint',
    'signup_phone_example',
    'payment_allowed_receipt_types',
  ];

  // ============================================================
  // Tabs
  // ============================================================
  int _activeTab = 0;

  final List<_SettingsTab> _tabs = [
    _SettingsTab(
      key: 'media',
      labelAr: 'الوسائط',
      labelEn: 'Media',
      labelFr: 'Médias',
      icon: Icons.photo_library_rounded,
    ),
    _SettingsTab(
      key: 'products',
      labelAr: 'المنتجات',
      labelEn: 'Products',
      labelFr: 'Produits',
      icon: Icons.inventory_2_rounded,
    ),
    _SettingsTab(
      key: 'posts',
      labelAr: 'المنشورات',
      labelEn: 'Posts',
      labelFr: 'Publications',
      icon: Icons.article_rounded,
    ),
    _SettingsTab(
      key: 'payment',
      labelAr: 'الدفع',
      labelEn: 'Payment',
      labelFr: 'Paiement',
      icon: Icons.payment_rounded,
    ),
    _SettingsTab(
      key: 'repair',
      labelAr: 'الصيانة',
      labelEn: 'Repair',
      labelFr: 'Réparation',
      icon: Icons.build_rounded,
    ),
    _SettingsTab(
      key: 'signup',
      labelAr: 'التسجيل',
      labelEn: 'Signup',
      labelFr: 'Inscription',
      icon: Icons.person_add_rounded,
    ),
    _SettingsTab(
      key: 'security',
      labelAr: 'الأمان',
      labelEn: 'Security',
      labelFr: 'Sécurité',
      icon: Icons.security_rounded,
    ),
    _SettingsTab(
      key: 'notifications',
      labelAr: 'الإشعارات',
      labelEn: 'Notifications',
      labelFr: 'Notifications',
      icon: Icons.notifications_rounded,
    ),
    _SettingsTab(
      key: 'general',
      labelAr: 'عام',
      labelEn: 'General',
      labelFr: 'Général',
      icon: Icons.settings_rounded,
    ),
  ];

  // ============================================================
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

  // ============================================================
  Future<void> _load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      _adminFloatingVisible =
          prefs.getBool('admin_floating_button_visible') ?? true;
    } catch (_) {}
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
        final value =
            settings[k]?['value']?.toString() ?? defaults[k]?.toString() ?? '0';
        _controllers[k] = TextEditingController(text: value);
      }

      for (final k in _textKeys) {
        final value =
            settings[k]?['value']?.toString() ?? defaults[k]?.toString() ?? '';
        _controllers[k] = TextEditingController(text: value);
      }

      for (final k in _boolKeys) {
        final value =
            settings[k]?['value']?.toString() ?? defaults[k]?.toString() ?? '0';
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

  // ============================================================
  Future<void> _save() async {
    final u = await SessionManager.getUser();
    if (u == null) return;

    setState(() => _saving = true);

    final Map<String, dynamic> toUpdate = {};
    for (final k in _intKeys) {
      toUpdate[k] = _controllers[k]?.text.trim() ?? '0';
    }
    for (final k in _textKeys) {
      toUpdate[k] = _controllers[k]?.text.trim() ?? '';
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
        content: Text(
          res['message']?.toString() ??
              AppStrings.t('تم الحفظ', 'Saved', 'Enregistré'),
        ),
        behavior: SnackBarBehavior.floating,
      ),
    );

    if (res['success'] == true) {
      await NotificationCenterService.instance.syncFromServer();
      _load();
    }
  }

  // ============================================================
  Future<void> _resetAll() async {
    final cs = _cs;
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.xl),
        ),
        title: Text(
          AppStrings.t('إعادة تعيين', 'Reset settings', 'Réinitialiser'),
          style: const TextStyle(fontWeight: FontWeight.w900),
        ),
        content: Text(
          AppStrings.t(
            'إرجاع جميع الإعدادات للقيم الافتراضية؟',
            'Return all settings to defaults?',
            'Rétablir tous les paramètres par défaut ?',
          ),
          style: const TextStyle(height: 1.5),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(AppStrings.t('تراجع', 'Cancel', 'Annuler')),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: cs.error),
            child: Text(
              AppStrings.t('تعيين', 'Reset', 'Réinitialiser'),
              style: const TextStyle(fontWeight: FontWeight.w800),
            ),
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
      SnackBar(
        content: Text(
          res['message']?.toString() ?? AppStrings.t('تم', 'Done', 'Terminé'),
        ),
        behavior: SnackBarBehavior.floating,
      ),
    );
    if (res['success'] == true) {
      await NotificationCenterService.instance.syncFromServer();
      _load();
    }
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
            AppStrings.t('إعدادات التطبيق', 'App settings', 'Paramètres'),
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
          actions: [
            IconButton(
              tooltip: AppStrings.t(
                'إعادة تعيين',
                'Reset all',
                'Réinitialiser',
              ),
              icon: const Icon(Icons.restore_rounded),
              onPressed: _resetAll,
            ),
          ],
        ),
        body: _loading
            ? const AppLoader()
            : Column(
                children: [
                  _buildTabBar(),
                  Expanded(child: _buildTabContent()),
                  _buildBottomBar(),
                ],
              ),
      ),
    );
  }

  // ============================================================
  // Tab Bar
  // ============================================================
  Widget _buildTabBar() {
    return Container(
      color: _cs.surface,
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        child: Row(
          children: _tabs.asMap().entries.map((e) {
            final i = e.key;
            final tab = e.value;
            final selected = _activeTab == i;

            return Padding(
              padding: const EdgeInsets.only(left: 6),
              child: Material(
                color: selected
                    ? _cs.primary.withValues(alpha: .14)
                    : _cs.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(999),
                child: InkWell(
                  borderRadius: BorderRadius.circular(999),
                  onTap: () => setState(() => _activeTab = i),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 9,
                    ),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(
                        color: selected
                            ? _cs.primary.withValues(alpha: .4)
                            : _cs.outlineVariant,
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          tab.icon,
                          size: 16,
                          color: selected ? _cs.primary : _cs.onSurfaceVariant,
                        ),
                        const SizedBox(width: 6),
                        Flexible(child: Text(
                          _labelFor(tab), maxLines: 1, overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                            color: selected
                                ? _cs.primary
                                : _cs.onSurfaceVariant,
                          ),
                        )),
                      ],
                    ),
                  ),
                ),
              ),
            );
          }).toList(),
        ),
      ),
    );
  }

  String _labelFor(_SettingsTab tab) {
    final code = AppLocaleController.instance.languageCode;
    if (code == 'en') return tab.labelEn;
    if (code == 'fr') return tab.labelFr;
    return tab.labelAr;
  }

  // ============================================================
  // Tab Content
  // ============================================================
  Widget _buildTabContent() {
    final key = _tabs[_activeTab].key;

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: _contentFor(key),
      ),
    );
  }

  List<Widget> _contentFor(String tabKey) {
    switch (tabKey) {
      case 'media':
        return _mediaContent();
      case 'products':
        return _productsContent();
      case 'posts':
        return _postsContent();
      case 'payment':
        return _paymentContent();
      case 'repair':
        return _repairContent();
      case 'signup':
        return _signupContent();
      case 'security':
        return _securityContent();
      case 'notifications':
        return _notificationsContent();
      case 'general':
        return _generalContent();
      default:
        return [];
    }
  }

  // ============================================================
  // TAB 1 — Media
  // ============================================================
  List<Widget> _mediaContent() => [
    _intField(
      'max_video_size_mb',
      AppStrings.t(
        'حجم الفيديو الأقصى (MB)',
        'Max video size (MB)',
        'Taille vidéo max (MB)',
      ),
      hint: '0 = ∞',
    ),
    _intField(
      'max_image_size_mb',
      AppStrings.t(
        'حجم الصورة الأقصى (MB)',
        'Max image size (MB)',
        'Taille image max (MB)',
      ),
    ),
    _intField(
      'max_audio_size_mb',
      AppStrings.t(
        'حجم الصوت الأقصى (MB)',
        'Max audio size (MB)',
        'Taille audio max (MB)',
      ),
    ),
    _intField(
      'max_file_size_mb',
      AppStrings.t(
        'حجم الملف العام (MB)',
        'Max file size (MB)',
        'Taille fichier max (MB)',
      ),
    ),
    _switchField(
      'video_allow_upload',
      AppStrings.t(
        'السماح برفع الفيديو',
        'Allow video upload',
        'Autoriser la vidéo',
      ),
    ),
    _switchField(
      'video_allow_camera',
      AppStrings.t(
        'السماح بالتصوير بالفيديو',
        'Allow camera video',
        'Autoriser la caméra',
      ),
    ),
    _intField(
      'video_thumbnail_seconds',
      AppStrings.t('ثانية التصغير', 'Thumbnail second', 'Seconde miniature'),
    ),
  ];

  // ============================================================
  // TAB 2 — Products
  // ============================================================
  List<Widget> _productsContent() => [
    _infoBanner(
      AppStrings.t(
        'الرئيسية ثابتة (3 صور)',
        'Main is fixed (3 images)',
        'Principal fixe (3 images)',
      ),
    ),
    _intField(
      'product_max_secondary_images',
      AppStrings.t(
        'أقصى عدد صور ثانوية',
        'Max secondary images',
        'Max images secondaires',
      ),
    ),
  ];

  // ============================================================
  // TAB 3 — Posts
  // ============================================================
  List<Widget> _postsContent() => [
    _intField(
      'posts_per_page',
      AppStrings.t('منشورات/صفحة', 'Posts per page', 'Publications par page'),
    ),
    _intField(
      'post_max_chars',
      AppStrings.t('أقصى أحرف للمنشور', 'Max post chars', 'Caractères max'),
    ),
    _intField(
      'post_max_media',
      AppStrings.t('أقصى وسائط للمنشور', 'Max post media', 'Médias max'),
    ),
  ];

  // ============================================================
  // TAB 4 — Payment
  // ============================================================
  List<Widget> _paymentContent() => [
    _intField(
      'payment_min_amount_da',
      AppStrings.t('الحد الأدنى (DA)', 'Min amount (DA)', 'Montant min (DA)'),
    ),
    _intField(
      'payment_max_amount_da',
      AppStrings.t('الحد الأقصى (DA)', 'Max amount (DA)', 'Montant max (DA)'),
    ),
    _intField(
      'payment_max_receipt_mb',
      AppStrings.t(
        'حجم الدليل (MB)',
        'Receipt size (MB)',
        'Taille justif. (MB)',
      ),
    ),
    _switchField(
      'payment_require_receipt',
      AppStrings.t('الدليل إجباري', 'Receipt required', 'Justificatif requis'),
    ),
    _intField(
      'payment_rate_limit_minutes',
      AppStrings.t(
        'الانتظار بين طلبين (دقيقة)',
        'Rate limit (min)',
        'Délai entre demandes (min)',
      ),
    ),
    _textField(
      'payment_allowed_receipt_types',
      AppStrings.t('أنواع الدليل', 'Allowed receipt types', 'Types autorisés'),
      hint: 'image,pdf',
    ),
  ];

  // ============================================================
  // TAB 5 — Repair
  // ============================================================
  List<Widget> _repairContent() => [
    _intField(
      'repair_request_max_images',
      AppStrings.t('أقصى عدد صور', 'Max images', 'Max images'),
    ),
    _intField(
      'repair_request_max_videos',
      AppStrings.t('أقصى عدد فيديو', 'Max videos', 'Max vidéos'),
    ),
    _intField(
      'repair_request_max_audios',
      AppStrings.t('أقصى عدد تسجيلات', 'Max audios', 'Max audio'),
    ),
    _intField(
      'repair_request_max_files',
      AppStrings.t('أقصى عدد ملفات', 'Max files', 'Max fichiers'),
    ),
    _intField(
      'repair_service_max_media',
      AppStrings.t(
        'أقصى صور للخدمة',
        'Max service media',
        'Médias par service',
      ),
    ),
    const SizedBox(height: 8),
    _subtitle(
      AppStrings.t('حدود الأحجام (MB)', 'Size limits (MB)', 'Limites (MB)'),
    ),
    const SizedBox(height: 8),
    _intField(
      'repair_request_image_mb',
      AppStrings.t('حجم الصورة', 'Image size', 'Taille image'),
    ),
    _intField(
      'repair_request_video_mb',
      AppStrings.t('حجم الفيديو', 'Video size', 'Taille vidéo'),
    ),
    _intField(
      'repair_request_audio_mb',
      AppStrings.t('حجم الصوت', 'Audio size', 'Taille audio'),
    ),
    _intField(
      'repair_request_file_mb',
      AppStrings.t('حجم الملف', 'File size', 'Taille fichier'),
    ),
  ];

  // ============================================================
  // TAB 6 — Signup
  // ============================================================
  List<Widget> _signupContent() => [
    _subtitle(AppStrings.t('الاسم', 'Name', 'Nom')),
    _intField(
      'signup_name_min_length',
      AppStrings.t('الحد الأدنى للأحرف', 'Min length', 'Longueur min'),
    ),
    _intField(
      'signup_name_max_length',
      AppStrings.t('الحد الأقصى للأحرف', 'Max length', 'Longueur max'),
    ),

    const SizedBox(height: 12),
    _subtitle(AppStrings.t('رقم الهاتف', 'Phone', 'Téléphone')),
    _phoneConfigCard(),

    const SizedBox(height: 12),
    _subtitle(AppStrings.t('كلمة المرور', 'Password', 'Mot de passe')),
    _intField(
      'signup_password_min_length',
      AppStrings.t('الحد الأدنى', 'Min length', 'Longueur min'),
    ),
    _intField(
      'signup_password_max_length',
      AppStrings.t('الحد الأقصى', 'Max length', 'Longueur max'),
    ),
    _switchField(
      'signup_password_require_digit',
      AppStrings.t(
        'يجب أن تحتوي على رقم',
        'Must contain a digit',
        'Doit contenir un chiffre',
      ),
    ),
    _switchField(
      'signup_password_require_letter',
      AppStrings.t(
        'يجب أن تحتوي على حرف',
        'Must contain a letter',
        'Doit contenir une lettre',
      ),
    ),
    _switchField(
      'signup_password_require_special',
      AppStrings.t(
        'يجب أن تحتوي على رمز خاص',
        'Must contain a special char',
        'Doit contenir un caractère spécial',
      ),
    ),

    const SizedBox(height: 12),
    _subtitle(
      AppStrings.t('أنواع الحسابات', 'Account types', 'Types de comptes'),
    ),
    _textField(
      'signup_account_types',
      AppStrings.t(
        'أنواع الحسابات (مفصولة بفاصلة)',
        'Account types (comma-separated)',
        'Types (séparés par virgule)',
      ),
      hint: 'employee,student,freelancer,other',
    ),
  ];

  // ============================================================
  // TAB 7 — Security
  // ============================================================
  List<Widget> _securityContent() => [
    _infoBanner(
      AppStrings.t(
        'حماية ضد التخمين',
        'Protection against brute force',
        'Protection contre le brute force',
      ),
    ),
    _subtitle(AppStrings.t('تسجيل الدخول', 'Login', 'Connexion')),
    _intField(
      'security_login_max_attempts',
      AppStrings.t('عدد المحاولات', 'Max attempts', 'Tentatives max'),
    ),
    _intField(
      'security_login_window_minutes',
      AppStrings.t(
        'النافذة الزمنية (دقيقة)',
        'Time window (min)',
        'Fenêtre (min)',
      ),
    ),
    _intField(
      'security_login_block_minutes',
      AppStrings.t(
        'مدة الحظر (دقيقة)',
        'Block duration (min)',
        'Blocage (min)',
      ),
    ),

    const SizedBox(height: 12),
    _subtitle(AppStrings.t('إنشاء الحساب', 'Signup', 'Inscription')),
    _intField(
      'security_signup_max_attempts',
      AppStrings.t('عدد المحاولات', 'Max attempts', 'Tentatives max'),
    ),
    _intField(
      'security_signup_window_minutes',
      AppStrings.t(
        'النافذة الزمنية (دقيقة)',
        'Time window (min)',
        'Fenêtre (min)',
      ),
    ),
    _intField(
      'security_signup_block_minutes',
      AppStrings.t(
        'مدة الحظر (دقيقة)',
        'Block duration (min)',
        'Blocage (min)',
      ),
    ),

    const SizedBox(height: 12),
    _switchField(
      'security_enable_ip_block',
      AppStrings.t('حظر IP', 'Block IP', 'Bloquer IP'),
    ),
    _switchField(
      'security_enable_phone_block',
      AppStrings.t('حظر رقم الهاتف', 'Block phone', 'Bloquer téléphone'),
    ),
  ];

  // ============================================================
  // TAB 8 — Notifications
  // ============================================================
  List<Widget> _notificationsContent() => [
    _infoBanner(
      AppStrings.t(
        'التذكير يظهر على أجهزة المستخدمين',
        'Reminder appears on user devices',
        'Le rappel apparaît sur les appareils des utilisateurs',
      ),
    ),
    _switchField(
      'notification_reminder_enabled',
      AppStrings.t(
        'تفعيل التذكير الدوري',
        'Enable periodic reminder',
        'Activer le rappel',
      ),
    ),
    _intField(
      'notification_reminder_interval_hours',
      AppStrings.t(
        'الفاصل بين التذكيرات (ساعة)',
        'Interval (hours)',
        'Intervalle (heures)',
      ),
    ),
  ];

  // ============================================================
  // TAB 9 — General
  // ============================================================
  List<Widget> _generalContent() => [
    _floatButtonCard(),
    const SizedBox(height: 12),
    _switchField(
      'allow_registration',
      AppStrings.t(
        'السماح بالتسجيل',
        'Allow registration',
        'Autoriser l\'inscription',
      ),
    ),
    _switchField(
      'app_maintenance',
      AppStrings.t('وضع الصيانة', 'Maintenance mode', 'Mode maintenance'),
      warning: true,
    ),
    const SizedBox(height: 12),
    _intField(
      'min_password_length',
      AppStrings.t(
        'الحد الأدنى لكلمة المرور (عام)',
        'Min password length (general)',
        'Longueur min mot de passe (général)',
      ),
    ),
  ];

  // ============================================================
  // Phone Config Card
  // ============================================================
  Widget _phoneConfigCard() {
    final currentCountry = _controllers['signup_phone_country']?.text ?? 'DZ';
    final countryExists = _countries.any((c) => c['code'] == currentCountry);
    final safeCountry = countryExists ? currentCountry : 'DZ';

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: _cs.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: _cs.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _fieldLabel(
            icon: Icons.flag_rounded,
            text: AppStrings.t('الدولة', 'Country', 'Pays'),
            hint: AppStrings.t(
              'اختر الدولة لتوليد النمط',
              'Choose country to generate pattern',
              'Choisissez le pays pour générer le modèle',
            ),
          ),
          const SizedBox(height: 8),
          Container(
            decoration: BoxDecoration(
              color: _cs.surface,
              borderRadius: BorderRadius.circular(AppRadius.md),
              border: Border.all(color: _cs.outlineVariant),
            ),
            child: DropdownButtonHideUnderline(
              child: DropdownButton<String>(
                value: safeCountry,
                isExpanded: true,
                padding: const EdgeInsets.symmetric(horizontal: 14),
                borderRadius: BorderRadius.circular(AppRadius.md),
                dropdownColor: _cs.surface,
                items: _countries.map((c) {
                  return DropdownMenuItem<String>(
                    value: c['code'],
                    child: SafeRow(
                      children: [
                        Text(
                          c['flag'] ?? '',
                          style: const TextStyle(fontSize: 16),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          _countryName(c),
                          style: const TextStyle(fontSize: 14),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          c['intl'] ?? '',
                          style: TextStyle(
                            fontSize: 12,
                            color: _cs.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  );
                }).toList(),
                onChanged: (code) {
                  if (code == null) return;
                  final country = _countries.firstWhere(
                    (c) => c['code'] == code,
                    orElse: () => _countries.first,
                  );
                  setState(() {
                    _controllers['signup_phone_country']?.text = code;
                    _controllers['signup_phone_intl_prefix']?.text =
                        country['intl'] ?? '';
                    _controllers['signup_phone_local_zero']?.text =
                        country['local_zero'] ?? '';
                    _controllers['signup_phone_allowed_prefixes']?.text =
                        country['default_prefixes'] ?? '';
                    _controllers['signup_phone_length']?.text =
                        country['default_length'] ?? '';
                  });
                },
              ),
            ),
          ),

          const SizedBox(height: 14),

          Row(
            children: [
              Expanded(
                child: _miniField(
                  key: 'signup_phone_intl_prefix',
                  label: AppStrings.t(
                    'البادئة الدولية',
                    'Intl prefix',
                    'Préfixe intl',
                  ),
                  hint: '+213',
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _miniField(
                  key: 'signup_phone_local_zero',
                  label: AppStrings.t(
                    'الصفر المحلي',
                    'Local zero',
                    'Zéro local',
                  ),
                  hint: '0',
                ),
              ),
            ],
          ),

          const SizedBox(height: 14),

          _fieldLabel(
            icon: Icons.tag_rounded,
            text: AppStrings.t(
              'بادئات الشبكة',
              'Network prefixes',
              'Préfixes réseau',
            ),
            hint: AppStrings.t(
              'مثال: 5,6,7',
              'Example: 5,6,7',
              'Exemple : 5,6,7',
            ),
          ),
          const SizedBox(height: 6),
          TextField(
            controller: _controllers['signup_phone_allowed_prefixes'],
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(
              hintText: '5,6,7',
              prefixIcon: const Icon(Icons.tag_rounded),
              filled: true,
              fillColor: _cs.surface,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 14,
                vertical: 14,
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(AppRadius.md),
                borderSide: BorderSide(color: _cs.outlineVariant),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(AppRadius.md),
                borderSide: BorderSide(color: _cs.outlineVariant),
              ),
            ),
          ),

          const SizedBox(height: 14),

          _fieldLabel(
            icon: Icons.straighten_rounded,
            text: AppStrings.t(
              'طول الرقم',
              'Phone length',
              'Longueur du numéro',
            ),
            hint: AppStrings.t('بدون بادئة', 'Without prefix', 'Sans préfixe'),
          ),
          const SizedBox(height: 6),
          TextField(
            controller: _controllers['signup_phone_length'],
            onChanged: (_) => setState(() {}),
            keyboardType: TextInputType.number,
            decoration: InputDecoration(
              hintText: '9',
              prefixIcon: const Icon(Icons.straighten_rounded),
              filled: true,
              fillColor: _cs.surface,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(AppRadius.md),
                borderSide: BorderSide(color: _cs.outlineVariant),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(AppRadius.md),
                borderSide: BorderSide(color: _cs.outlineVariant),
              ),
            ),
          ),

          const SizedBox(height: 14),

          _checkRow(
            key: 'signup_phone_allow_plus',
            label: AppStrings.t(
              'السماح بالصيغة الدولية (+213)',
              'Allow intl format (+213)',
              'Autoriser format intl (+213)',
            ),
          ),
          const SizedBox(height: 6),
          _checkRow(
            key: 'signup_phone_allow_double_zero',
            label: AppStrings.t(
              'السماح بالصيغة 00 (00213)',
              'Allow 00 format (00213)',
              'Autoriser 00 (00213)',
            ),
          ),

          const SizedBox(height: 14),
          _livePreviewBox(),
        ],
      ),
    );
  }

  String _countryName(Map<String, String> c) {
    final code = AppLocaleController.instance.languageCode;
    if (code == 'en') return c['nameEn'] ?? c['name'] ?? '';
    if (code == 'fr') return c['nameFr'] ?? c['name'] ?? '';
    return c['name'] ?? '';
  }

  Widget _livePreviewBox() {
    final intl = _controllers['signup_phone_intl_prefix']?.text ?? '+213';
    final localZero = _controllers['signup_phone_local_zero']?.text ?? '0';
    final prefixesRaw =
        _controllers['signup_phone_allowed_prefixes']?.text ?? '5,6,7';
    final length =
        int.tryParse(_controllers['signup_phone_length']?.text ?? '9') ?? 9;

    final safeLength = (length < 4 || length > 15) ? 9 : length;
    final prefixesList = prefixesRaw
        .split(',')
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty);
    final firstPrefix = prefixesList.isEmpty ? '5' : prefixesList.first;
    final restCount = (safeLength - 1).clamp(1, 14);
    final rest = '0' * restCount;

    final exampleLocal = localZero.isEmpty
        ? '$firstPrefix$rest'
        : '$localZero$firstPrefix$rest';
    final exampleIntl = '$intl$firstPrefix$rest';
    final intlClean = intl.replaceAll('+', '');
    final example00 = '00$intlClean$firstPrefix$rest';

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: _cs.primary.withValues(alpha: .06),
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: _cs.primary.withValues(alpha: .25)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SafeRow(
            children: [
              Icon(Icons.check_circle_rounded, color: _cs.primary, size: 16),
              const SizedBox(width: 6),
              Text(
                AppStrings.t(
                  'أمثلة على الأرقام',
                  'Example numbers',
                  'Numéros exemples',
                ),
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  color: _cs.primary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          _previewRow(AppStrings.t('محلي', 'Local', 'Local'), exampleLocal),
          _previewRow(AppStrings.t('دولي', 'Intl', 'Intl'), exampleIntl),
          _previewRow('00', example00),
        ],
      ),
    );
  }

  Widget _previewRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        children: [
          SizedBox(
            width: 60,
            child: Text(
              label,
              style: TextStyle(
                fontSize: 11,
                color: _cs.onSurfaceVariant,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          Expanded(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: _cs.surface,
                borderRadius: BorderRadius.circular(6),
                border: Border.all(color: _cs.outlineVariant),
              ),
              child: Text(
                value,
                style: TextStyle(
                  fontSize: 13,
                  fontFamily: 'monospace',
                  fontWeight: FontWeight.w700,
                  color: _cs.primary,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _miniField({
    required String key,
    required String label,
    required String hint,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w700,
            color: _cs.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 6),
        TextField(
          controller: _controllers[key],
          onChanged: (_) => setState(() {}),
          decoration: InputDecoration(
            hintText: hint,
            filled: true,
            fillColor: _cs.surface,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 12,
              vertical: 12,
            ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(AppRadius.md),
              borderSide: BorderSide(color: _cs.outlineVariant),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(AppRadius.md),
              borderSide: BorderSide(color: _cs.outlineVariant),
            ),
          ),
        ),
      ],
    );
  }

  Widget _checkRow({required String key, required String label}) {
    return Material(
      color: _cs.surface,
      borderRadius: BorderRadius.circular(AppRadius.md),
      child: InkWell(
        borderRadius: BorderRadius.circular(AppRadius.md),
        onTap: () =>
            setState(() => _booleans[key] = !(_booleans[key] ?? false)),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          child: Row(
            children: [
              Icon(Icons.check_box_rounded, size: 18, color: _cs.primary),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  label,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: _cs.onSurface,
                  ),
                ),
              ),
              Switch(
                value: _booleans[key] ?? false,
                onChanged: (v) => setState(() => _booleans[key] = v),
                activeColor: _cs.primary,
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ============================================================
  // Float Button Card
  // ============================================================
  Widget _floatButtonCard() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: _cs.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: _cs.outlineVariant),
      ),
      child: SwitchListTile.adaptive(
        contentPadding: EdgeInsets.zero,
        value: _adminFloatingVisible,
        onChanged: (value) async {
          setState(() => _adminFloatingVisible = value);
          try {
            final prefs = await SharedPreferences.getInstance();
            await prefs.setBool('admin_floating_button_visible', value);
          } catch (_) {}
        },
        title: Text(
          AppStrings.t(
            'زر الإدارة العائم',
            'Floating admin button',
            'Bouton admin flottant',
          ),
          style: const TextStyle(fontWeight: FontWeight.w900),
        ),
        subtitle: Text(
          AppStrings.t(
            'إظهار زر الدخول السريع إلى لوحة التحكم',
            'Show quick access to dashboard',
            'Afficher l\'accès rapide au tableau de bord',
          ),
          style: TextStyle(color: _cs.onSurfaceVariant, fontSize: 12),
        ),
      ),
    );
  }

  // ============================================================
  // Field Widgets
  // ============================================================
  Widget _intField(String key, String label, {String? hint}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextField(
        controller: _controllers[key],
        keyboardType: TextInputType.number,
        decoration: _inputDecoration(label, hint: hint),
      ),
    );
  }

  Widget _textField(String key, String label, {String? hint}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextField(
        controller: _controllers[key],
        keyboardType: TextInputType.text,
        decoration: _inputDecoration(label, hint: hint),
      ),
    );
  }

  InputDecoration _inputDecoration(String label, {String? hint}) {
    return InputDecoration(
      labelText: label,
      hintText: hint,
      filled: true,
      fillColor: _cs.surfaceContainerHighest,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      labelStyle: TextStyle(
        color: _cs.onSurfaceVariant,
        fontSize: 13,
        fontWeight: FontWeight.w600,
      ),
      floatingLabelStyle: TextStyle(
        color: _cs.primary,
        fontSize: 13,
        fontWeight: FontWeight.w800,
      ),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppRadius.md),
        borderSide: BorderSide(color: _cs.outlineVariant),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppRadius.md),
        borderSide: BorderSide(color: _cs.outlineVariant),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppRadius.md),
        borderSide: BorderSide(color: _cs.primary, width: 1.5),
      ),
    );
  }

  Widget _switchField(String key, String label, {bool warning = false}) {
    final color = warning ? _cs.error : _cs.primary;
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: _cs.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(
          color: warning
              ? _cs.error.withValues(alpha: .35)
              : _cs.outlineVariant,
        ),
      ),
      child: SwitchListTile(
        value: _booleans[key] ?? false,
        onChanged: (v) => setState(() => _booleans[key] = v),
        activeColor: color,
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
        title: Text(
          label,
          style: TextStyle(
            fontSize: 13.5,
            fontWeight: FontWeight.w700,
            color: warning ? _cs.error : _cs.onSurface,
          ),
        ),
      ),
    );
  }

  Widget _subtitle(String text) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 13.5,
          fontWeight: FontWeight.w800,
          color: _cs.primary,
        ),
      ),
    );
  }

  Widget _infoBanner(String text) {
    return Container(
      padding: const EdgeInsets.all(12),
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: _cs.primary.withValues(alpha: .06),
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: _cs.primary.withValues(alpha: .20)),
      ),
      child: Row(
        children: [
          Icon(Icons.info_outline_rounded, color: _cs.primary, size: 18),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style: TextStyle(
                fontSize: 11.5,
                color: _cs.onSurfaceVariant,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _fieldLabel({
    required IconData icon,
    required String text,
    required String hint,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 26,
          height: 26,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: _cs.primary.withValues(alpha: .10),
            borderRadius: BorderRadius.circular(6),
          ),
          child: Icon(icon, size: 14, color: _cs.primary),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                text,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                  color: _cs.onSurface,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                hint,
                style: TextStyle(fontSize: 10.5, color: _cs.onSurfaceVariant),
              ),
            ],
          ),
        ),
      ],
    );
  }

  // ============================================================
  // Bottom Bar
  // ============================================================
  Widget _buildBottomBar() {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 16),
      decoration: BoxDecoration(
        color: _cs.surface,
        border: Border(
          top: BorderSide(color: _cs.outlineVariant.withValues(alpha: .5)),
        ),
      ),
      child: SafeArea(
        top: false,
        child: AppButton(
          label: AppStrings.t('حفظ التغييرات', 'Save changes', 'Enregistrer'),
          icon: Icons.save_rounded,
          loading: _saving,
          onPressed: _save,
        ),
      ),
    );
  }
}

// ============================================================
class _SettingsTab {
  final String key;
  final String labelAr;
  final String labelEn;
  final String labelFr;
  final IconData icon;

  const _SettingsTab({
    required this.key,
    required this.labelAr,
    required this.labelEn,
    required this.labelFr,
    required this.icon,
  });
}
