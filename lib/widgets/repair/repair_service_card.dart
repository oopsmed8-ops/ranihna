// lib/widgets/repair/repair_service_card.dart

import 'package:flutter/material.dart';
import '../../models/repair_service_model.dart';
import '../../core/app_strings.dart';
import '../../theme/app_radius.dart';
import '../store/store_header_card.dart';

class RepairServiceCard extends StatelessWidget {
  final RepairServiceModel service;
  final VoidCallback onTap;

  const RepairServiceCard({
    super.key,
    required this.service,
    required this.onTap,
  });

  // ============================================================
  // استخراج كل الصور للـ backgrounds
  // ============================================================
  List<String> get _allImages {
    final list = <String>[];
    if (service.hasImage) list.add(service.imageUrl!);
    list.addAll(service.media.where((m) => m.isImage).map((m) => m.fileUrl));
    return list;
  }

  // ============================================================
  // Meta chips (بدون إيموجي — أيقونات Material)
  // ============================================================
  List<_MetaChip> _metaChips() {
    final list = <_MetaChip>[];

    if (service.showPrice) {
      list.add(
        _MetaChip(
          icon: Icons.attach_money_rounded,
          label: service.price > 0
              ? '${service.price.toStringAsFixed(0)} DA'
              : AppStrings.t('حسب التقييم', 'On assessment', 'Sur évaluation'),
          colorType: _MetaColorType.price,
        ),
      );
    }

    if (service.showDuration && service.duration.trim().isNotEmpty) {
      list.add(
        _MetaChip(
          icon: Icons.schedule_rounded,
          label: service.duration,
          colorType: _MetaColorType.duration,
        ),
      );
    }

    if (service.items.isNotEmpty) {
      list.add(
        _MetaChip(
          icon: Icons.build_rounded,
          label: AppStrings.t(
            '${service.items.length} خدمات فرعية',
            '${service.items.length} sub-services',
            '${service.items.length} sous-services',
          ),
          colorType: _MetaColorType.count,
        ),
      );
    }

    return list;
  }

  // ============================================================
  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final repairAccent = isDark
        ? const Color(0xFF72DED4)
        : const Color(0xFF4ECDC4);

    return Material(
      color: cs.surface,
      borderRadius: BorderRadius.circular(AppRadius.xl),
      child: InkWell(
        borderRadius: BorderRadius.circular(AppRadius.xl),
        onTap: onTap,
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppRadius.xl),
            border: Border.all(
              color: cs.outlineVariant.withValues(alpha: isDark ? .35 : .55),
            ),
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // ═══ Header ═══
              StoreHeaderCard(
                title: service.name,
                icon: service.icon,
                logoUrl: service.imageUrl,
                backgrounds: _allImages,
                subtitle: service.description.isEmpty
                    ? AppStrings.t(
                        'خدمة تصليح احترافية',
                        'Professional repair service',
                        'Service de réparation professionnel',
                      )
                    : service.description,
                showCounter: false,
              ),

              // ═══ Meta Chips ═══
              if (_metaChips().isNotEmpty)
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 10, 12, 0),
                  child: Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: _metaChips()
                        .map((chip) => _buildChip(chip, cs, isDark))
                        .toList(),
                  ),
                ),

              // ═══ Bottom Row ═══
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
                child: Row(
                  children: [
                    // Status badge
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: cs.primary.withValues(alpha: .12),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.check_circle_rounded,
                            size: 12,
                            color: cs.primary,
                          ),
                          const SizedBox(width: 4),
                          Flexible(child: Text(
                            AppStrings.t('متوفر', 'Available', 'Disponible'), maxLines: 1, overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w800,
                              color: cs.primary,
                            ),
                          )),
                        ],
                      ),
                    ),

                    const Spacer(),

                    // CTA — اطلب الآن
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 7,
                      ),
                      decoration: BoxDecoration(
                        color: repairAccent,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Flexible(child: Text(
                            AppStrings.t(
                              'اطلب الآن',
                              'Request now',
                              'Demander',
                            ), maxLines: 1, overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w900,
                              color: isDark
                                  ? const Color(0xFF06213A)
                                  : Colors.white,
                            ),
                          )),
                          const SizedBox(width: 4),
                          Icon(
                            Icons.arrow_forward_rounded,
                            size: 13,
                            color: isDark
                                ? const Color(0xFF06213A)
                                : Colors.white,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ============================================================
  Widget _buildChip(_MetaChip chip, ColorScheme cs, bool isDark) {
    final color = _chipColor(chip.colorType, cs, isDark);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: .10),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: color.withValues(alpha: .25)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(chip.icon, size: 12, color: color),
          const SizedBox(width: 4),
          Flexible(child: Text(
            chip.label, maxLines: 1, overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 10.5,
              fontWeight: FontWeight.w700,
              color: color,
            ),
          )),
        ],
      ),
    );
  }

  Color _chipColor(_MetaColorType type, ColorScheme cs, bool isDark) {
    switch (type) {
      case _MetaColorType.price:
        return isDark ? const Color(0xFF81C784) : const Color(0xFF43A047);
      case _MetaColorType.duration:
        return isDark ? const Color(0xFFFFB74D) : const Color(0xFFF57C00);
      case _MetaColorType.count:
        return isDark ? const Color(0xFF64B5F6) : const Color(0xFF1E88E5);
    }
  }
}

// ============================================================
// Helpers
// ============================================================

enum _MetaColorType { price, duration, count }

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
