class UserAdminModel {
  final int id;
  final String name;
  final String phone;
  final String passwordHash;
  final String companyCode;
  final String companyName;
  final String role;
  final bool isActive;
  final bool isVerified;
  final String? createdAt;
  final String? lastLogin;
  final String? deviceInfo;

  UserAdminModel({
    required this.id,
    required this.name,
    required this.phone,
    required this.passwordHash,
    required this.companyCode,
    required this.companyName,
    required this.role,
    required this.isActive,
    required this.isVerified,
    this.createdAt,
    this.lastLogin,
    this.deviceInfo,
  });

  bool get isAdmin => role == 'admin';

  factory UserAdminModel.fromJson(Map<String, dynamic> j) => UserAdminModel(
        id: j['id'] ?? 0,
        name: j['name'] ?? '',
        phone: j['phone'] ?? '',
        passwordHash: j['password'] ?? '',
        companyCode: j['company_code'] ?? '',
        companyName: j['company_name'] ?? '',
        role: j['role'] ?? 'user',
        isActive: j['is_active'] == true || j['is_active'] == 1,
        isVerified: j['is_verified'] == true || j['is_verified'] == 1,
        createdAt: j['created_at']?.toString(),
        lastLogin: j['last_login']?.toString(),
        deviceInfo: j['device_info']?.toString(),
      );

  String get initial =>
      name.isNotEmpty ? name.trim()[0].toUpperCase() : '?';
}