import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

class DraggableAdminButton extends StatefulWidget {
  final VoidCallback onTap;

  const DraggableAdminButton({super.key, required this.onTap});

  @override
  State<DraggableAdminButton> createState() => _DraggableAdminButtonState();
}

class _DraggableAdminButtonState extends State<DraggableAdminButton> {
  static const String _prefX = 'admin_btn_x';
  static const String _prefY = 'admin_btn_y';
  static const String _prefSide = 'admin_btn_side';

  static const double _btnSize = 56;
  static const double _padding = 12;

  double? _x;
  double? _y;
  bool _initialized = false;
  bool _dragging = false;
  bool _snapToLeft = false;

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
      final side = prefs.getBool(_prefSide) ?? false;

      if (mounted) {
        setState(() {
          _x = x;
          _y = y;
          _snapToLeft = side;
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
      await prefs.setBool(_prefSide, _snapToLeft);
    } catch (_) {}
  }

  void _onPanStart(DragStartDetails details) {
    setState(() => _dragging = true);
    HapticFeedback.selectionClick();
  }

  void _onPanUpdate(DragUpdateDetails details, Size screenSize) {
    setState(() {
      _x = (_x ?? screenSize.width - _btnSize - _padding) + details.delta.dx;
      _y = (_y ?? screenSize.height - 180) + details.delta.dy;

      _x = _x!.clamp(_padding, screenSize.width - _btnSize - _padding);
      _y = _y!.clamp(
        _padding + 60,
        screenSize.height - _btnSize - _padding - 40,
      );
    });
  }

  void _onPanEnd(DragEndDetails details) {
    setState(() => _dragging = false);

    final screenSize = MediaQuery.of(context).size;
    final centerX = (_x ?? 0) + _btnSize / 2;
    final snapToLeft = centerX < screenSize.width / 2;

    setState(() {
      _snapToLeft = snapToLeft;
      _x = snapToLeft ? _padding : screenSize.width - _btnSize - _padding;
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
    final x =
        _x ?? (_snapToLeft ? _padding : screenSize.width - _btnSize - _padding);
    final y = _y ?? (screenSize.height - 180);

    final accentStart = isDark
        ? const Color(0xFFFFB74D)
        : const Color(0xFFF57C00);
    final accentEnd = isDark
        ? const Color(0xFFF57C00)
        : const Color(0xFFE65100);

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
          curve: Curves.easeOut,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            width: _btnSize,
            height: _btnSize,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [accentStart, accentEnd],
              ),
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: accentStart.withValues(alpha: _dragging ? 0.55 : 0.35),
                  blurRadius: _dragging ? 22 : 14,
                  offset: const Offset(0, 6),
                  spreadRadius: _dragging ? 3 : 0,
                ),
              ],
              border: Border.all(
                color: cs.surface.withValues(alpha: .9),
                width: 2.5,
              ),
            ),
            child: Center(
              child: Icon(
                Icons.admin_panel_settings_rounded,
                color: cs.surface,
                size: 28,
                shadows: [
                  Shadow(
                    color: Colors.black.withValues(alpha: .25),
                    blurRadius: 4,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
