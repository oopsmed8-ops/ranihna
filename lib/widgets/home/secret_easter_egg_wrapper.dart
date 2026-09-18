import 'dart:async';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'secret_easter_egg.dart';

class SecretEasterEggWrapper extends StatefulWidget {
  final String userName;
  final String? userAvatar;

  const SecretEasterEggWrapper({
    super.key,
    required this.userName,
    this.userAvatar,
  });

  @override
  State<SecretEasterEggWrapper> createState() =>
      SecretEasterEggWrapperState();
}

class SecretEasterEggWrapperState
    extends State<SecretEasterEggWrapper> {
  static const String _prefKey = 'secret_egg_discoveries';
  static const Duration _displayDuration = Duration(seconds: 4);

  bool _visible = false;
  Timer? _hideTimer;

  bool get isVisible => _visible;

  // ============================================================
  // Show
  // ============================================================
  Future<void> show() async {
    if (_visible) return;
    if (!mounted) return;

    setState(() => _visible = true);

    await _incrementDiscoveries();

    _hideTimer?.cancel();
    _hideTimer = Timer(_displayDuration, () {
      if (mounted) _hide();
    });
  }

  // ============================================================
  // Hide
  // ============================================================
  void _hide() {
    _hideTimer?.cancel();
    if (!mounted) return;
    setState(() => _visible = false);

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: const Row(
          children: [
            Text('💫', style: TextStyle(fontSize: 18)),
            SizedBox(width: 8),
            Text(
              'اكتشفت الشاشة السرية!',
              style: TextStyle(fontWeight: FontWeight.w700),
            ),
          ],
        ),
        duration: const Duration(seconds: 2),
        behavior: SnackBarBehavior.floating,
        backgroundColor: const Color(0xFF1a1f3a),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
      ),
    );
  }

  // ============================================================
  // Preferences
  // ============================================================
  Future<void> _incrementDiscoveries() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final count = (prefs.getInt(_prefKey) ?? 0) + 1;
      await prefs.setInt(_prefKey, count);
    } catch (_) {}
  }

  @override
  void dispose() {
    _hideTimer?.cancel();
    super.dispose();
  }

  // ✅ يرجع SizedBox.shrink عندما غير مرئي (لا يحجب أي شيء)
  @override
  Widget build(BuildContext context) {
    if (!_visible) return const SizedBox.shrink();

    return Positioned.fill(
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: _hide,
        child: SecretEasterEgg(
          userName: widget.userName,
          userAvatar: widget.userAvatar,
        ),
      ),
    );
  }
}