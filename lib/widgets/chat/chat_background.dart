// lib/widgets/chat/chat_background.dart

import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';

class ChatBackground extends StatelessWidget {
  final Map<String, dynamic>? config;
  final Widget child;
  final bool isDark;

  const ChatBackground({
    super.key,
    required this.config,
    required this.child,
    this.isDark = false,
  });

  @override
  Widget build(BuildContext context) {
    // افتراضي: بدون خلفية مخصصة
    if (config == null || config!.isEmpty) {
      return Container(color: _defaultBg(context), child: child);
    }

    final type = config!['type']?.toString() ?? 'solid';
    final opacity = _toDouble(config!['opacity'], 1.0).clamp(0.0, 1.0);

    Widget bg;
    switch (type) {
      case 'gradient':
        bg = _buildGradient(context);
        break;
      case 'pattern':
        bg = _buildPattern(context);
        break;
      case 'image':
        bg = _buildImage(context);
        break;
      case 'solid':
      default:
        bg = _buildSolid(context);
    }

    return Stack(
      fit: StackFit.expand,
      children: [
        bg,
        // Opacity overlay — يشفّف الخلفية بمزج مع اللون الافتراضي
        if (opacity < 1.0)
          Container(
            color: _defaultBg(context).withValues(alpha: 1.0 - opacity),
          ),
        child,
      ],
    );
  }

  // ============================================================
  // Default Background (Theme-aware)
  // ============================================================
  Color _defaultBg(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final dark = Theme.of(context).brightness == Brightness.dark;
    return dark ? cs.surface : cs.surfaceContainerHighest;
  }

  // ============================================================
  // Solid
  // ============================================================
  Widget _buildSolid(BuildContext context) {
    final colors = _getColors();
    final color = colors.isNotEmpty
        ? _hexToColor(colors[0])
        : _defaultBg(context);
    return Container(color: color);
  }

  // ============================================================
  // Gradient
  // ============================================================
  Widget _buildGradient(BuildContext context) {
    final colors = _getColors();
    if (colors.length < 2) {
      return Container(color: _defaultBg(context));
    }

    final direction = config!['direction']?.toString() ?? 'tl-br';

    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: _beginFor(direction),
          end: _endFor(direction),
          colors: colors.map(_hexToColor).toList(),
        ),
      ),
    );
  }

  // ============================================================
  // Pattern (صورة بلون أساسي)
  // ============================================================
  Widget _buildPattern(BuildContext context) {
    final url = config!['pattern_url']?.toString() ?? '';
    final colors = _getColors();
    final baseColor = colors.isNotEmpty
        ? _hexToColor(colors[0])
        : _defaultBg(context);

    if (url.isEmpty) return Container(color: baseColor);

    return Container(
      color: baseColor,
      child: CachedNetworkImage(
        imageUrl: url,
        fit: BoxFit.cover,
        fadeInDuration: const Duration(milliseconds: 200),
        placeholder: (_, __) => Container(color: baseColor),
        errorWidget: (_, __, ___) => Container(color: baseColor),
      ),
    );
  }

  // ============================================================
  // Image
  // ============================================================
  Widget _buildImage(BuildContext context) {
    final url =
        config!['image_url']?.toString() ??
        config!['pattern_url']?.toString() ??
        '';

    if (url.isEmpty) return Container(color: _defaultBg(context));

    return CachedNetworkImage(
      imageUrl: url,
      fit: BoxFit.cover,
      fadeInDuration: const Duration(milliseconds: 200),
      placeholder: (_, __) => Container(color: _defaultBg(context)),
      errorWidget: (_, __, ___) => Container(color: _defaultBg(context)),
    );
  }

  // ============================================================
  // Colors
  // ============================================================
  List<String> _getColors() {
    final dark = isDark ? config!['dark_colors'] : null;
    final raw = (dark ?? config!['colors']) as List?;
    if (raw == null) return [];
    return raw.map((e) => e.toString()).toList();
  }

  Alignment _beginFor(String dir) {
    switch (dir) {
      case 'top-bottom':
        return Alignment.topCenter;
      case 'left-right':
        return Alignment.centerLeft;
      case 'tr-bl':
        return Alignment.topRight;
      case 'tl-br':
      default:
        return Alignment.topLeft;
    }
  }

  Alignment _endFor(String dir) {
    switch (dir) {
      case 'top-bottom':
        return Alignment.bottomCenter;
      case 'left-right':
        return Alignment.centerRight;
      case 'tr-bl':
        return Alignment.bottomLeft;
      case 'tl-br':
      default:
        return Alignment.bottomRight;
    }
  }

  // ============================================================
  // Hex
  // ============================================================
  static Color _hexToColor(String hex) {
    var h = hex.replaceAll('#', '').trim();
    if (h.length == 6) h = 'FF$h';
    if (h.length == 3) {
      // #RGB → #RRGGBB
      h = h.split('').map((c) => '$c$c').join();
      h = 'FF$h';
    }
    final v = int.tryParse(h, radix: 16) ?? 0xFFFFFFFF;
    return Color(v);
  }

  static double _toDouble(dynamic v, double fallback) {
    if (v == null) return fallback;
    if (v is num) return v.toDouble();
    return double.tryParse(v.toString()) ?? fallback;
  }
}
