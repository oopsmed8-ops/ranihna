import 'dart:async';
import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../../models/ad_model.dart';
import '../../core/app_strings.dart';
import '../../core/app_locale.dart';
import '../../screens/ad_details_screen.dart';
import '../../services/home_service.dart';
import '../../theme/app_radius.dart';

class AdCarousel extends StatefulWidget {
  final List<AdModel> ads;
  const AdCarousel({super.key, required this.ads});

  @override
  State<AdCarousel> createState() => _AdCarouselState();
}

class _AdCarouselState extends State<AdCarousel> {
  final _controller = PageController(viewportFraction: 0.9);
  int _index = 0;
  Timer? _timer;
  final Set<int> _viewedAds = {};

  @override
  void initState() {
    super.initState();
    _startAuto();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _registerViewForCurrent();
    });
  }

  void _startAuto() {
    _timer?.cancel();
    if (widget.ads.length < 2) return;
    _timer = Timer.periodic(const Duration(seconds: 5), (_) {
      if (!mounted || !_controller.hasClients) return;
      final next = (_index + 1) % widget.ads.length;
      _controller.animateToPage(
        next,
        duration: const Duration(milliseconds: 700),
        curve: Curves.easeInOutCubic,
      );
    });
  }

  void _registerViewForCurrent() {
    if (widget.ads.isEmpty) return;
    final ad = widget.ads[_index];
    if (_viewedAds.contains(ad.id)) return;
    _viewedAds.add(ad.id);
    HomeService.registerAdView(ad.id);
  }

  Future<void> _openAd(AdModel ad) async {
    HomeService.registerAdClick(ad.id);
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => AdDetailsScreen(ad: ad)),
    );
  }

  @override
  void dispose() {
    _timer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.ads.isEmpty) return const SizedBox.shrink();
    final cs = Theme.of(context).colorScheme;

    return Column(
      children: [
        SizedBox(
          height: 220,
          child: PageView.builder(
            controller: _controller,
            itemCount: widget.ads.length,
            onPageChanged: (i) {
              setState(() => _index = i);
              _registerViewForCurrent();
            },
            itemBuilder: (_, i) {
              final ad = widget.ads[i];
              final isActive = i == _index;

              return AnimatedPadding(
                duration: const Duration(milliseconds: 350),
                padding: EdgeInsets.symmetric(
                  horizontal: 6,
                  vertical: isActive ? 4 : 16,
                ),
                child: AnimatedScale(
                  scale: isActive ? 1.0 : 0.94,
                  duration: const Duration(milliseconds: 350),
                  child: GestureDetector(
                    onTap: () => _openAd(ad),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(AppRadius.xl),
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          ad.imageUrl.isEmpty
                              ? _placeholder(cs)
                              : CachedNetworkImage(
                                  imageUrl: ad.imageUrl,
                                  fit: BoxFit.cover,
                                  fadeInDuration: const Duration(
                                    milliseconds: 250,
                                  ),
                                  placeholder: (_, __) =>
                                      _placeholder(cs, showSpinner: true),
                                  errorWidget: (_, __, ___) => _placeholder(cs),
                                ),
                          Container(
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                                colors: [
                                  Colors.transparent,
                                  Colors.black.withValues(alpha: 0.85),
                                ],
                                stops: const [0.35, 1.0],
                              ),
                            ),
                          ),
                          PositionedDirectional(
                            top: 12,
                            start: 12,
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.black.withValues(alpha: 0.55),
                                borderRadius: BorderRadius.circular(999),
                                border: Border.all(
                                  color: Colors.white.withValues(alpha: 0.25),
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(
                                    Icons.campaign_rounded,
                                    color: Colors.white,
                                    size: 11,
                                  ),
                                  const SizedBox(width: 4),
                                  Flexible(child: Text(
                                    AppStrings.t('إعلان', 'Ad', 'Publicité'), maxLines: 1, overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 9.5,
                                      fontWeight: FontWeight.w800,
                                      letterSpacing: 0.5,
                                    ),
                                  )),
                                ],
                              ),
                            ),
                          ),
                          PositionedDirectional(
                            end: 16,
                            start: 16,
                            bottom: 16,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                if (ad.title.isNotEmpty)
                                  Text(
                                    ad.title,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 19,
                                      fontWeight: FontWeight.w900,
                                      letterSpacing: 0.2,
                                      height: 1.2,
                                      shadows: [
                                        Shadow(
                                          color: Colors.black,
                                          blurRadius: 8,
                                          offset: Offset(0, 2),
                                        ),
                                      ],
                                    ),
                                  ),
                                if (ad.description.isNotEmpty) ...[
                                  const SizedBox(height: 5),
                                  Text(
                                    ad.description,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      color: Colors.white.withValues(
                                        alpha: 0.9,
                                      ),
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w500,
                                      height: 1.4,
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 12),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: List.generate(
            widget.ads.length,
            (i) => AnimatedContainer(
              duration: const Duration(milliseconds: 300),
              margin: const EdgeInsets.symmetric(horizontal: 4),
              width: _index == i ? 28 : 8,
              height: 8,
              decoration: BoxDecoration(
                color: _index == i ? cs.primary : cs.outlineVariant,
                borderRadius: BorderRadius.circular(4),
                boxShadow: _index == i
                    ? [
                        BoxShadow(
                          color: cs.primary.withValues(alpha: 0.4),
                          blurRadius: 8,
                          offset: const Offset(0, 2),
                        ),
                      ]
                    : null,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _placeholder(ColorScheme cs, {bool showSpinner = false}) {
    return Container(
      color: cs.surfaceContainerHighest,
      alignment: Alignment.center,
      child: showSpinner
          ? const SizedBox(
              width: 22,
              height: 22,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          : Icon(Icons.campaign_outlined, size: 40, color: cs.onSurfaceVariant),
    );
  }
}
