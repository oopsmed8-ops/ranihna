// lib/widgets/repair/service_details_sheet.dart

import 'dart:async';
import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../../models/repair_service_model.dart';
import '../../theme/app_radius.dart';
import '../../core/app_strings.dart';

import 'package:test_flutter/widgets/common/safe_row.dart';
class ServiceDetailsSheet extends StatefulWidget {
  final RepairServiceModel service;
  final VoidCallback onRequest;

  const ServiceDetailsSheet({
    super.key,
    required this.service,
    required this.onRequest,
  });

  @override
  State<ServiceDetailsSheet> createState() => _ServiceDetailsSheetState();
}

class _ServiceDetailsSheetState extends State<ServiceDetailsSheet> {
  int _currentIndex = 0;
  Timer? _timer;

  String get _name => widget.service.name;

  String? get _logoUrl => widget.service.imageUrl;

  String get _description {
    final d = widget.service.description;
    return d.isEmpty
        ? AppStrings.t(
            'خدمة تصليح احترافية بأيدي مختصين.',
            'Professional repair service by specialists.',
            'Service de réparation professionnel par des spécialistes.',
          )
        : d;
  }

  List<String> get _backgrounds {
    final list = <String>[];
    if (widget.service.hasImage) list.add(widget.service.imageUrl!);
    list.addAll(
      widget.service.media.where((m) => m.isImage).map((m) => m.fileUrl),
    );
    return list;
  }

  // Meta chips (بدون إيموجي)
  List<_MetaChip> get _metaChips {
    final list = <_MetaChip>[];

    if (widget.service.showPrice) {
      list.add(
        _MetaChip(
          icon: Icons.attach_money_rounded,
          label: widget.service.price > 0
              ? '${widget.service.price.toStringAsFixed(0)} DA'
              : AppStrings.t('حسب التقييم', 'On assessment', 'Sur évaluation'),
          colorType: _MetaColorType.price,
        ),
      );
    }

    if (widget.service.showDuration &&
        widget.service.duration.trim().isNotEmpty) {
      list.add(
        _MetaChip(
          icon: Icons.schedule_rounded,
          label: widget.service.duration,
          colorType: _MetaColorType.duration,
        ),
      );
    }

    if (widget.service.category.isNotEmpty &&
        widget.service.category != 'general') {
      list.add(
        _MetaChip(
          icon: Icons.folder_rounded,
          label: widget.service.category,
          colorType: _MetaColorType.category,
        ),
      );
    }

    return list;
  }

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
  ColorScheme get _cs => Theme.of(context).colorScheme;
  bool get _isDark => Theme.of(context).brightness == Brightness.dark;
  Color get _repairColor =>
      _isDark ? const Color(0xFF72DED4) : const Color(0xFF4ECDC4);

