import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

class DraggableHomeButton extends StatefulWidget {
  final VoidCallback onTap;

  const DraggableHomeButton({super.key, required this.onTap});

  @override
  State<DraggableHomeButton> createState() => _DraggableHomeButtonState();
}

class _DraggableHomeButtonState extends State<DraggableHomeButton> {
  static const String _prefX = 'home_btn_x';
  static const String _prefY = 'home_btn_y';

  static const double _btnSize = 56;
  static const double _padding = 12;

  double? _x;
  double? _y;
  bool _initialized = false;
  bool _dragging = false;

  @override
  void initState() {
    super.initState();
    _loadPosition();
  }

  Future<void> _loadPosition() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final x = prefs.getDouble(_prefX);
      final y = prefs.getDouble(_prefY);

      if (mounted) {
        setState(() {
          _x = x;
          _y = y;
          _initialized = true;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _initialized = true);
    }
  }

  Future<void> _savePosition() async {
    if (_x == null || _y == null) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setDouble(_prefX, _x!);
      await prefs.setDouble(_prefY, _y!);
    } catch (_) {}
  }

  void _onPanStart(DragStartDetails details) {
    setState(() => _dragging = true);
    HapticFeedback.selectionClick();
  }

  void _onPanUpdate(DragUpdateDetails details, Size screenSize) {
    setState(() {
      _x = (_x ?? _padding) + details.delta.dx;
      _y = (_y ?? screenSize.height - 180) + details.delta.dy;

      _x = _x!.clamp(
        _padding,
        screenSize.width - _btnSize - _padding,
      );
      _y = _y!.clamp(
        _padding + 60,
        screenSize.height - _btnSize - _padding - 40,
      );
    });
  }

  void _onPanEnd(DragEndDetails details) {
    setState(() => _dragging = false);

    final screenSize = MediaQuery.of(context).size;
    final leftDist = _x ?? 0;
    final rightDist = screenSize.width - (_x ?? 0) - _btnSize;
    final snapToLeft = leftDist < rightDist;

    setState(() {
      _x = snapToLeft
          ? _padding
          : screenSize.width - _btnSize - _padding;
    });

    HapticFeedback.lightImpact();
    _savePosition();
  }

  @override
  Widget build(BuildContext context) {
    if (!_initialized) return const SizedBox.shrink();

    final cs = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final screenSize = MediaQuery.of(context).size;
    final x = _x ?? _padding;
    final y = _y ?? (screenSize.height - 180);

    // ✅ ألوان متكيفة مع الوضع
    final gradientColors = isDark
        ? [
            const Color(0xFF64B5F6),
            const Color(0xFF1976D2),
          ]
        : [
            const Color(0xFF1E88E5),
            const Color(0xFF0D47A1),
          ];

    final glowColor = isDark
        ? const Color(0xFF64B5F6)
        : const Color(0xFF1E88E5);

    return Positioned(
      left: x,
      top: y,
      child: GestureDetector(
        onPanStart: _onPanStart,
        onPanUpdate: (d) => _onPanUpdate(d, screenSize),
        onPanEnd: _onPanEnd,
        onTap: () {
          HapticFeedback.mediumImpact();
          widget.onTap();
        },
        child: AnimatedScale(
          scale: _dragging ? 1.15 : 1.0,
          duration: const Duration(milliseconds: 150),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 150),
            width: _btnSize,
            height: _btnSize,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: gradientColors,
              ),
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: glowColor.withValues(
                    alpha: _dragging ? 0.6 : 0.4,
                  ),
                  blurRadius: _dragging ? 24 : 16,
                  offset: const Offset(0, 6),
                  spreadRadius: _dragging ? 4 : 0,
                ),
              ],
              border: Border.all(
                color: cs.surface.withValues(alpha: 0.6),
                width: 2,
              ),
            ),
            child: const Center(
              child: Icon(
                Icons.home_rounded,
                color: Colors.white,
                size: 28,
              ),
            ),
          ),
        ),
      ),
    );
  }
}