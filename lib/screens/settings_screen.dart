import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';


import '../core/app_locale.dart';
import '../core/session_manager.dart';
import '../core/tracking_manager.dart';
import '../services/app_sound_service.dart';
import '../services/notification_center_service.dart';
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
  bool _music = false;
  String _language = 'ar';
  bool _busyTest = false;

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
    final music = await SettingsService.musicEnabled();
    final lang = AppLocaleController.instance.languageCode;
    if (!mounted) return;
    setState(() {
      _name = u?['name'] ?? '';
      _phone = u?['phone'] ?? '';
      _company = u?['company'] ?? '';
      _isVerified = u?['is_verified'] == true;
      _darkMode = dark;
      _notifications = notif;
      _sounds = sounds;
      _music = music;
      _language = lang;
    });
    TrackingManager.trackScreen('SettingsScreen');
  }

  String _t(String ar, String en, String fr) {
    switch (_language) {
      case 'en':
        return en;
      case 'fr':
        return fr;
      default:
        return ar;
    }
  }

  Future<void> _toggleDarkMode(bool v) async {
    setState(() => _darkMode = v);
    await SettingsService.setDarkMode(v);
    await AppSoundService.instance.click();
  }

  Future<void> _toggleNotifications(bool v) async {
    setState(() => _notifications = v);
    await SettingsService.setNotifications(v);
    if (v) {
      await NotificationCenterService.instance.syncFromServer();
    } else {
      await NotificationCenterService.instance.cancelReminders();
    }
  }

  Future<void> _toggleSounds(bool v) async {
    setState(() => _sounds = v);
    await SettingsService.setSounds(v);
    if (v) await AppSoundService.instance.click();
  }

  Future<void> _toggleMusic(bool v) async {
    setState(() => _music = v);
    await SettingsService.setMusic(v);
    await AppSoundService.instance.syncMusicWithSettings();
  }

  void _showMusicPicker() {
    final service = AppSoundService.instance;
    showModalBottomSheet(
      context: context,
      showDragHandle: true,
      builder: (_) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 10),
              child: Text(
                _t('الموسيقى الهادئة', 'Ambient music', 'Musique douce'),
                style: Theme.of(context).textTheme.titleLarge,
              ),
            ),
            ...service.tracks.asMap().entries.map((entry) {
              final index = entry.key;
              final track = entry.value;
              return ListTile(
                leading: CircleAvatar(
                  child: Text(track.number == 0 ? '♪' : '${track.number}'),
                ),
                title: Text(track.number == 0
                    ? _t('الموسيقى الحالية', 'Current ambient track', 'Piste ambiante actuelle')
                    : _t('الموسيقى ${track.number}', 'Track ${track.number}', 'Piste ${track.number}')),
                trailing: service.currentTrack == index
                    ? const Icon(Icons.check_circle_rounded, color: AppColors.success)
                    : null,
                onTap: () async {
                  Navigator.pop(context);
                  await service.selectTrack(index);
                  if (mounted) setState(() {});
                },
              );
            }),
          ],
        ),
      ),
    );
  }

  Future<void> _testNotification() async {
    if (_busyTest) return;
    setState(() => _busyTest = true);
    await NotificationCenterService.instance.testNotification();
    if (mounted) {
      setState(() => _busyTest = false);
      _snack(_t('تم إرسال إشعار تجريبي للجهاز', 'A test notification was sent',
          'Une notification de test a été envoyée'));
    }
  }

  Future<void> _openProfile() async {
    await Navigator.push(context,
        MaterialPageRoute(builder: (_) => const ProfileScreen()));
    _load();
  }

  Future<void> _logout() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.xl)),
        title: Text(_t('تسجيل الخروج', 'Sign out', 'Déconnexion')),
        content: Text(_t('هل أنت متأكد من تسجيل الخروج؟',
            'Are you sure you want to sign out?',
            'Voulez-vous vraiment vous déconnecter ?')),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(_t('إلغاء', 'Cancel', 'Annuler')),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: AppColors.error),
            child: Text(_t('خروج', 'Sign out', 'Quitter')),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    await NotificationCenterService.instance.cancelReminders();
    await TrackingManager.trackLogout();
    await TrackingManager.endSession();
    TrackingManager.reset();
    await SessionManager.logout();
    if (!mounted) return;
    Navigator.pushAndRemoveUntil(context,
        MaterialPageRoute(builder: (_) => const LoginScreen()), (_) => false);
  }

  Future<void> _shareApp() async {
    try {
      await Share.share(_t('📱 تطبيق Rani Hna — كل الخدمات في مكان واحد',
          '📱 Rani Hna — all services in one place',
          '📱 Rani Hna — tous les services au même endroit'));
    } catch (_) {
      _snack(_t('فشل المشاركة', 'Sharing failed', 'Échec du partage'));
    }
  }

  Future<void> _contactUs() async {
    final uri = Uri.parse('tel:+213559816855');
    try {
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri);
      } else {
        _snack('+213 559 816 855');
      }
    } catch (_) {
      _snack('+213 559 816 855');
    }
  }


  Future<void> _openWebsite() async {
    final uri = Uri.parse('https://oopsmed8-ops.github.io/rani-hna/');
    try {
      final launched = await launchUrl(uri, mode: LaunchMode.externalApplication);
      if (!launched) {
        _snack(_t('تعذر فتح الموقع في المتصفح', 'Could not open the website in the browser',
            'Impossible d’ouvrir le site dans le navigateur'));
      }
    } catch (_) {
      _snack(_t('تعذر فتح الموقع في المتصفح', 'Could not open the website in the browser',
          'Impossible d’ouvrir le site dans le navigateur'));
    }
  }

  void _showLanguagePicker() {
    const langs = {'ar': '🇩🇿 العربية', 'en': '🇬🇧 English', 'fr': '🇫🇷 Français'};
    showModalBottomSheet(
      context: context,
      showDragHandle: true,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
      builder: (_) => SafeArea(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Text(_t('لغة التطبيق', 'App language', 'Langue de l’application'),
              style: AppTextStyles.h3),
          const SizedBox(height: 8),
          ...langs.entries.map((e) => ListTile(
                title: Text(e.value),
                trailing: _language == e.key
                    ? const Icon(Icons.check_circle_rounded,
                        color: AppColors.success)
                    : null,
                onTap: () async {
                  Navigator.pop(context);
                  await AppLocaleController.instance.setLanguage(e.key);
                  await SettingsService.setLanguage(e.key);
                  if (!mounted) return;
                  setState(() => _language = e.key);
                  _snack(_t('تم تغيير اللغة', 'Language changed',
                      'Langue modifiée'));
                },
              )),
          const SizedBox(height: 8),
        ]),
      ),
    );
  }

  void _showAbout() {
    final scheme = Theme.of(context).colorScheme;
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.xl)),
        titlePadding: const EdgeInsets.fromLTRB(24, 22, 24, 8),
        contentPadding: const EdgeInsets.fromLTRB(24, 8, 24, 8),
        actionsPadding: const EdgeInsets.fromLTRB(16, 4, 16, 14),
        title: Row(
          children: [
            Container(
              width: 46,
              height: 46,
              decoration: BoxDecoration(
                color: scheme.primary.withValues(alpha: .12),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(Icons.apps_rounded, color: scheme.primary),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(_t('حول Rani Hna', 'About Rani Hna', 'À propos de Rani Hna'),
                      style: const TextStyle(fontWeight: FontWeight.w900)),
                  const SizedBox(height: 2),
                  Text('Rani Hna • 1.0.0',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                      )),
                ],
              ),
            ),
          ],
        ),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                _t(
                  'منصة رقمية متعددة الخدمات تجمع التسوق، الصيانة، شحن الرصيد، التوصيل، الدفع الإلكتروني، التقسيط والتواصل في تجربة واحدة.',
                  'A multi-service digital platform combining shopping, repair, mobile recharge, delivery, online payment, installments and communication in one experience.',
                  'Une plateforme numérique multiservice réunissant shopping, réparation, recharge, livraison, paiement, financement et communication.',
                ),
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(height: 1.55),
              ),
              const SizedBox(height: 18),
              _aboutRow(Icons.devices_rounded, _t('تجربة متعددة الخدمات', 'Multi-service experience', 'Expérience multiservice')),
              _aboutRow(Icons.api_rounded, _t('Flutter + REST API', 'Flutter + REST API', 'Flutter + REST API')),
              _aboutRow(Icons.storefront_rounded, _t('متجر وطلبات وصيانة وتوصيل ودفع ومحادثات', 'Store, orders, repair, delivery, payments and chat', 'Boutique, commandes, réparation, livraison, paiements et chat')),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: scheme.surfaceContainerHighest,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Text(
                  _t(
                    'الفريق: كانون محمد — التطوير التقني. أيمن بن موسى — صاحب الفكرة والاختبار والتجارة الإلكترونية.',
                    'Team: Kanoun Mohamed — technical development. Aymen Ben Moussa — product idea, testing and e-commerce.',
                    'Équipe : Kanoun Mohamed — développement technique. Aymen Ben Moussa — idée du produit, tests et e-commerce.',
                  ),
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(height: 1.5),
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(_t('إغلاق', 'Close', 'Fermer')),
          ),
        ],
      ),
    );
  }

  Widget _aboutRow(IconData icon, String text) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        children: [
          Icon(icon, size: 19, color: scheme.primary),
          const SizedBox(width: 9),
          Expanded(child: Text(text, style: Theme.of(context).textTheme.bodySmall)),
        ],
      ),
    );
  }

  void _showPrivacy() => _showTextDialog(
        _t('الخصوصية', 'Privacy', 'Confidentialité'),
        _t('نستخدم البيانات الضرورية فقط لتقديم الخدمة.\nللاستفسار: support@ranihna.dz',
            'We use only the data needed to provide the service.\nContact: support@ranihna.dz',
            'Nous utilisons uniquement les données nécessaires au service.\nContact : support@ranihna.dz'),
      );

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
            child: Text(_t('حسناً', 'OK', 'OK')),
          )
        ],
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
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        centerTitle: false,
        title: Text(
          _t('الإعدادات', 'Settings', 'Réglages'),
          style: TextStyle(
            color: Theme.of(context).colorScheme.onSurface,
            fontWeight: FontWeight.w900,
            fontSize: 20,
          ),
        ),
        backgroundColor: Theme.of(context).colorScheme.surface,
        foregroundColor: Theme.of(context).colorScheme.onSurface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(
            height: 1,
            color: Theme.of(context).colorScheme.outlineVariant.withValues(alpha: .55),
          ),
        ),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
          children: [
            _sectionTitle(_t('الحساب', 'Account', 'Compte')),
            _tile(Icons.person_rounded, AppColors.primary,
                _t('الملف الشخصي', 'Profile', 'Profil'),
                _t('عرض وتعديل معلوماتك', 'View and edit your information',
                    'Voir et modifier vos informations'), _openProfile),
            _tile(Icons.receipt_long_rounded, AppColors.orders,
                _t('طلباتي', 'My orders', 'Mes commandes'),
                _t('تابع طلباتك السابقة', 'Track previous orders',
                    'Suivre vos commandes'), () => Navigator.push(context,
                    MaterialPageRoute(builder: (_) => const OrdersScreen()))),
            _tile(Icons.favorite_rounded, AppColors.error,
                _t('المفضلة', 'Wishlist', 'Favoris'),
                _t('المنتجات التي أعجبتك', 'Your saved products',
                    'Vos produits favoris'), () => Navigator.push(context,
                    MaterialPageRoute(builder: (_) => const WishlistScreen()))),
            const SizedBox(height: 20),
            _sectionTitle(_t('التفضيلات', 'Preferences', 'Préférences')),
            _switchTile(Icons.dark_mode_rounded, AppColors.primaryDark,
                _t('الوضع الليلي', 'Dark mode', 'Mode sombre'),
                _darkMode ? _t('مفعّل', 'On', 'Activé') : _t('معطّل', 'Off', 'Désactivé'),
                _darkMode, _toggleDarkMode),
            _switchTile(Icons.notifications_active_rounded, AppColors.warning,
                _t('الإشعارات', 'Notifications', 'Notifications'),
                _notifications ? _t('مفعّلة', 'On', 'Activées') : _t('معطّلة', 'Off', 'Désactivées'),
                _notifications, _toggleNotifications),
            _switchTile(Icons.volume_up_rounded, AppColors.flexy,
                _t('أصوات النقر والمؤثرات', 'Click sounds & effects', 'Sons de clic et effets'),
                _sounds ? _t('مفعّلة', 'On', 'Activés') : _t('معطّلة', 'Off', 'Désactivés'),
                _sounds, _toggleSounds),
            _switchTile(Icons.music_note_rounded, AppColors.store,
                _t('موسيقى هادئة', 'Ambient music', 'Musique douce'),
                _music ? _t('مفعّلة', 'On', 'Activée') : _t('معطّلة', 'Off', 'Désactivée'),
                _music, _toggleMusic),
            if (_music)
              _tile(
                Icons.queue_music_rounded,
                AppColors.primary,
                _t('اختيار الموسيقى', 'Choose music', 'Choisir la musique'),
                AppSoundService.instance.current?.number == 0
                    ? _t('المسار الحالي', 'Current track', 'Piste actuelle')
                    : _t('الموسيقى ${AppSoundService.instance.current?.number ?? 1}', 'Track ${AppSoundService.instance.current?.number ?? 1}', 'Piste ${AppSoundService.instance.current?.number ?? 1}'),
                _showMusicPicker,
              ),
            _tile(Icons.language_rounded, AppColors.success,
                _t('اللغة', 'Language', 'Langue'), _languageLabel(), _showLanguagePicker),
            const SizedBox(height: 12),
            _infoCard(
              Icons.schedule_rounded,
              AppColors.info,
              _t('التذكير الدوري', 'Periodic reminder', 'Rappel périodique'),
              _t('الفاصل الزمني يضبطه الأدمن من إعدادات الخادم. عند تعطيل الإشعارات لن يتم جدولة أي تذكير.',
                  'The reminder interval is controlled by the admin. Disabling notifications cancels scheduled reminders.',
                  'L’intervalle est contrôlé par l’administrateur. Désactiver les notifications annule les rappels.'),
            ),
            const SizedBox(height: 8),
            SizedBox(
              height: 48,
              child: OutlinedButton.icon(
                onPressed: _notifications && !_busyTest ? _testNotification : null,
                icon: _busyTest
                    ? const SizedBox(width: 18, height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2))
                    : const Icon(Icons.notifications_none_rounded),
                label: Text(_t('اختبار إشعار الجهاز', 'Test device notification',
                    'Tester la notification')),
              ),
            ),
            const SizedBox(height: 20),
            _sectionTitle(_t('عام', 'General', 'Général')),
            _tile(Icons.share_rounded, AppColors.store,
                _t('شارك التطبيق', 'Share app', 'Partager'),
                _t('شارك Rani Hna مع أصدقائك', 'Share Rani Hna with friends',
                    'Partager Rani Hna avec vos amis'), _shareApp),
            _tile(Icons.language_rounded, AppColors.primary,
                _t('زورونا على موقعنا', 'Visit our website', 'Visitez notre site'),
                _t('تعرف على Rani Hna وخدماته وفريقه', 'Discover Rani Hna, its services and team',
                    'Découvrez Rani Hna, ses services et son équipe'), _openWebsite),
            _tile(Icons.support_agent_rounded, const Color(0xFF8D6E63),
                _t('تواصل معنا', 'Contact us', 'Nous contacter'),
                '+213 559 816 855', _contactUs),
            _tile(Icons.privacy_tip_outlined, AppColors.info,
                _t('سياسة الخصوصية', 'Privacy policy', 'Confidentialité'),
                _t('معلومات الخصوصية', 'Privacy information', 'Informations de confidentialité'),
                _showPrivacy),
            _tile(Icons.info_outline_rounded, AppColors.settings,
                _t('حول التطبيق', 'About', 'À propos'), 'Rani Hna • 1.0.0', _showAbout),
            const SizedBox(height: 20),
            SizedBox(
              height: 50,
              child: OutlinedButton.icon(
                onPressed: _logout,
                icon: const Icon(Icons.logout_rounded),
                label: Text(_t('تسجيل الخروج', 'Sign out', 'Déconnexion')),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.error,
                  side: const BorderSide(color: AppColors.error, width: 1.4),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(AppRadius.md)),
                ),
              ),
            ),
            const SizedBox(height: 18),
            Center(child: Text('Rani Hna © 2026', style: AppTextStyles.caption)),
          ],
        ),
      ),
    );
  }

  String _languageLabel() {
    switch (_language) {
      case 'en': return '🇬🇧 English';
      case 'fr': return '🇫🇷 Français';
      default: return '🇩🇿 العربية';
    }
  }

  Widget _profileCard() {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: LinearGradient(colors: [Theme.of(context).colorScheme.primary, Theme.of(context).colorScheme.primaryContainer]),
        borderRadius: BorderRadius.circular(AppRadius.xl),
        boxShadow: AppShadows.colored(AppColors.primary),
      ),
      child: Row(children: [
        Container(
          width: 62, height: 62,
          alignment: Alignment.center,
          decoration: BoxDecoration(color: Colors.white.withValues(alpha: .18), shape: BoxShape.circle),
          child: Text(_name.isNotEmpty ? _name[0].toUpperCase() : '?',
              style: const TextStyle(color: Colors.white, fontSize: 25, fontWeight: FontWeight.w800)),
        ),
        const SizedBox(width: 14),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Flexible(child: Text(_name.isEmpty ? _t('مستخدم', 'User', 'Utilisateur') : _name,
                maxLines: 1, overflow: TextOverflow.ellipsis,
                style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w800))),
            if (_isVerified) const Padding(padding: EdgeInsets.only(left: 5), child: Icon(Icons.verified_rounded, color: Colors.white, size: 16)),
          ]),
          if (_phone.isNotEmpty) Text('📞 $_phone', style: const TextStyle(color: Colors.white70, fontSize: 12)),
          if (_company.isNotEmpty) Text('🏢 $_company', style: const TextStyle(color: Colors.white70, fontSize: 12)),
        ])),
      ]),
    );
  }

  Widget _sectionTitle(String text) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 0, 4, 8),
      child: Text(text, style: theme.textTheme.titleMedium?.copyWith(
        color: theme.colorScheme.onSurface, fontSize: 15, fontWeight: FontWeight.w800,
      )),
    );
  }

  Widget _tile(IconData icon, Color color, String title, String subtitle, VoidCallback onTap) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        child: InkWell(
          borderRadius: BorderRadius.circular(AppRadius.lg),
          onTap: () async { await AppSoundService.instance.click(); onTap(); },
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
            child: Row(children: [
              Container(width: 42, height: 42, alignment: Alignment.center,
                  decoration: BoxDecoration(color: color.withValues(alpha: .11), borderRadius: BorderRadius.circular(13)),
                  child: Icon(icon, color: color, size: 21)),
              const SizedBox(width: 12),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(title, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
                const SizedBox(height: 2),
                Text(subtitle, maxLines: 1, overflow: TextOverflow.ellipsis, style: Theme.of(context).textTheme.bodySmall?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant)),
              ])),
              Icon(Icons.chevron_right_rounded, color: Theme.of(context).colorScheme.onSurfaceVariant),
            ]),
          ),
        ),
      ),
    );
  }

  Widget _switchTile(IconData icon, Color color, String title, String subtitle,
      bool value, ValueChanged<bool> onChanged) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        child: SwitchListTile(
          value: value,
          onChanged: (v) async { await AppSoundService.instance.click(); onChanged(v); },
          activeColor: color,
          contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
          secondary: Container(width: 42, height: 42, alignment: Alignment.center,
              decoration: BoxDecoration(color: color.withValues(alpha: .11), borderRadius: BorderRadius.circular(13)),
              child: Icon(icon, color: color)),
          title: Text(title, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
          subtitle: Text(subtitle, style: Theme.of(context).textTheme.bodySmall?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant)),
        ),
      ),
    );
  }

  Widget _infoCard(IconData icon, Color color, String title, String body) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: color.withValues(alpha: .07),
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: color.withValues(alpha: .18)),
      ),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Icon(icon, color: color),
        const SizedBox(width: 10),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(title, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
          const SizedBox(height: 3),
          Text(body, style: Theme.of(context).textTheme.bodySmall?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant)),
        ])),
      ]),
    );
  }
}
