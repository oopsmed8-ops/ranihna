import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// زر عائم قابل للتحريك — لإضافة متجر جديد (للأدمن)
class DraggableStoreButton extends StatefulWidget {
  final VoidCallback onTap;

  const DraggableStoreButton({super.key, required this.onTap});

  @override
  State<DraggableStoreButton> createState() => _DraggableStoreButtonState();
}

class _DraggableStoreButtonState extends State<DraggableStoreButton> {
  static const String _prefX = 'store_add_btn_x';
  static const String _prefY = 'store_add_btn_y';

  static const double _btnSize = 62;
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
      _x = (_x ?? screenSize.width - _btnSize - _padding) + details.delta.dx;
      _y = (_y ?? screenSize.height - 220) + details.delta.dy;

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
    final leftDist = _x ?? 0;
    final rightDist = screenSize.width - (_x ?? 0) - _btnSize;
    final snapToLeft = leftDist < rightDist;

    setState(() {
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

    // ألوان متوافقة مع الوضع
    final gradientColors = isDark
        ? const [Color(0xFFFFCA28), Color(0xFFF57C00)]
        : const [Color(0xFFFFB74D), Color(0xFFEF6C00)];

    final screenSize = MediaQuery.of(context).size;
    final x = _x ?? (screenSize.width - _btnSize - _padding);
    final y = _y ?? (screenSize.height - 220);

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
                  color: gradientColors.first.withValues(
                    alpha: _dragging ? 0.55 : 0.4,
                  ),
                  blurRadius: _dragging ? 24 : 16,
                  offset: const Offset(0, 6),
                  spreadRadius: _dragging ? 3 : 0,
                ),
              ],
              border: Border.all(
                color: Colors.white.withValues(alpha: isDark ? .4 : .6),
                width: 2,
              ),
            ),
            child: Stack(
              alignment: Alignment.center,
              children: [
                // حلقة متوهجة خارجية عند السحب
                if (_dragging)
                  Container(
                    width: _btnSize + 10,
                    height: _btnSize + 10,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: gradientColors.first.withValues(alpha: .35),
                        width: 2,
                      ),
                    ),
                  ),
                Icon(
                  Icons.add_business_rounded,
                  color: Colors.white,
                  size: 28,
                  shadows: [
                    Shadow(
                      color: Colors.black.withValues(alpha: .15),
                      blurRadius: 4,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
