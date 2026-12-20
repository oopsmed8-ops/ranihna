import 'package:shared_preferences/shared_preferences.dart';
import 'api_client.dart';
import 'constants.dart';

class SessionManager {
  // ============ First Time ============
  static Future<bool> isFirstTime() async {
    final p = await SharedPreferences.getInstance();
    return p.getBool(AppConstants.kFirstTime) ?? true;
  }

  static Future<void> setFirstTimeDone() async {
    final p = await SharedPreferences.getInstance();
    await p.setBool(AppConstants.kFirstTime, false);
  }

  // ============ Login State ============
  static Future<bool> isLoggedIn() async {
    final p = await SharedPreferences.getInstance();
    return p.getBool(AppConstants.kIsLoggedIn) ?? false;
  }

  // ============ Save User ============
  static Future<void> saveUser({
    required int id,
    required String name,
    required String phone,
    required String company,
    required String companyCode,
    required String role,
    required String deviceId,
    bool isVerified = false,
  }) async {
    final p = await SharedPreferences.getInstance();
    await p.setBool(AppConstants.kIsLoggedIn, true);
    await p.setInt(AppConstants.kUserId, id);
    await p.setString(AppConstants.kUserName, name);
    await p.setString(AppConstants.kUserPhone, phone);
    await p.setString(AppConstants.kUserCompany, company);
    await p.setString(AppConstants.kCompanyCode, companyCode);
    await p.setString(AppConstants.kUserRole, role);
    await p.setString(AppConstants.kDeviceId, deviceId);
    await p.setBool(AppConstants.kUserVerified, isVerified);
  }

  // ============ Get User ============
  static Future<Map<String, dynamic>?> getUser() async {
    final p = await SharedPreferences.getInstance();
    if (!(p.getBool(AppConstants.kIsLoggedIn) ?? false)) return null;
    return {
      'id': p.getInt(AppConstants.kUserId) ?? 0,
      'name': p.getString(AppConstants.kUserName) ?? '',
      'phone': p.getString(AppConstants.kUserPhone) ?? '',
      'company': p.getString(AppConstants.kUserCompany) ?? '',
      'company_code': p.getString(AppConstants.kCompanyCode) ?? '',
      'role': p.getString(AppConstants.kUserRole) ?? 'user',
      'device_id': p.getString(AppConstants.kDeviceId) ?? '',
      'is_verified': p.getBool(AppConstants.kUserVerified) ?? false,
    };
  }

  // ============ Role Checks ============
  static Future<bool> isAdmin() async {
    final u = await getUser();
    return u != null && u['role'] == 'admin';
  }

  static Future<bool> isVerified() async {
    final p = await SharedPreferences.getInstance();
    return p.getBool(AppConstants.kUserVerified) ?? false;
  }

  // ============ Preferences ============
  static Future<void> setDarkMode(bool v) async {
    final p = await SharedPreferences.getInstance();
    await p.setBool(AppConstants.kDarkMode, v);
  }

  static Future<bool> isDarkMode() async {
    final p = await SharedPreferences.getInstance();
    return p.getBool(AppConstants.kDarkMode) ?? false;
  }

  static Future<void> setSoundEnabled(bool v) async {
    final p = await SharedPreferences.getInstance();
    await p.setBool(AppConstants.kSoundEnabled, v);
  }

  static Future<bool> isSoundEnabled() async {
    final p = await SharedPreferences.getInstance();
    return p.getBool(AppConstants.kSoundEnabled) ?? true;
  }

  static Future<void> setLanguage(String lang) async {
    final p = await SharedPreferences.getInstance();
    await p.setString(AppConstants.kLanguage, lang);
  }

  static Future<String> getLanguage() async {
    final p = await SharedPreferences.getInstance();
    return p.getString(AppConstants.kLanguage) ?? 'ar';
  }

  // ============ Logout ============
  static Future<void> logout() async {
    await ApiClient.clearToken();
    final p = await SharedPreferences.getInstance();
    await p.remove(AppConstants.kIsLoggedIn);
    await p.remove(AppConstants.kUserId);
    await p.remove(AppConstants.kUserName);
    await p.remove(AppConstants.kUserPhone);
    await p.remove(AppConstants.kUserCompany);
    await p.remove(AppConstants.kCompanyCode);
    await p.remove(AppConstants.kUserRole);
    await p.remove(AppConstants.kUserVerified);
    await p.remove(AppConstants.kDeviceId);
  }
}