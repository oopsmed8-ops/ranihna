class UserModel {
  final int id;
  final String name;
  final String phone;
  final String companyName;
  final String role;
  final bool isActive;

  UserModel({
    required this.id,
    required this.name,
    required this.phone,
    required this.companyName,
    required this.role,
    required this.isActive,
  });

  bool get isAdmin => role == 'admin';

  factory UserModel.fromJson(Map<String, dynamic> j) => UserModel(
        id: j['id'] ?? 0,
        name: j['name'] ?? '',
        phone: j['phone'] ?? '',
        companyName: j['company_name'] ?? '',
        role: j['role'] ?? 'user',
        isActive: (j['is_active'] ?? 1) == 1,
      );
}