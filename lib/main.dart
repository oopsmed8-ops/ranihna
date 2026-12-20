import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'theme/app_theme.dart';
import 'screens/splash_screen.dart';
import 'screens/notifications_screen.dart';
import 'core/app_navigator.dart';
import 'core/app_locale.dart';
import 'core/api_client.dart';
import 'core/session_manager.dart';
import 'screens/login_screen.dart';
import 'services/settings_service.dart';
import 'services/app_sound_service.dart';
import 'services/notification_center_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // 🔐 Restore the signed access token before any request is made.
  await ApiClient.loadToken();
  // Expired/invalid session on a protected route -> clean logout + login screen
  // (instead of leaving the user stuck on screens that all fail with 401).
  ApiClient.onUnauthorized = () async {
    if (!await SessionManager.isLoggedIn()) return; // guests: nothing to do
    await SessionManager.logout();
    AppNavigator.pushAndRemoveAll(const LoginScreen());
  };
  await AppLocaleController.instance.load();
  await AppSoundService.instance.initialize();
  await NotificationCenterService.instance.initialize();

  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
    ),
  );
  runApp(const RaniHnaApp());
}

class RaniHnaApp extends StatefulWidget {
  const RaniHnaApp({super.key});

  @override
  State<RaniHnaApp> createState() => _RaniHnaAppState();
}

class _RaniHnaAppState extends State<RaniHnaApp> with WidgetsBindingObserver {
  bool _darkMode = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    SettingsService.isDarkMode().then((v) {
      if (mounted) setState(() => _darkMode = v);
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      NotificationCenterService.instance.syncFromServer();
      NotificationCenterService.instance.checkForNewServerNotifications();
      AppSoundService.instance.syncMusicWithSettings();
    }
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: AppLocaleController.instance,
      builder: (_, __) => ValueListenableBuilder<int>(
        valueListenable: SettingsService.revision,
        builder: (_, __, ___) {
          WidgetsBinding.instance.addPostFrameCallback((_) async {
            final v = await SettingsService.isDarkMode();
            if (mounted && v != _darkMode) setState(() => _darkMode = v);
          });
          return _buildApp();
        },
      ),
    );
  }

  Widget _buildApp() {
    final locale = AppLocaleController.instance.locale;
    SystemChrome.setSystemUIOverlayStyle(
      SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: _darkMode ? Brightness.light : Brightness.dark,
      ),
    );

    return MaterialApp(
      title: 'Rani Hna',
      debugShowCheckedModeBanner: false,
      locale: locale,
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      supportedLocales: const [Locale('ar'), Locale('en'), Locale('fr')],
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: _darkMode ? ThemeMode.dark : ThemeMode.light,
      navigatorKey: raniNavigatorKey,
      routes: {'/notifications': (_) => const NotificationsScreen()},
      home: const SplashScreen(),
      builder: (context, child) {
        // حدّ لتكبير الخط من إعدادات النظام: يمنع كسر البطاقات ذات الأبعاد
        // الثابتة (شريط Overflow) مع الحفاظ على إمكانية القراءة.
        return MediaQuery.withClampedTextScaling(
          minScaleFactor: 0.85,
          maxScaleFactor: 1.25,
          child: _GlobalClickSoundDetector(
            child: Directionality(
              textDirection: AppLocaleController.instance.direction,
              child: child ?? const SizedBox.shrink(),
            ),
          ),
        );
      },
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════
// ✅ v2.2 — Global Click Sound Detector — نسخة مضمونة
//
// يعمل عبر فحص نوع الهدف من hitTest path.
// يُشغّل الصوت فقط عند النقر على عنصر تفاعلي حقيقي.
// ═══════════════════════════════════════════════════════════════════════

class _GlobalClickSoundDetector extends StatelessWidget {
  final Widget child;

  const _GlobalClickSoundDetector({required this.child});

  @override
  Widget build(BuildContext context) {
    return Listener(
      behavior: HitTestBehavior.translucent,
      onPointerDown: (event) {
        try {
          final result = HitTestResult();
          WidgetsBinding.instance.hitTestInView(
            result,
            event.position,
            View.of(context).viewId,
          );

          // ✅ فحص دقيق: هل الهدف Interactive؟
          // RenderPointerListener → InkWell / GestureDetector / ListTile
          // RenderSemanticsGestureHandler → Button / IconButton
          // RenderInkFeatures → Material response area
          for (final entry in result.path) {
            final target = entry.target;

            if (target is RenderPointerListener) {
              AppSoundService.instance.click();
              return;
            }

            if (target is RenderSemanticsGestureHandler) {
              AppSoundService.instance.click();
              return;
            }

            // احتياطي: فحص اسم النوع
            final typeName = target.runtimeType.toString();
            if (typeName == 'RenderInkFeatures' ||
                typeName.contains('RenderSemanticsGestureHandler')) {
              AppSoundService.instance.click();
              return;
            }
          }

          // ❌ لا يوجد عنصر تفاعلي → لا صوت
        } catch (_) {
          // فشل صامت — لا نُعطّل التطبيق
        }
      },
      child: child,
    );
  }
}
