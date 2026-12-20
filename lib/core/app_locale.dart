import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Central source of truth for the app language and layout direction.
/// Arabic is RTL; French and English are LTR.
class AppLocaleController extends ChangeNotifier {
  AppLocaleController._();

  static final instance = AppLocaleController._();

  static const _storageKey = 'settings_language';
  static const _legacyKey = 'language';
  static const supportedCodes = <String>['ar', 'en', 'fr'];

  Locale _locale = const Locale('ar');
  bool _loaded = false;

  // ═══════════════════════════════════════════════════════════════
  // Getters
  // ═══════════════════════════════════════════════════════════════
  Locale get locale => _locale;
  String get languageCode => _locale.languageCode;
  bool get isRtl => languageCode == 'ar';
  TextDirection get direction => isRtl ? TextDirection.rtl : TextDirection.ltr;
  bool get loaded => _loaded;

  /// ✅ اسم اللغة للعرض
  String get languageName {
    switch (languageCode) {
      case 'en':
        return 'English';
      case 'fr':
        return 'Français';
      default:
        return 'العربية';
    }
  }

  /// ✅ علم اللغة
  String get languageFlag {
    switch (languageCode) {
      case 'en':
        return '🇬🇧';
      case 'fr':
        return '🇫🇷';
      default:
        return '🇩🇿';
    }
  }

  // ═══════════════════════════════════════════════════════════════
  // Load
  // ═══════════════════════════════════════════════════════════════
  Future<void> load() async {
    if (_loaded) return;
    final prefs = await SharedPreferences.getInstance();
    final code =
        prefs.getString(_storageKey) ?? prefs.getString(_legacyKey) ?? 'ar';
    _locale = Locale(_normalize(code));
    _loaded = true;
    notifyListeners();
  }

  // ═══════════════════════════════════════════════════════════════
  // Set Language
  // ═══════════════════════════════════════════════════════════════
  Future<void> setLanguage(String code) async {
    final normalized = _normalize(code);
    final next = Locale(normalized);
    if (_locale == next && _loaded) return;

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_storageKey, normalized);
    // Keep the legacy session key in sync for older screens/builds.
    await prefs.setString(_legacyKey, normalized);

    _locale = next;
    _loaded = true;
    notifyListeners();
  }

  /// ✅ إعادة التعيين إلى العربية
  Future<void> resetToDefault() async {
    await setLanguage('ar');
  }

  // ═══════════════════════════════════════════════════════════════
  // Normalize
  // ═══════════════════════════════════════════════════════════════
  String _normalize(String code) {
    final normalized = code.toLowerCase().split(RegExp('[-_]')).first;
    return supportedCodes.contains(normalized) ? normalized : 'ar';
  }
}