  // ============================================================
  @override
  Widget build(BuildContext context) {
    return DraggableScrollableSheet(
      initialChildSize: 0.7,
      minChildSize: 0.45,
      maxChildSize: 0.92,
      builder: (_, scrollCtrl) {
        return Container(
          decoration: BoxDecoration(
            color: _cs.surface,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
          ),
          child: Column(
            children: [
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
              Expanded(
                child: SingleChildScrollView(
                  controller: scrollCtrl,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _buildHeroHeader(),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(20, 24, 20, 0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _sectionTitle(
                              Icons.description_outlined,
                              AppStrings.t(
                                'عن الخدمة',
                                'About the service',
                                'À propos du service',
                              ),
                            ),
                            const SizedBox(height: 10),
                            Text(
                              _description,
                              style: TextStyle(
                                fontSize: 14,
                                height: 1.7,
                                color: _cs.onSurface,
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (_metaChips.isNotEmpty) ...[
                        const SizedBox(height: 24),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 20),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _sectionTitle(
                                Icons.tag_rounded,
                                AppStrings.t('التفاصيل', 'Details', 'Détails'),
                              ),
                              const SizedBox(height: 12),
                              Wrap(
                                spacing: 8,
                                runSpacing: 8,
                                children: _metaChips
                                    .map((c) => _buildChip(c))
                                    .toList(),
                              ),
                            ],
                          ),
                        ),
                      ],
                      if (widget.service.items.isNotEmpty) ...[
                        const SizedBox(height: 24),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 20),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _sectionTitle(
                                Icons.build_outlined,
                                AppStrings.t(
                                  'الخدمات الفرعية',
                                  'Sub-services',
                                  'Sous-services',
                                ),
                              ),
                              const SizedBox(height: 12),
                              ...widget.service.items.map((item) {
                                return Container(
                                  margin: const EdgeInsets.only(bottom: 8),
                                  padding: const EdgeInsets.all(12),
                                  decoration: BoxDecoration(
                                    color: _cs.surfaceContainerHighest,
                                    borderRadius: BorderRadius.circular(
                                      AppRadius.md,
                                    ),
                                    border: Border.all(
                                      color: _cs.outlineVariant,
                                    ),
                                  ),
                                  child: Row(
                                    children: [
                                      Container(
                                        width: 32,
                                        height: 32,
                                        alignment: Alignment.center,
                                        decoration: BoxDecoration(
                                          color: _repairColor.withValues(
                                            alpha: 0.12,
                                          ),
                                          borderRadius: BorderRadius.circular(
                                            8,
                                          ),
                                        ),
                                        child: Icon(
                                          Icons.check_circle_rounded,
                                          size: 16,
                                          color: _repairColor,
                                        ),
                                      ),
                                      const SizedBox(width: 10),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Text(
                                              item.name,
                                              style: TextStyle(
                                                fontSize: 13,
                                                fontWeight: FontWeight.w700,
                                                color: _cs.onSurface,
                                              ),
                                            ),
                                            if (item.description.isNotEmpty)
                                              Text(
                                                item.description,
                                                maxLines: 2,
                                                overflow: TextOverflow.ellipsis,
                                                style: TextStyle(
                                                  fontSize: 11,
                                                  color: _cs.onSurfaceVariant,
                                                ),
                                              ),
                                          ],
                                        ),
                                      ),
                                      if (widget.service.showPrice &&
                                          item.hasPrice)
                                        Text(
                                          '${item.price.toStringAsFixed(0)} DA',
                                          style: TextStyle(
                                            fontSize: 13,
                                            fontWeight: FontWeight.w800,
                                            color: _isDark
                                                ? const Color(0xFF81C784)
                                                : const Color(0xFF43A047),
                                          ),
                                        ),
                                    ],
                                  ),
                                );
                              }),
                            ],
                          ),
                        ),
                      ],
                      const SizedBox(height: 30),
                    ],
                  ),
                ),
              ),
              _buildBottomButton(),
            ],
          ),
        );
      },
    );
  }

  // ============================================================
  Widget _buildChip(_MetaChip chip) {
    final color = _chipColor(chip.colorType);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      decoration: BoxDecoration(
        color: color.withValues(alpha: .10),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: color.withValues(alpha: .25)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(chip.icon, size: 13, color: color),
          const SizedBox(width: 5),
          Flexible(child: Text(
            chip.label, maxLines: 1, overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: color,
            ),
          )),
        ],
      ),
    );
  }

  Color _chipColor(_MetaColorType type) {
    switch (type) {
      case _MetaColorType.price:
        return _isDark ? const Color(0xFF81C784) : const Color(0xFF43A047);
      case _MetaColorType.duration:
        return _isDark ? const Color(0xFFFFB74D) : const Color(0xFFF57C00);
      case _MetaColorType.category:
        return _isDark ? const Color(0xFF64B5F6) : const Color(0xFF1E88E5);
    }
  }

  // ============================================================
  Widget _buildHeroHeader() {
    return SizedBox(
      height: 240,
      child: Stack(
        fit: StackFit.expand,
        children: [
          ClipRRect(
            borderRadius: const BorderRadius.vertical(
              bottom: Radius.circular(24),
            ),
            child: _buildBackgroundCarousel(),
          ),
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
                      Colors.black.withValues(alpha: 0.35),
                      Colors.black.withValues(alpha: 0.88),
                    ],
                    stops: const [0.0, 0.55, 1.0],
                  ),
                ),
              ),
            ),
          ),
          Positioned(
            top: 12,
            right: 12,
            child: Material(
              color: Colors.black.withValues(alpha: 0.4),
              shape: const CircleBorder(),
              child: InkWell(
                customBorder: const CircleBorder(),
                onTap: () => Navigator.pop(context),
                child: const Padding(
                  padding: EdgeInsets.all(8),
                  child: Icon(
                    Icons.close_rounded,
                    color: Colors.white,
                    size: 18,
                  ),
                ),
              ),
            ),
          ),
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
                        _name,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 22,
                          fontWeight: FontWeight.w900,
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
                          horizontal: 9,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color:
                              (_isDark
                                      ? const Color(0xFF72DED4)
                                      : const Color(0xFF4ECDC4))
                                  .withValues(alpha: 0.9),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.check_circle_rounded,
                              color: _isDark
                                  ? const Color(0xFF06213A)
                                  : Colors.white,
                              size: 11,
                            ),
                            const SizedBox(width: 4),
                            Flexible(child: Text(
                              AppStrings.t(
                                'خدمة نشطة',
                                'Active service',
                                'Service actif',
                              ), maxLines: 1, overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: _isDark
                                    ? const Color(0xFF06213A)
                                    : Colors.white,
                                fontSize: 10,
                                fontWeight: FontWeight.w800,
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
    final images = _backgrounds;

    if (images.isEmpty) {
      return Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: _isDark
                ? [const Color(0xFF1A2332), const Color(0xFF0F1620)]
                : [const Color(0xFF4ECDC4), const Color(0xFF2AA89F)],
          ),
        ),
        alignment: Alignment.center,
        child: Icon(
          Icons.build_circle_rounded,
          size: 90,
          color: Colors.white.withValues(alpha: .5),
        ),
      );
    }

    return Stack(
      fit: StackFit.expand,
      children: List.generate(images.length, (i) {
        final isActive = i == _currentIndex;
        return AnimatedOpacity(
          opacity: isActive ? 1.0 : 0.0,
          duration: const Duration(milliseconds: 900),
          curve: Curves.easeInOut,
          child: CachedNetworkImage(
            imageUrl: images[i],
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
    final hasLogo = _logoUrl != null && _logoUrl!.isNotEmpty;

    return Container(
      width: 72,
      height: 72,
      decoration: BoxDecoration(
        color: Colors.white,
        shape: BoxShape.circle,
        border: Border.all(color: Colors.white, width: 3),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.4),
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
      child: Icon(
        Icons.build_circle_rounded,
        size: 34,
        color: _isDark ? const Color(0xFF72DED4) : const Color(0xFF4ECDC4),
      ),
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
            color: _repairColor,
            borderRadius: BorderRadius.circular(2),
          ),
        ),
        const SizedBox(width: 8),
        Icon(icon, size: 15, color: _repairColor),
        const SizedBox(width: 5),
        Text(
          text,
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w800,
            color: _cs.onSurface,
          ),
        ),
      ],
    );
  }

  // ============================================================
  Widget _buildBottomButton() {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
      decoration: BoxDecoration(
        color: _cs.surface,
        border: Border(top: BorderSide(color: _cs.outlineVariant)),
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          width: double.infinity,
          height: 54,
          child: ElevatedButton.icon(
            onPressed: () {
              Navigator.pop(context);
              widget.onRequest();
            },
            icon: const Icon(Icons.build_circle_rounded, size: 20),
            label: Text(
              AppStrings.t(
                'اطلب هذه الخدمة',
                'Request this service',
                'Demander ce service',
              ),
              style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
            ),
            style: ElevatedButton.styleFrom(
              backgroundColor: _isDark
                  ? const Color(0xFF72DED4)
                  : const Color(0xFF4ECDC4),
              foregroundColor: _isDark ? const Color(0xFF06213A) : Colors.white,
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

// ============================================================
// Helpers
// ============================================================

enum _MetaColorType { price, duration, category }

class _MetaChip {
  final IconData icon;
  final String label;
  final _MetaColorType colorType;

  const _MetaChip({
    required this.icon,
    required this.label,
    required this.colorType,
  });
}
