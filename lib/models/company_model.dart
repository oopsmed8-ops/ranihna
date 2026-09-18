class CompanyModel {
  final int id;
  final String code;
  final String name;

  CompanyModel({required this.id, required this.code, required this.name});

  factory CompanyModel.fromJson(Map<String, dynamic> j) => CompanyModel(
        id: j['id'] ?? 0,
        code: j['code'] ?? '',
        name: j['name'] ?? '',
      );
}