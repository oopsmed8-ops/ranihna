import 'dart:async';
import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../../core/app_strings.dart';
import '../../theme/app_radius.dart';

import 'package:test_flutter/widgets/common/safe_row.dart';
class StoreDetailsSheet extends StatefulWidget {
  final Map<String, dynamic> store;
  final VoidCallback onEnter;

  const StoreDetailsSheet({
    super.key,
    required this.store,
    required this.onEnter,
  });

  static Future<void> show(
    BuildContext context, {
    required Map<String, dynamic> store,
    required VoidCallback onEnter,
  }) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => StoreDetailsSheet(store: store, onEnter: onEnter),
    );
  }

  @override
  State<StoreDetailsSheet> createState() => _StoreDetailsSheetState();
}

class _StoreDetailsSheetState extends State<StoreDetailsSheet> {
  int _currentIndex = 0;
  Timer? _timer;

  // ============================================================
  ColorScheme get _cs => Theme.of(context).colorScheme;
  bool get _isDark => Theme.of(context).brightness == Brightness.dark;

  // ============================================================
  String get _title => widget.store['title']?.toString() ?? '';
  String get _icon => widget.store['icon']?.toString() ?? '📦';

  String? get _logoUrl {
    final v = widget.store['logo_url']?.toString();
    return (v == null || v.isEmpty) ? null : v;
  }

  String get _description {
    final v = widget.store['description']?.toString() ?? '';
    return v.isEmpty
        ? AppStrings.t(
            'اكتشف مجموعة مميزة من المنتجات في هذا المتجر.',
            'Discover a curated selection of products in this store.',
            'Découvrez une sélection de produits dans cette boutique.',
          )
        : v;
  }

  List<String> get _keywords {
    final raw = widget.store['keywords']?.toString() ?? '';
    if (raw.trim().isEmpty) return [];
    return raw
        .split(RegExp(r'[,|،]'))
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();
  }

  List<String> get _backgrounds {
    final raw = widget.store['background_url']?.toString() ?? '';
    if (raw.trim().isEmpty) return [];
    return raw
        .split(RegExp(r'[,|]'))
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();
  }

  // ============================================================
  @override
  void initState() {
    super.initState();
    _startCarousel();
  }

  void _startCarousel() {
    _timer?.cancel();
    if (_backgrounds.length < 2) return;
    _timer = Timer.periodic(const Duration(seconds: 5), (_) {
      if (!mounted) return;
      setState(() {
        _currentIndex = (_currentIndex + 1) % _backgrounds.length;
      });
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  // ============================================================
  @override
  Widget build(BuildContext context) {
    return DraggableScrollableSheet(
      initialChildSize: 0.68,
      minChildSize: 0.48,
      maxChildSize: 0.94,
      builder: (_, scrollCtrl) {
        return Container(
          decoration: BoxDecoration(
            color: _cs.surface,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
          ),
          child: Column(
            children: [
              // ─── Handle ───
              const SizedBox(height: 12),
              Container(
                width: 44,
                height: 4,
                decoration: BoxDecoration(
                  color: _cs.outlineVariant,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(height: 8),

              // ─── Content ───
              Expanded(
                child: SingleChildScrollView(
                  controller: scrollCtrl,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _buildHeroHeader(),

                      // Description
                      Padding(
                        padding: const EdgeInsets.fromLTRB(20, 24, 20, 0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _sectionTitle(
                              Icons.info_outline_rounded,
                              AppStrings.t(
                                'عن المتجر',
                                'About the store',
                                'À propos de la boutique',
                              ),
                            ),
                            const SizedBox(height: 10),
                            Text(
                              _description,
                              style: TextStyle(
                                fontSize: 14,
                                height: 1.7,
                                color: _cs.onSurface,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                      ),

                      // Keywords
                      if (_keywords.isNotEmpty) ...[
                        const SizedBox(height: 24),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 20),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _sectionTitle(
                                Icons.tag_rounded,
                                AppStrings.t(
                                  'الكلمات المفتاحية',
                                  'Keywords',
                                  'Mots-clés',
                                ),
                              ),
                              const SizedBox(height: 12),
                              Wrap(
                                spacing: 8,
                                runSpacing: 8,
                                children: _keywords.map((k) {
                                  return Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 14,
                                      vertical: 8,
                                    ),
                                    decoration: BoxDecoration(
                                      color: _cs.primary.withValues(alpha: .10),
                                      borderRadius: BorderRadius.circular(999),
                                      border: Border.all(
                                        color: _cs.primary.withValues(
                                          alpha: .25,
                                        ),
                                      ),
                                    ),
                                    child: Text(
                                      k,
                                      style: TextStyle(
                                        fontSize: 12.5,
                                        fontWeight: FontWeight.w700,
                                        color: _cs.primary,
                                      ),
                                    ),
                                  );
                                }).toList(),
                              ),
                            ],
                          ),
                        ),
                      ],

                      const SizedBox(height: 30),
                    ],
                  ),
                ),
              ),

              // ─── CTA ───
              _buildBottomButton(),
            ],
          ),
        );
      },
    );
  }

