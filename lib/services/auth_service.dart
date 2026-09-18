import '../core/api_client.dart';
import '../core/constants.dart';
import '../core/device_info.dart';
import '../core/session_manager.dart';

class AuthService {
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