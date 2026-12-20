// lib/core/recent_products_cache.dart

import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

/// ============================================================
/// RecentProductsCache — ذاكرة مؤقتة للمنتجات
/// ============================================================
///
/// ✅ v2.3 — عندما ينشئ المستخدم طلب تقسيط لمنتج، نخزّن بيانات
/// المنتج (id, name, price, image_url) محلياً في SharedPreferences.
///
/// عند فتح تفاصيل الطلب، نبحث في هذه الذاكرة أولاً.
/// هذا يضمن أن المنتج يظهر حتى لو فشل السيرفر.
class RecentProductsCache {
  RecentProductsCache._();

  static const _key = 'recent_products_cache_v1';
  static const int _maxEntries = 100;

  // ============================================================
  // Save
  // ============================================================
  static Future<void> save({
    required int id,
    required String name,
    required double price,
    required String imageUrl,
  }) async {
    if (id <= 0 || name.isEmpty) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      final list = _read(prefs);

      // إزالة نسخة قديمة إن وُجدت
      list.removeWhere((e) => (e['id'] as int?) == id);

      // إضافة الجديد في البداية
      list.insert(0, {
        'id': id,
        'name': name,
        'price': price,
        'image_url': imageUrl,
        'saved_at': DateTime.now().toIso8601String(),
      });

      // قص القائمة
      if (list.length > _maxEntries) {
        list.removeRange(_maxEntries, list.length);
      }

      await prefs.setString(_key, jsonEncode(list));
    } catch (_) {}
  }

  // ============================================================
  // Find by ID
  // ============================================================
  static Future<Map<String, dynamic>?> findById(int id) async {
    if (id <= 0) return null;
    try {
      final prefs = await SharedPreferences.getInstance();
      final list = _read(prefs);
      for (final e in list) {
        if ((e['id'] as int?) == id) return e;
      }
      return null;
    } catch (_) {
      return null;
    }
  }

  // ============================================================
  // Find by Name
  // ============================================================
  static Future<Map<String, dynamic>?> findByName(String name) async {
    if (name.isEmpty) return null;
    try {
      final prefs = await SharedPreferences.getInstance();
      final list = _read(prefs);
      for (final e in list) {
        if (e['name']?.toString() == name) return e;
      }
      return null;
    } catch (_) {
      return null;
    }
  }

  // ============================================================
  // Read
  // ============================================================
  static List<Map<String, dynamic>> _read(SharedPreferences prefs) {
    try {
      final raw = prefs.getString(_key);
      if (raw == null || raw.isEmpty) return [];
      final decoded = jsonDecode(raw);
      if (decoded is List) {
        return decoded
            .whereType<Map>()
            .map((e) => Map<String, dynamic>.from(e))
            .toList();
      }
    } catch (_) {}
    return [];
  }

  // ============================================================
  // Clear
  // ============================================================
  static Future<void> clear() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_key);
    } catch (_) {}
  }
}
