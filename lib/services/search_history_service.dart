import 'package:shared_preferences/shared_preferences.dart';

class SearchHistoryService {
  static const _key = 'search_history';
  static const _maxItems = 10;

  static Future<List<String>> getHistory() async {
    final p = await SharedPreferences.getInstance();
    return p.getStringList(_key) ?? [];
  }

  static Future<void> add(String query) async {
    final q = query.trim();
    if (q.isEmpty) return;

    final p = await SharedPreferences.getInstance();
    final list = p.getStringList(_key) ?? [];

    // إزالة التكرار
    list.removeWhere((e) => e.toLowerCase() == q.toLowerCase());
    list.insert(0, q);

    if (list.length > _maxItems) {
      list.removeRange(_maxItems, list.length);
    }

    await p.setStringList(_key, list);
  }

  static Future<void> remove(String query) async {
    final p = await SharedPreferences.getInstance();
    final list = p.getStringList(_key) ?? [];
    list.removeWhere((e) => e == query);
    await p.setStringList(_key, list);
  }

  static Future<void> clear() async {
    final p = await SharedPreferences.getInstance();
    await p.remove(_key);
  }
}