  // ============================================================
  // Hero Header
  // ============================================================
  Widget _buildHeroHeader() {
    return SizedBox(
      height: 240,
      child: Stack(
        fit: StackFit.expand,
        children: [
          // Background
          ClipRRect(
            borderRadius: const BorderRadius.vertical(
              bottom: Radius.circular(24),
            ),
            child: _buildBackgroundCarousel(),
          ),

          // Gradient
          Positioned.fill(
            child: ClipRRect(
              borderRadius: const BorderRadius.vertical(
                bottom: Radius.circular(24),
              ),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.transparent,
                      Colors.black.withValues(alpha: .35),
                      Colors.black.withValues(alpha: .88),
                    ],
                    stops: const [0.0, 0.55, 1.0],
                  ),
                ),
              ),
            ),
          ),

          // Close button
          Positioned(
            top: 12,
            right: 12,
            child: Material(
              color: Colors.black.withValues(alpha: .45),
              shape: const CircleBorder(),
              child: InkWell(
                customBorder: const CircleBorder(),
                onTap: () => Navigator.pop(context),
                child: const Padding(
                  padding: EdgeInsets.all(9),
                  child: Icon(
                    Icons.close_rounded,
                    color: Colors.white,
                    size: 18,
                  ),
                ),
              ),
            ),
          ),

          // Logo + Title
          Positioned(
            bottom: 22,
            left: 20,
            right: 20,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                _buildLogo(),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        _title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 22,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 0.3,
                          height: 1.2,
                          shadows: [
                            Shadow(
                              color: Colors.black,
                              blurRadius: 10,
                              offset: Offset(0, 2),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFF43A047).withValues(alpha: .95),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.check_circle_rounded,
                              color: Colors.white,
                              size: 11,
                            ),
                            const SizedBox(width: 4),
                            Flexible(child: Text(
                              AppStrings.t(
                                'متجر نشط',
                                'Active store',
                                'Boutique active',
                              ), maxLines: 1, overflow: TextOverflow.ellipsis,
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
  Widget _buildBackgroundCarousel() {
    if (_backgrounds.isEmpty) {
      return Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF1E88E5), Color(0xFF0D47A1)],
          ),
        ),
      );
    }

    return Stack(
      fit: StackFit.expand,
      children: List.generate(_backgrounds.length, (i) {
        final isActive = i == _currentIndex;
        return AnimatedOpacity(
          opacity: isActive ? 1.0 : 0.0,
          duration: const Duration(milliseconds: 900),
          curve: Curves.easeInOut,
          child: CachedNetworkImage(
            imageUrl: _backgrounds[i],
            fit: BoxFit.cover,
            alignment: Alignment.center,
            placeholder: (_, __) => const SizedBox.shrink(),
            errorWidget: (_, __, ___) =>
                Container(color: _cs.surfaceContainerHighest),
          ),
        );
      }),
    );
  }

  // ============================================================
  Widget _buildLogo() {
    final hasLogo = _logoUrl != null;

    return Container(
      width: 72,
      height: 72,
      decoration: BoxDecoration(
        color: Colors.white,
        shape: BoxShape.circle,
        border: Border.all(color: Colors.white, width: 3),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: .4),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: hasLogo
          ? CachedNetworkImage(
              imageUrl: _logoUrl!,
              fit: BoxFit.cover,
              placeholder: (_, __) => _logoFallback(),
              errorWidget: (_, __, ___) => _logoFallback(),
            )
          : _logoFallback(),
    );
  }

  Widget _logoFallback() {
    return Container(
      color: Colors.white,
      alignment: Alignment.center,
      child: Text(_icon, style: const TextStyle(fontSize: 36)),
    );
  }

  // ============================================================
  Widget _sectionTitle(IconData icon, String text) {
    return SafeRow(
      children: [
        Container(
          width: 4,
          height: 18,
          decoration: BoxDecoration(
            color: _cs.primary,
            borderRadius: BorderRadius.circular(2),
          ),
        ),
        const SizedBox(width: 8),
        Icon(icon, size: 15, color: _cs.primary),
        const SizedBox(width: 5),
        Text(
          text,
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w900,
            color: _cs.onSurface,
          ),
        ),
      ],
    );
  }

  // ============================================================
  Widget _buildBottomButton() {
    final storeAccent = _isDark
        ? const Color(0xFFFF8A8A)
        : const Color(0xFFFF6B6B);

    return Container(
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
      decoration: BoxDecoration(
        color: _cs.surface,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: _isDark ? .0 : .08),
            blurRadius: 16,
            offset: const Offset(0, -4),
          ),
        ],
        border: Border(
          top: BorderSide(color: _cs.outlineVariant.withValues(alpha: .4)),
        ),
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          width: double.infinity,
          height: 54,
          child: ElevatedButton.icon(
            onPressed: () {
              Navigator.pop(context);
              widget.onEnter();
            },
            icon: const Icon(Icons.shopping_bag_rounded, size: 20),
            label: Text(
              AppStrings.t(
                'تصفح المنتجات',
                'Browse products',
                'Parcourir les produits',
              ),
              style: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.3,
              ),
            ),
            style: ElevatedButton.styleFrom(
              backgroundColor: storeAccent,
              foregroundColor: _isDark ? const Color(0xFF2A0505) : Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppRadius.md),
              ),
              elevation: 0,
            ),
          ),
        ),
      ),
    );
  }
}
