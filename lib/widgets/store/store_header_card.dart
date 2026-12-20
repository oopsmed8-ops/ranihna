import 'dart:async';
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../common/marquee_text.dart';
import '../../core/app_strings.dart';

class StoreHeaderCard extends StatefulWidget {
  final String title;
  final String icon;
  final String? logoUrl;
  final List<String> backgrounds;
  final String subtitle;
  final String? statusLabel;
  final Color? statusColor;
  final double height;
  final bool showCounter;

  const StoreHeaderCard({
    super.key,
    required this.title,
    required this.icon,
    required this.logoUrl,
    required this.backgrounds,
    required this.subtitle,
    this.statusLabel,
    this.statusColor,
    this.height = 180,
    this.showCounter = true,
  });

  @override
  State<StoreHeaderCard> createState() => _StoreHeaderCardState();
}

class _StoreHeaderCardState extends State<StoreHeaderCard>
    with SingleTickerProviderStateMixin {
  int _currentIndex = 0;
  Timer? _timer;
  late AnimationController _kenBurns;
  bool _precached = false;

  @override
  void initState() {
    super.initState();
    _kenBurns = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 8),
    )..repeat(reverse: true);

    WidgetsBinding.instance.addPostFrameCallback((_) => _precacheAll());
    _startCarousel();
  }

  void _precacheAll() {
    if (!mounted || _precached) return;
    _precached = true;

    for (final url in widget.backgrounds.take(3)) {
      try {
        precacheImage(
          CachedNetworkImageProvider(url),
          context,
          onError: (_, __) {},
        );
      } catch (_) {}
    }

    final logo = widget.logoUrl;
    if (logo != null && logo.isNotEmpty) {
      try {
        precacheImage(
          CachedNetworkImageProvider(logo),
          context,
          onError: (_, __) {},
        );
      } catch (_) {}
    }
  }

  @override
  void didUpdateWidget(covariant StoreHeaderCard oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (oldWidget.backgrounds.length != widget.backgrounds.length ||
        !_listEquals(oldWidget.backgrounds, widget.backgrounds)) {
      _currentIndex = 0;
      _precached = false;
      _startCarousel();
      WidgetsBinding.instance.addPostFrameCallback((_) => _precacheAll());
    }
  }

  bool _listEquals(List<String> a, List<String> b) {
    if (a.length != b.length) return false;
    for (int i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }

  void _startCarousel() {
    _timer?.cancel();
    if (widget.backgrounds.length < 2) return;

    _timer = Timer.periodic(const Duration(seconds: 5), (_) {
      if (!mounted) return;
      setState(() {
        _currentIndex = (_currentIndex + 1) % widget.backgrounds.length;
      });
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _kenBurns.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: widget.height,
      child: Stack(
        fit: StackFit.expand,
        children: [
          AnimatedBuilder(
            animation: _kenBurns,
            builder: (_, child) {
              final scale = 1.0 + (_kenBurns.value * 0.08);
              return Transform.scale(scale: scale, child: child);
            },
            child: _buildBackgroundLayer(),
          ),

          _buildGradientOverlay(),

          if (widget.statusLabel != null) _buildStatusBadge(),

          if (widget.showCounter && widget.backgrounds.length > 1)
            _buildCounter(),

          _buildContent(),
        ],
      ),
    );
  }

  // ============================================================
  Widget _buildBackgroundLayer() {
    if (widget.backgrounds.isEmpty) {
      return _gradientFallback();
    }

    return Stack(
      fit: StackFit.expand,
      children: [
        _gradientFallback(),

        ...List.generate(widget.backgrounds.length, (i) {
          final isActive = i == _currentIndex;
          return AnimatedOpacity(
            opacity: isActive ? 1.0 : 0.0,
            duration: const Duration(milliseconds: 800),
            curve: Curves.easeInOut,
            child: CachedNetworkImage(
              imageUrl: widget.backgrounds[i],
              fit: BoxFit.cover,
              alignment: Alignment.center,
              fadeInDuration: const Duration(milliseconds: 300),
              fadeOutDuration: Duration.zero,
              memCacheWidth: 800,
              placeholder: (_, __) => const SizedBox.shrink(),
              errorWidget: (_, __, ___) => const SizedBox.shrink(),
            ),
          );
        }),
      ],
    );
  }

  // ============================================================
  Widget _buildGradientOverlay() {
    return Positioned.fill(
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Colors.transparent,
              Colors.black.withValues(alpha: 0.05),
              Colors.black.withValues(alpha: 0.35),
              Colors.black.withValues(alpha: 0.75),
              Colors.black.withValues(alpha: 0.92),
            ],
            stops: const [0.0, 0.35, 0.60, 0.85, 1.0],
          ),
        ),
      ),
    );
  }

  // ============================================================
  Widget _buildStatusBadge() {
    final baseColor = widget.statusColor ?? const Color(0xFF43A047);
    return Positioned(
      top: 12,
      right: 12,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(999),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: baseColor.withValues(alpha: 0.9),
              borderRadius: BorderRadius.circular(999),
              border: Border.all(
                color: Colors.white.withValues(alpha: 0.3),
                width: 1,
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 6,
                  height: 6,
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 5),
                Flexible(child: Text(
                  widget.statusLabel!, maxLines: 1, overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.3,
                  ),
                )),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ============================================================
  Widget _buildCounter() {
    return Positioned(
      top: 12,
      left: 12,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(999),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: Colors.black.withValues(alpha: 0.55),
              borderRadius: BorderRadius.circular(999),
              border: Border.all(
                color: Colors.white.withValues(alpha: 0.25),
                width: 1,
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.photo_library_rounded,
                  color: Colors.white,
                  size: 10,
                ),
                const SizedBox(width: 3),
                Flexible(child: Text(
                  '${_currentIndex + 1}/${widget.backgrounds.length}', maxLines: 1, overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 9.5,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.4,
                  ),
                )),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ============================================================
  Widget _buildContent() {
    return Positioned(
      bottom: 16,
      left: 14,
      right: 14,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          _buildLogo(),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                MarqueeText(
                  text: widget.title,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 0.3,
                    shadows: [
                      Shadow(
                        color: Colors.black,
                        blurRadius: 8,
                        offset: Offset(0, 2),
                      ),
                      Shadow(color: Colors.black54, blurRadius: 16),
                    ],
                  ),
                  speed: 45,
                  gap: 60,
                  startDelay: const Duration(milliseconds: 1500),
                ),
                const SizedBox(height: 5),
                Text(
                  widget.subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.95),
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.2,
                    shadows: const [
                      Shadow(
                        color: Colors.black87,
                        blurRadius: 6,
                        offset: Offset(0, 1),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ============================================================
  Widget _gradientFallback() {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF1E88E5), Color(0xFF0D47A1), Color(0xFF1A1F3A)],
        ),
      ),
    );
  }

  // ============================================================
  Widget _buildLogo() {
    final hasLogo = widget.logoUrl != null && widget.logoUrl!.isNotEmpty;

    return Container(
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: Colors.white, width: 3),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.4),
            blurRadius: 14,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: CircleAvatar(
        radius: 29,
        backgroundColor: Colors.white,
        backgroundImage: hasLogo
            ? CachedNetworkImageProvider(widget.logoUrl!)
            : null,
        child: hasLogo
            ? null
            : Text(widget.icon, style: const TextStyle(fontSize: 28)),
      ),
    );
  }
}
