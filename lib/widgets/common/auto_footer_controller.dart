import 'dart:async';
import 'package:flutter/material.dart';

class AutoFooterController extends StatefulWidget {
  final Widget child;
  final Widget footer;
  final Duration displayDuration;

  const AutoFooterController({
    super.key,
    required this.child,
    required this.footer,
    this.displayDuration = const Duration(seconds: 3),
  });

  @override
  State<AutoFooterController> createState() => AutoFooterControllerState();
}

class AutoFooterControllerState extends State<AutoFooterController> {
  bool _visible = false;
  Timer? _hideTimer;

  bool get isVisible => _visible;

  // ============================================================
  void show() {
    if (!mounted) return;
    if (_visible) {
      // مدّد العرض بدل التجاهل
      _hideTimer?.cancel();
      _hideTimer = Timer(widget.displayDuration, _hide);
      return;
    }

    setState(() => _visible = true);

    _hideTimer?.cancel();
    _hideTimer = Timer(widget.displayDuration, _hide);
  }

  // ============================================================
  void hide() {
    _hide();
  }

  void _hide() {
    _hideTimer?.cancel();
    if (!mounted) return;
    setState(() => _visible = false);
  }

  @override
  void dispose() {
    _hideTimer?.cancel();
    super.dispose();
  }

  // ============================================================
  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        widget.child,

        // ✅ الفوتر يظهر بحركة سلسة (Slide + Fade)
        AnimatedPositioned(
          duration: const Duration(milliseconds: 320),
          curve: Curves.easeOutCubic,
          left: 0,
          right: 0,
          bottom: _visible ? 0 : -260,
          child: AnimatedOpacity(
            opacity: _visible ? 1 : 0,
            duration: const Duration(milliseconds: 240),
            curve: Curves.easeOut,
            child: Material(color: Colors.transparent, child: widget.footer),
          ),
        ),
      ],
    );
  }
}
