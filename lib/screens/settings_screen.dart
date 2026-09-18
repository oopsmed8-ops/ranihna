import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';
import '../core/session_manager.dart';
import '../core/tracking_manager.dart';
import '../services/settings_service.dart';
import '../theme/app_colors.dart';
import '../theme/app_radius.dart';
import '../theme/app_shadows.dart';
import '../theme/app_text_styles.dart';
import 'login_screen.dart';
import 'orders_screen.dart';
import 'profile_screen.dart';
import 'wishlist_screen.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  String _name = '';
  String _phone = '';
  String _company = '';
  bool _isVerified = false;

  bool _darkMode = false;
  bool _notifications = true;
  bool _sounds = true;
  String _language = 'ar';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final u = await SessionManager.getUser();
    final dark = await SettingsService.isDarkMode();
    final notif = await SettingsService.notificationsEnabled();
    final sounds = await SettingsService.soundsEnabled();
    final lang = await SettingsService.getLanguage();

    if (!mounted) return;
    setState(() {
      _name = u?['name'] ?? '';
      _phone = u?['phone'] ?? '';
      _company = u?['company'] ?? '';
      _isVerified = u?['is_verified'] == true;
      _darkMode = dark;
      _notifications = notif;
      _sounds = sounds;
      _language = lang;
    });

    TrackingManager.trackScreen('SettingsScreen');
  }

  Future<void> _toggleDarkMode(bool v) async {
    setState(() => _darkMode = v);
    await SettingsService.setDarkMode(v);
    TrackingManager.trackEvent('toggle_dark_mode',
        value: v ? 'on' : 'off', screen: 'SettingsScreen');
  }

  Future<void> _toggleNotifications(bool v) async {
    setState(() => _notifications = v);
    await SettingsService.setNotifications(v);
  }

  Future<void> _toggleSounds(bool v) async {
    setState(() => _sounds = v);
    await SettingsService.setSounds(v);
  }

  Future<void> _openProfile() async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const ProfileScreen()),
    );
    _load();
  }

  Future<void> _logout() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.xl)),
        title: const Text('تسجيل الخروج'),
        content: const Text('هل أنت متأكد من تسجيل الخروج؟'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('إلغاء'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: AppColors.error),
            child: const Text('خروج'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    await TrackingManager.trackLogout();
    await TrackingManager.endSession();
    TrackingManager.reset();
    await SessionManager.logout();

    if (!mounted) return;
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => const LoginScreen()),
      (_) => false,
    );
  }

  Future<void> _shareApp() async {
    try {
      await Share.share(
        '📱 تطبيق Rani Hna\n\n'
        '🛍️ تسوّق\n'
        '🔧 تصليح\n'
        '🚚 توصيل\n'
        '💳 دفع إلكتروني\n'
        '🌸 كوسميتيك\n'
        '📚 أدوات مدرسية\n\n'
        'حمّله الآن!',
      );
    } catch (_) {
      _snack('❌ فشل المشاركة');
    }
  }

  Future<void> _rateApp() async {
    _snack('⭐ شكراً لتقييمك!');
  }

  Future<void> _contactUs() async {
    final uri = Uri.parse('mailto:support@ranihna.dz');
    try {
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri);
      } else {
        _snack('📧 support@ranihna.dz');
      }
    } catch (_) {
      _snack('📧 support@ranihna.dz');
    }
  }

  void _showPrivacy() {
    _showTextDialog(
      '📜 سياسة الخصوصية',
      'خصوصيتك تهمّنا:\n\n'
      '• نجمع فقط البيانات الضرورية لتقديم الخدمة.\n'
      '• لا نشارك بياناتك مع أي طرف ثالث.\n'
      '• يمكنك حذف حسابك في أي وقت.\n'
      '• بيانات الدفع محمية بالكامل.\n\n'
      'للاستفسار: support@ranihna.dz',
    );
  }

  void _showAbout() {
    _showTextDialog(
      'ℹ️ حول التطبيق',
      'Rani Hna\n'
      'الإصدار 1.0.0\n\n'
      'تطبيق متكامل يجمع كل الخدمات في مكان واحد:\n'
      '🛍️ متاجر متعددة\n'
      '🔧 تصليح الأجهزة\n'
      '🚚 توصيل سريع\n'
      '💳 دفع إلكتروني\n\n'
      'صُنع بكل احترافية ❤️',
    );
  }

  void _showTextDialog(String title, String content) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.xl)),
        title: Text(title),
        content: SingleChildScrollView(child: Text(content)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('حسناً'),
          ),
        ],
      ),
    );
  }

  void _showLanguagePicker() {
    const langs = {
      'ar': '🇩🇿 العربية',
      'fr': '🇫🇷 Français',
      'en': '🇬🇧 English',
    };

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
            Text('🌍 اختر اللغة', style: AppTextStyles.h3),
            const SizedBox(height: 8),
            ...langs.entries.map((e) => ListTile(
                  title: Text(e.value),
                  trailing: _language == e.key
                      ? const Icon(Icons.check_circle_rounded,
                          color: AppColors.success)
                      : null,
                  onTap: () async {
                    Navigator.pop(context);
                    setState(() => _language = e.key);
                    await SettingsService.setLanguage(e.key);
                    _snack('✅ تم تغيير اللغة');
                  },
                )),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }

  void _snack(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg), behavior: SnackBarBehavior.floating),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: AppBar(
        title: const Text('⚙️ الإعدادات'),
        backgroundColor: AppColors.settings,
        foregroundColor: Colors.white,
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            // ===== Profile card =====
            _profileCard(),
            const SizedBox(height: 20),

            // ===== Account =====
            _sectionTitle('👤 الحساب'),
            const SizedBox(height: 8),
            _tile(
              icon: Icons.person_rounded,
              color: AppColors.primary,
              title: 'الملف الشخصي',
              subtitle: 'عرض وتعديل معلوماتك',
              onTap: _openProfile,
            ),
            const SizedBox(height: 8),
            _tile(
              icon: Icons.receipt_long_rounded,
              color: AppColors.orders,
              title: 'طلباتي',
              subtitle: 'تابع طلباتك السابقة',
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const OrdersScreen()),
              ),
            ),
            const SizedBox(height: 8),
            _tile(
              icon: Icons.favorite_rounded,
              color: AppColors.error,
              title: 'المفضلة',
              subtitle: 'المنتجات التي أعجبتك',
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const WishlistScreen()),
              ),
            ),
            const SizedBox(height: 20),

            // ===== Preferences =====
            _sectionTitle('🎨 التفضيلات'),
            const SizedBox(height: 8),

            _switchTile(
              icon: Icons.dark_mode_rounded,
              color: AppColors.primaryDark,
              title: 'الوضع الليلي',
              subtitle: _darkMode ? 'مفعّل' : 'معطّل',
              value: _darkMode,
              onChanged: _toggleDarkMode,
            ),
            const SizedBox(height: 8),
            _switchTile(
              icon: Icons.notifications_active_rounded,
              color: AppColors.warning,
              title: 'الإشعارات',
              subtitle: _notifications ? 'مفعّلة' : 'معطّلة',
              value: _notifications,
              onChanged: _toggleNotifications,
            ),
            const SizedBox(height: 8),
            _switchTile(
              icon: Icons.volume_up_rounded,
              color: AppColors.flexy,
              title: 'الأصوات والمؤثرات',
              subtitle: _sounds ? 'مفعّلة' : 'معطّلة',
              value: _sounds,
              onChanged: _toggleSounds,
            ),
            const SizedBox(height: 8),
            _tile(
              icon: Icons.language_rounded,
              color: AppColors.success,
              title: 'اللغة',
              subtitle: _languageLabel(_language),
              onTap: _showLanguagePicker,
            ),
            const SizedBox(height: 20),

            // ===== General =====
            _sectionTitle('ℹ️ عام'),
            const SizedBox(height: 8),
            _tile(
              icon: Icons.share_rounded,
              color: AppColors.store,
              title: 'شارك التطبيق',
              subtitle: 'شارك مع أصدقائك',
              onTap: _shareApp,
            ),
            const SizedBox(height: 8),
            _tile(
              icon: Icons.star_rounded,
              color: Colors.amber,
              title: 'قيّم التطبيق',
              subtitle: 'ساعدنا بتقييمك',
              onTap: _rateApp,
            ),
            const SizedBox(height: 8),
            _tile(
              icon: Icons.support_agent_rounded,
              color: const Color(0xFF8D6E63),
              title: 'تواصل معنا',
              subtitle: 'support@ranihna.dz',
              onTap: _contactUs,
            ),
            const SizedBox(height: 8),
            _tile(
              icon: Icons.privacy_tip_outlined,
              color: AppColors.info,
              title: 'سياسة الخصوصية',
              subtitle: 'اقرأ سياسة الخصوصية',
              onTap: _showPrivacy,
            ),
            const SizedBox(height: 8),
            _tile(
              icon: Icons.info_outline_rounded,
              color: AppColors.settings,
              title: 'حول التطبيق',
              subtitle: 'الإصدار 1.0.0',
              onTap: _showAbout,
            ),
            const SizedBox(height: 24),

            // ===== Logout =====
            SizedBox(
              width: double.infinity,
              height: 50,
              child: OutlinedButton.icon(
                onPressed: _logout,
                icon: const Icon(Icons.logout_rounded),
                label: const Text('تسجيل الخروج'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.error,
                  side: const BorderSide(color: AppColors.error, width: 1.4),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppRadius.md),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 16),

            // ===== Footer =====
            Center(
              child: Text(
                'Rani Hna © 2026',
                style: AppTextStyles.caption,
              ),
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  String _languageLabel(String code) {
    switch (code) {
      case 'ar': return '🇩🇿 العربية';
      case 'fr': return '🇫🇷 Français';
      case 'en': return '🇬🇧 English';
      default: return code;
    }
  }

  Widget _profileCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppColors.primary, AppColors.primaryDark],
        ),
        borderRadius: BorderRadius.circular(AppRadius.xl),
        boxShadow: AppShadows.colored(AppColors.primary),
      ),
      child: Row(
        children: [
          Container(
            width: 60, height: 60,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.2),
              shape: BoxShape.circle,
            ),
            child: Text(
              _name.isNotEmpty ? _name[0].toUpperCase() : '?',
              style: const TextStyle(
                color: Colors.white,
                fontSize: 24,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        _name.isEmpty ? 'مستخدم' : _name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    if (_isVerified) ...[
                      const SizedBox(width: 4),
                      const Icon(Icons.verified_rounded,
                          color: Colors.white, size: 16),
                    ],
                  ],
                ),
                const SizedBox(height: 3),
                if (_phone.isNotEmpty)
                  Text('📞 $_phone',
                      style: const TextStyle(
                          color: Colors.white70, fontSize: 12)),
                if (_company.isNotEmpty)
                  Text('🏢 $_company',
                      style: const TextStyle(
                          color: Colors.white70, fontSize: 12)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _sectionTitle(String t) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: Text(t, style: AppTextStyles.h3.copyWith(fontSize: 15)),
    );
  }

  Widget _tile({
    required IconData icon,
    required Color color,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return Material(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(AppRadius.lg),
      child: InkWell(
        borderRadius: BorderRadius.circular(AppRadius.lg),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppRadius.lg),
            boxShadow: AppShadows.soft,
          ),
          child: Row(
            children: [
              Container(
                width: 44, height: 44,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(AppRadius.md),
                ),
                child: Icon(icon, color: color, size: 22),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(title, style: AppTextStyles.title),
                    Text(subtitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyles.caption),
                  ],
                ),
              ),
              const Icon(Icons.chevron_left_rounded,
                  color: AppColors.textHint),
            ],
          ),
        ),
      ),
    );
  }

  Widget _switchTile({
    required IconData icon,
    required Color color,
    required String title,
    required String subtitle,
    required bool value,
    required ValueChanged<bool> onChanged,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        boxShadow: AppShadows.soft,
      ),
      child: SwitchListTile(
        value: value,
        onChanged: onChanged,
        activeColor: color,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
        secondary: Container(
          width: 44, height: 44,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.15),
            borderRadius: BorderRadius.circular(AppRadius.md),
          ),
          child: Icon(icon, color: color, size: 22),
        ),
        title: Text(title, style: AppTextStyles.title),
        subtitle: Text(subtitle, style: AppTextStyles.caption),
      ),
    );
  }
}