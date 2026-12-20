import 'package:shared_preferences/shared_preferences.dart';

class SearchHistoryService {
  static const _key = 'search_history';
  static const _maxItems = 12; // ✅ زدت العدد قليلاً

  /// جلب السجل
  static Future<List<String>> getHistory() async {
    try {
      final p = await SharedPreferences.getInstance();
      return p.getStringList(_key) ?? [];
    } catch (_) {
      return [];
    }
  }

  /// إضافة كلمة — مع تجاهل التكرار والفراغات
  static Future<void> add(String query) async {
    final q = query.trim();
    // ✅ تجاهل الكلمات القصيرة جداً
    if (q.length < 2) return;

    try {
      final p = await SharedPreferences.getInstance();
      final list = p.getStringList(_key) ?? [];

      // ✅ إزالة التكرار (case-insensitive + normalized)
      final normalizedQ = _normalize(q);
      list.removeWhere((e) => _normalize(e) == normalizedQ);

      list.insert(0, q);

      if (list.length > _maxItems) {
        list.removeRange(_maxItems, list.length);
      }

      await p.setStringList(_key, list);
    } catch (_) {}
  }

  /// حذف عنصر واحد
  static Future<void> remove(String query) async {
    try {
      final p = await SharedPreferences.getInstance();
      final list = p.getStringList(_key) ?? [];
      list.removeWhere((e) => e == query);
      await p.setStringList(_key, list);
    } catch (_) {}
  }

  /// مسح الكل
  static Future<void> clear() async {
    try {
      final p = await SharedPreferences.getInstance();
      await p.remove(_key);
    } catch (_) {}
  }

  /// ✅ فلترة السجل حسب نص البحث
  static List<String> filterHistory(List<String> history, String query) {
    if (query.trim().isEmpty) return history;
    final q = _normalize(query);
    return history.where((h) => _normalize(h).contains(q)).toList();
  }

  /// ✅ تطبيع النص العربي (إزالة التشكيل + توحيد الألف)
  static String _normalize(String text) {
    return text
        .toLowerCase()
        .trim()
        // إزالة التشكيل
        .replaceAll(RegExp(r'[\u064B-\u065F\u0670]'), '')
        // توحيد الألف
        .replaceAll(RegExp(r'[أإآ]'), 'ا')
        // توحيد الهمزة
        .replaceAll('ئ', 'ي')
        .replaceAll('ؤ', 'و')
        // توحيد التاء المربوطة
        .replaceAll('ة', 'ه');
  }
}