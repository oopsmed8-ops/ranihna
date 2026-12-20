import 'dart:async';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../core/app_strings.dart';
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
  State<SecretEasterEggWrapper> createState() => SecretEasterEggWrapperState();
}

class SecretEasterEggWrapperState extends State<SecretEasterEggWrapper>
    with SingleTickerProviderStateMixin {
  static const String _prefKey = 'secret_egg_discoveries';
  static const Duration _displayDuration = Duration(seconds: 4);

  bool _visible = false;
  Timer? _hideTimer;
  late AnimationController _fadeCtrl;
  late Animation<double> _fadeAnim;

  bool get isVisible => _visible;

  @override
  void initState() {
    super.initState();
    _fadeCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 350),
    );
    _fadeAnim = CurvedAnimation(parent: _fadeCtrl, curve: Curves.easeOutCubic);
  }

  // ============================================================
  // Show
  // ============================================================
  Future<void> show() async {
    if (_visible) return;
    if (!mounted) return;

    setState(() => _visible = true);
    _fadeCtrl.forward(from: 0);

    await _incrementDiscoveries();

    _hideTimer?.cancel();
    _hideTimer = Timer(_displayDuration, () {
      if (mounted) _hide();
    });
  }

  // ============================================================
  // Hide
  // ============================================================
  Future<void> _hide() async {
    _hideTimer?.cancel();
    if (!mounted) return;

    await _fadeCtrl.reverse();
    if (!mounted) return;

    setState(() => _visible = false);
    _showDiscoverySnack();
  }

  void _showDiscoverySnack() {
    final cs = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                color: cs.primary.withValues(alpha: .18),
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.auto_awesome_rounded,
                color: cs.primary,
                size: 18,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                AppStrings.t(
                  'اكتشفت الشاشة السرية',
                  'You discovered the secret screen',
                  'Vous avez découvert l\'écran secret',
                ),
                style: const TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 13,
                ),
              ),
            ),
          ],
        ),
        duration: const Duration(seconds: 2),
        behavior: SnackBarBehavior.floating,
        backgroundColor: isDark ? cs.surfaceContainerHighest : null,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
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

  // ============================================================
  // Public — عدد الاكتشافات
  // ============================================================
  static Future<int> getDiscoveries() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getInt(_prefKey) ?? 0;
    } catch (_) {
      return 0;
    }
  }

  static Future<void> resetDiscoveries() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_prefKey);
    } catch (_) {}
  }

  @override
  void dispose() {
    _hideTimer?.cancel();
    _fadeCtrl.dispose();
    super.dispose();
  }

  // ============================================================
  // Build
  // ============================================================
  @override
  Widget build(BuildContext context) {
    if (!_visible) return const SizedBox.shrink();

    return Positioned.fill(
      child: FadeTransition(
        opacity: _fadeAnim,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: _hide,
          child: SecretEasterEgg(
            userName: widget.userName,
            userAvatar: widget.userAvatar,
          ),
        ),
      ),
    );
  }
}
