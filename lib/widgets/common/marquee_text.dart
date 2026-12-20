import 'package:flutter/material.dart';

/// ✅ MarqueeText — نص يتحرك أفقياً عند تجاوز العرض المتاح
class MarqueeText extends StatefulWidget {
  final String text;
  final TextStyle? style;
  final double speed; // pixels per second
  final double gap;
  final Duration startDelay;

  const MarqueeText({
    super.key,
    required this.text,
    this.style,
    this.speed = 50.0,
    this.gap = 60.0,
    this.startDelay = const Duration(milliseconds: 1500),
  });

  @override
  State<MarqueeText> createState() => _MarqueeTextState();
}

class _MarqueeTextState extends State<MarqueeText>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  final GlobalKey _measureKey = GlobalKey();
  double _textWidth = 0;
  bool _overflow = false;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 5),
    );
    WidgetsBinding.instance.addPostFrameCallback((_) => _measure());
  }

  @override
  void didUpdateWidget(MarqueeText oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.text != widget.text) {
      _ctrl.reset();
      _overflow = false;
      WidgetsBinding.instance.addPostFrameCallback((_) => _measure());
    }
  }

  void _measure() {
    if (!mounted) return;

    final textBox =
        _measureKey.currentContext?.findRenderObject() as RenderBox?;
    if (textBox == null) return;

    final textW = textBox.size.width;
    final containerBox = context.findRenderObject() as RenderBox?;
    final containerW = containerBox?.size.width ?? 0;

    if (textW > containerW && containerW > 0) {
      setState(() {
        _overflow = true;
        _textWidth = textW;
      });

      final distance = textW + widget.gap;
      final seconds = distance / widget.speed;
      _ctrl.duration = Duration(milliseconds: (seconds * 1000).round());

      Future.delayed(widget.startDelay, () {
        if (mounted && _overflow) {
          _ctrl.repeat();
        }
      });
    } else {
      setState(() {
        _overflow = false;
        _textWidth = 0;
      });
      _ctrl.stop();
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ClipRect(
      child: Stack(
        children: [
          // عنصر مخفي لقياس عرض النص
          Positioned(
            left: -99999,
            top: 0,
            child: Text(
              widget.text,
              key: _measureKey,
              style: widget.style,
              maxLines: 1,
              softWrap: false,
            ),
          ),

          if (!_overflow)
            Text(
              widget.text,
              style: widget.style,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              softWrap: false,
            )
          else
            AnimatedBuilder(
              animation: _ctrl,
              builder: (_, __) {
                final offset = -_ctrl.value * (_textWidth + widget.gap);
                return Transform.translate(
                  offset: Offset(offset, 0),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        widget.text,
                        style: widget.style,
                        maxLines: 1,
                        softWrap: false,
                      ),
                      SizedBox(width: widget.gap),
                      Text(
                        widget.text,
                        style: widget.style,
                        maxLines: 1,
                        softWrap: false,
                      ),
                    ],
                  ),
                );
              },
            ),
        ],
      ),
    );
  }
}
