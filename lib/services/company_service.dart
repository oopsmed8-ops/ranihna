import '../core/api_client.dart';
import '../core/constants.dart';
import '../models/company_model.dart';

class CompanyService {
  static List<CompanyModel> _cache = [];

  static Future<List<CompanyModel>> fetchCompanies() async {
    if (_cache.isNotEmpty) return _cache;

    final res = await ApiClient.get(AppConstants.full('/api/companies'));
    if (res['success'] != true) return [];

    final list = (res['companies'] as List?) ?? [];
    _cache = list
        .map((e) => CompanyModel.fromJson(e as Map<String, dynamic>))
        .toList();
    return _cache;
  }

  static void clearCache() => _cache = [];
}