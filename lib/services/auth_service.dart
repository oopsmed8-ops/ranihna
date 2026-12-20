// lib/services/auth_service.dart

import '../core/api_client.dart';
import '../core/constants.dart';
import '../core/device_info.dart';
import '../core/session_manager.dart';

class AuthService {
  // ============================================================
  // Signup Config (Cache)
  // ============================================================
  static Map<String, dynamic>? _signupConfig;
  static DateTime? _configTime;
  static const Duration _configTtl = Duration(minutes: 10);

  static Map<String, dynamic>? get signupConfig => _signupConfig;

  // ============================================================
  // Fetch Signup Config
  // ============================================================
  static Future<Map<String, dynamic>?> fetchSignupConfig({
    bool refresh = false,
  }) async {
    if (!refresh &&
        _signupConfig != null &&
        _configTime != null &&
        DateTime.now().difference(_configTime!) < _configTtl) {
      return _signupConfig;
    }

    try {
      final res = await ApiClient.get(
        AppConstants.full('/api/settings/public'),
      );

      if (res['success'] != true) return _signupConfig;

      _signupConfig = {
        'name_limits': res['name_limits'] ?? {'min': 3, 'max': 50},
        'phone_config': res['phone_config'] ??
            {
              'pattern': r'^(0|\+213|213)[5-7][0-9]{8}$',
              'hint': 'مثال: 0556123456',
              'example': '0556123456',
              'allowed_prefixes': ['05', '06', '07'],
            },
        'password_config': res['password_config'] ??
            {
              'min': 6,
              'max': 32,
              'require_digit': false,
              'require_letter': false,
              'require_special': false,
            },
        'account_types': res['account_types'] ??
            ['employee', 'student', 'freelancer', 'other'],
        'registration_allowed': res['registration_allowed'] == true,
      };
      _configTime = DateTime.now();
      return _signupConfig;
    } catch (_) {
      return _signupConfig;
    }
  }

  static void clearConfigCache() {
    _signupConfig = null;
    _configTime = null;
  }

  // ============================================================
  // Login
  // ============================================================
  static Future<Map<String, dynamic>> login({
    required String phone,
    required String password,
  }) async {
    final device = await DeviceInfoHelper.get();

    final res = await ApiClient.post(
      AppConstants.full(AppConstants.epLogin),
      {
        'phone': phone,
        'password': password,
        'device_info': device,
      },
    );

    if (res['success'] == true && res['user'] is Map) {
      final u = res['user'] as Map<String, dynamic>;
      // 🔐 Keep the signed token; every later request sends it automatically.
      await ApiClient.setToken(res['access_token']?.toString());
      await SessionManager.saveUser(
        id: u['id'] ?? 0,
        name: u['name'] ?? '',
        phone: u['phone'] ?? phone,
        company: u['company'] ?? '',
        companyCode: u['company_code'] ?? '',
        role: u['role'] ?? 'user',
        deviceId: device,
        isVerified: u['is_verified'] == true || u['is_verified'] == 1,
      );
    }
    return res;
  }

  // ============================================================
  // Register
  // ============================================================
  static Future<Map<String, dynamic>> register({
    required String name,
    required String phone,
    required String password,
    String accountType = '',
    String companyCode = '',
  }) async {
    final device = await DeviceInfoHelper.get();

    return ApiClient.post(
      AppConstants.full(AppConstants.epRegister),
      {
        'name': name,
        'phone': phone,
        'password': password,
        'account_type': accountType,
        'company_code': companyCode,
        'device_info': device,
      },
    );
  }

  // ============================================================
  // Logout
  // ============================================================
  static Future<void> logout() => SessionManager.logout();
}