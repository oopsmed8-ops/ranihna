import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';

class ProductMainCarousel extends StatefulWidget {
  final List<String> imageUrls;
  final double height;
  final bool showIndicator;
  final BoxFit fit;

  const ProductMainCarousel({
    super.key,
    required this.imageUrls,
    this.height = 150,
    this.showIndicator = true,
    this.fit = BoxFit.cover,
  });

  @override
  State<ProductMainCarousel> createState() => _ProductMainCarouselState();
}

class _ProductMainCarouselState extends State<ProductMainCarousel> {
  final _ctrl = PageController();
  int _index = 0;

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  // ============================================================
  ColorScheme get _cs => Theme.of(context).colorScheme;
  bool get _isDark => Theme.of(context).brightness == Brightness.dark;

  // ============================================================
  @override
  Widget build(BuildContext context) {
    final urls = widget.imageUrls.where((u) => u.isNotEmpty).toList();

    if (urls.isEmpty) {
      return Container(
        height: widget.height,
        color: _cs.surfaceContainerHighest,
        alignment: Alignment.center,
        child: Icon(
          Icons.image_outlined,
          size: 40,
          color: _cs.onSurfaceVariant.withValues(alpha: .5),
        ),
      );
    }

    if (urls.length == 1) {
      return _singleImage(urls.first);
    }

    return SizedBox(
      height: widget.height,
      child: Stack(
        children: [
          PageView.builder(
            controller: _ctrl,
            itemCount: urls.length,
            onPageChanged: (i) => setState(() => _index = i),
            itemBuilder: (_, i) => _singleImage(urls[i]),
          ),

          // ─── مؤشر نقاط ───
          if (widget.showIndicator)
            Positioned(
              bottom: 8,
              left: 0,
              right: 0,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(
                  urls.length,
                  (i) => AnimatedContainer(
                    duration: const Duration(milliseconds: 220),
                    margin: const EdgeInsets.symmetric(horizontal: 2.5),
                    width: _index == i ? 16 : 6,
                    height: 6,
                    decoration: BoxDecoration(
                      color: _index == i
                          ? Colors.white
                          : Colors.white.withValues(alpha: .45),
                      borderRadius: BorderRadius.circular(3),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(
                            alpha: _isDark ? .55 : .35,
                          ),
                          blurRadius: 4,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),

          // ─── عدّاد الصور (في الأعلى) ───
          Positioned(
            top: 8,
            left: 8,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: .55),
                borderRadius: BorderRadius.circular(999),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.photo_library_rounded,
                    size: 11,
                    color: Colors.white,
                  ),
                  const SizedBox(width: 4),
                  Flexible(child: Text(
                    '${_index + 1}/${urls.length}', maxLines: 1, overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 10.5,
                      fontWeight: FontWeight.w800,
                    ),
                  )),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ============================================================
  Widget _singleImage(String url) {
    return CachedNetworkImage(
      imageUrl: url,
      fit: widget.fit,
      width: double.infinity,
      height: widget.height,
      fadeInDuration: const Duration(milliseconds: 200),
      placeholder: (_, __) => Container(
        color: _cs.surfaceContainerHighest,
        alignment: Alignment.center,
        child: const SizedBox(
          width: 22,
          height: 22,
          child: CircularProgressIndicator(strokeWidth: 2.2),
        ),
      ),
      errorWidget: (_, __, ___) => Container(
        color: _cs.surfaceContainerHighest,
        alignment: Alignment.center,
        child: Icon(
          Icons.broken_image_rounded,
          color: _cs.onSurfaceVariant.withValues(alpha: .5),
          size: 32,
        ),
      ),
    );
  }
}
