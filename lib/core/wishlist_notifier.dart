// lib/core/wishlist_notifier.dart

import 'package:flutter/foundation.dart';
import '../services/wishlist_service.dart';
import '../core/session_manager.dart';

/// ✅ v1.0 — مصدر واحد لحالة المفضلة عبر كل الشاشات
///
/// كل شاشة تستمع لهذا الـ notifier، فأي تغيير
/// ينتشر فوراً لكل الشاشات المفتوحة.
class WishlistNotifier extends ChangeNotifier {
  WishlistNotifier._();
  static final WishlistNotifier instance = WishlistNotifier._();

  // ─── حالة داخلية ───
  final Set<int> _ids = {};
  bool _loaded = false;
  bool _loading = false;
  int? _userId;

  // ─── Getters ───
  Set<int> get ids => Set.unmodifiable(_ids);
  bool get isLoaded => _loaded;
  bool get isLoading => _loading;
  int get count => _ids.length;

  bool isFavorite(int productId) => _ids.contains(productId);

  // ============================================================
  // تحميل من السيرفر (يُستدعى عند فتح التطبيق / تسجيل الدخول)
  // ============================================================
  Future<void> load({bool force = false}) async {
    if (_loading) return;

    final u = await SessionManager.getUser();
    if (u == null) {
      _ids.clear();
      _loaded = false;
      _userId = null;
      notifyListeners();
      return;
    }

    final uid = u['id'] as int?;
    if (!force && _loaded && _userId == uid) return;

    _loading = true;
    _userId = uid;
    notifyListeners();

    try {
      final serverIds = await WishlistService.fetchWishlistIds(
        forceRefresh: true,
      );
      _ids
        ..clear()
        ..addAll(serverIds);
      _loaded = true;
    } catch (_) {
      // أبقِ الحالة السابقة
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  // ============================================================
  // Toggle — يُحدّث محلياً + يُرسل للسيرفر
  // ============================================================
  Future<Map<String, dynamic>> toggle(int productId) async {
    final wasFav = _ids.contains(productId);

    // ⚡ Optimistic update فوري
    if (wasFav) {
      _ids.remove(productId);
    } else {
      _ids.add(productId);
    }
    notifyListeners();

    // 📡 طلب للسيرفر
    final res = wasFav
        ? await WishlistService.remove(productId)
        : await WishlistService.add(productId);

    // ❌ rollback عند الفشل
    if (res['success'] != true) {
      if (wasFav) {
        _ids.add(productId);
      } else {
        _ids.remove(productId);
      }
      notifyListeners();
    }

    return res;
  }

  // ============================================================
  // إزالة مباشرة (بدون toggle) — للـ WishlistScreen
  // ============================================================
  Future<Map<String, dynamic>> remove(int productId) async {
    if (!_ids.contains(productId)) {
      return {'success': true, 'message': 'غير موجود'};
    }

    _ids.remove(productId);
    notifyListeners();

    final res = await WishlistService.remove(productId);

    if (res['success'] != true) {
      _ids.add(productId);
      notifyListeners();
    }

    return res;
  }

  // ============================================================
  // إضافة مباشرة
  // ============================================================
  Future<Map<String, dynamic>> add(int productId) async {
    if (_ids.contains(productId)) {
      return {'success': true, 'message': 'موجود بالفعل'};
    }

    _ids.add(productId);
    notifyListeners();

    final res = await WishlistService.add(productId);

    if (res['success'] != true) {
      _ids.remove(productId);
      notifyListeners();
    }

    return res;
  }

  // ============================================================
  // مسح (logout)
  // ============================================================
  void clear() {
    _ids.clear();
    _loaded = false;
    _userId = null;
    notifyListeners();
  }
}
