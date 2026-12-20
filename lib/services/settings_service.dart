import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

class SettingsService {
  // ============ Keys ============
  static const _kDarkMode = 'settings_dark_mode';
  static const _kNotifications = 'settings_notifications';
  static const _kSounds = 'settings_sounds';
  static const _kLanguage = 'settings_language';
  static const _kMusic = 'settings_music';

  static final ValueNotifier<int> revision = ValueNotifier<int>(0);

  // ============ Dark Mode ============
  static Future<bool> isDarkMode() async {
    final p = await SharedPreferences.getInstance();
    return p.getBool(_kDarkMode) ?? false;
  }

  static Future<void> setDarkMode(bool v) async {
    final p = await SharedPreferences.getInstance();
    await p.setBool(_kDarkMode, v);
    revision.value++;
  }

  // ============ Notifications ============
  static Future<bool> notificationsEnabled() async {
    final p = await SharedPreferences.getInstance();
    return p.getBool(_kNotifications) ?? true;
  }

  static Future<void> setNotifications(bool v) async {
    final p = await SharedPreferences.getInstance();
    await p.setBool(_kNotifications, v);
    revision.value++;
  }

  // ============ Sounds ============
  static Future<bool> soundsEnabled() async {
    final p = await SharedPreferences.getInstance();
    return p.getBool(_kSounds) ?? true;
  }

  static Future<void> setSounds(bool v) async {
    final p = await SharedPreferences.getInstance();
    await p.setBool(_kSounds, v);
    revision.value++;
  }

  // ============ Background Music ============
  static Future<bool> musicEnabled() async {
    final p = await SharedPreferences.getInstance();
    return p.getBool(_kMusic) ?? false;
  }

  static Future<void> setMusic(bool v) async {
    final p = await SharedPreferences.getInstance();
    await p.setBool(_kMusic, v);
    revision.value++;
  }

  // ============ Language ============
  static Future<String> getLanguage() async {
    final p = await SharedPreferences.getInstance();
    return p.getString(_kLanguage) ?? 'ar';
  }

  static Future<void> setLanguage(String lang) async {
    final p = await SharedPreferences.getInstance();
    await p.setString(_kLanguage, lang);
    revision.value++;
  }
}