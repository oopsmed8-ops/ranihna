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

  // ✅ حقول جديدة
  final String? avatarUrl;
  final String? email;
  final String? address;
  final String? bio;
  final String? profession;
  final String? workplace;
  final String? accountType;
  final String? ccp;
  final String? rib;
  final double? latitude;
  final double? longitude;
  final String? locationName;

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
    this.avatarUrl,
    this.email,
    this.address,
    this.bio,
    this.profession,
    this.workplace,
    this.accountType,
    this.ccp,
    this.rib,
    this.latitude,
    this.longitude,
    this.locationName,
  });

  bool get isAdmin => role == 'admin';

  factory UserAdminModel.fromJson(Map<String, dynamic> j) => UserAdminModel(
    id: _toInt(j['id']),
    name: j['name']?.toString() ?? '',
    phone: j['phone']?.toString() ?? '',
    passwordHash: j['password']?.toString() ?? '',
    companyCode: j['company_code']?.toString() ?? '',
    companyName: j['company_name']?.toString() ?? '',
    role: j['role']?.toString() ?? 'user',
    isActive: _toBool(j['is_active'], defaultValue: true),
    isVerified: _toBool(j['is_verified']),
    createdAt: _nullIfEmpty(j['created_at']),
    lastLogin: _nullIfEmpty(j['last_login']),
    deviceInfo: _nullIfEmpty(j['device_info']),
    avatarUrl: _nullIfEmpty(j['avatar_url']),
    email: _nullIfEmpty(j['email']),
    address: _nullIfEmpty(j['address']),
    bio: _nullIfEmpty(j['bio']),
    profession: _nullIfEmpty(j['profession']),
    workplace: _nullIfEmpty(j['workplace']),
    accountType: _nullIfEmpty(j['account_type']),
    ccp: _nullIfEmpty(j['ccp']),
    rib: _nullIfEmpty(j['rib']),
    latitude: _toDouble(j['latitude']),
    longitude: _toDouble(j['longitude']),
    locationName: _nullIfEmpty(j['location_name']),
  );

  String get initial => name.isNotEmpty ? name.trim()[0].toUpperCase() : '?';

  static int _toInt(dynamic v) {
    if (v is int) return v;
    if (v is num) return v.toInt();
    return int.tryParse(v?.toString() ?? '') ?? 0;
  }

  static double? _toDouble(dynamic v) {
    if (v == null) return null;
    if (v is num) return v.toDouble();
    return double.tryParse(v.toString());
  }

  static bool _toBool(dynamic v, {bool defaultValue = false}) {
    if (v == null) return defaultValue;
    if (v is bool) return v;
    if (v is int) return v == 1;
    if (v is num) return v != 0;
    final s = v.toString().toLowerCase();
    if (s == 'true' || s == '1') return true;
    if (s == 'false' || s == '0') return false;
    return defaultValue;
  }

  static String? _nullIfEmpty(dynamic v) {
    if (v == null) return null;
    final s = v.toString().trim();
    return s.isEmpty ? null : s;
  }
}
