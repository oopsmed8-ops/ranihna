import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../../core/app_strings.dart';
import '../../theme/app_radius.dart';

import 'package:test_flutter/widgets/common/safe_row.dart';
class AdCard extends StatelessWidget {
  final Map<String, dynamic> ad;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final VoidCallback onToggle;

  const AdCard({
    super.key,
    required this.ad,
    required this.onEdit,
    required this.onDelete,
    required this.onToggle,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final title = ad['title']?.toString() ?? '';
    final description = ad['description']?.toString() ?? '';
    final imageUrl = ad['image_url']?.toString() ?? '';
    final isActive = ad['is_active'] == true || ad['is_active'] == 1;
    final priority = _parseInt(ad['priority']) ?? 0;
    final clicks = _parseInt(ad['clicks_count']) ?? 0;
    final views = _parseInt(ad['views_count']) ?? 0;

    final statusColor = isActive
        ? (isDark ? const Color(0xFF81C784) : const Color(0xFF43A047))
        : cs.onSurfaceVariant;

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      decoration: BoxDecoration(
        color: cs.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: isActive
              ? statusColor.withValues(alpha: .35)
              : cs.outlineVariant.withValues(alpha: .5),
          width: 1.2,
        ),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // ═══ Image with Overlay ═══
            Stack(
              children: [
                SizedBox(
                  height: 170,
                  width: double.infinity,
                  child: imageUrl.isNotEmpty
                      ? CachedNetworkImage(
                          imageUrl: imageUrl,
                          fit: BoxFit.cover,
                          placeholder: (_, __) => Container(
                            color: cs.surfaceContainerHighest,
                            child: const Center(
                              child: SizedBox(
                                width: 22,
                                height: 22,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              ),
                            ),
                          ),
                          errorWidget: (_, __, ___) => Container(
                            color: cs.surfaceContainerHighest,
                            child: Icon(
                              Icons.broken_image_outlined,
                              color: cs.onSurfaceVariant.withValues(alpha: .5),
                              size: 40,
                            ),
                          ),
                        )
                      : Container(
                          color: cs.surfaceContainerHighest,
                          child: Icon(
                            Icons.campaign_outlined,
                            color: cs.onSurfaceVariant.withValues(alpha: .5),
                            size: 44,
                          ),
                        ),
                ),

                // Gradient أسفل الصورة
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 0,
                  child: Container(
                    padding: const EdgeInsets.fromLTRB(14, 30, 14, 12),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Colors.transparent,
                          Colors.black.withValues(alpha: 0.75),
                        ],
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title.isEmpty
                              ? AppStrings.t(
                                  'بدون عنوان',
                                  'Untitled',
                                  'Sans titre',
                                )
                              : title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 15.5,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        if (description.isNotEmpty) ...[
                          const SizedBox(height: 2),
                          Text(
                            description,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.85),
                              fontSize: 12,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),

                // ═══ Status Badge ═══
                Positioned(
                  top: 10,
                  left: 10,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: statusColor,
                      borderRadius: BorderRadius.circular(999),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.25),
                          blurRadius: 6,
                        ),
                      ],
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          isActive
                              ? Icons.visibility_rounded
                              : Icons.visibility_off_rounded,
                          color: Colors.white,
                          size: 12,
                        ),
                        const SizedBox(width: 4),
                        Flexible(child: Text(
                          isActive
                              ? AppStrings.t('مفعّل', 'Active', 'Actif')
                              : AppStrings.t('معطّل', 'Disabled', 'Désactivé'), maxLines: 1, overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                          ),
                        )),
                      ],
                    ),
                  ),
                ),

                // ═══ Priority Badge ═══
                if (priority > 0)
                  Positioned(
                    top: 10,
                    right: 10,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.55),
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(
                          color: Colors.white.withValues(alpha: .35),
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.priority_high_rounded,
                            color: Colors.amber,
                            size: 12,
                          ),
                          const SizedBox(width: 3),
                          Flexible(child: Text(
                            '$priority', maxLines: 1, overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                            ),
                          )),
                        ],
                      ),
                    ),
                  ),
              ],
            ),

            // ═══ Stats ═══
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 10, 14, 0),
              child: Row(
                children: [
                  _statChip(
                    cs,
                    icon: Icons.visibility_rounded,
                    value: '$views',
                    label: AppStrings.t('مشاهدة', 'views', 'vues'),
                  ),
                  const SizedBox(width: 8),
                  _statChip(
                    cs,
                    icon: Icons.touch_app_rounded,
                    value: '$clicks',
                    label: AppStrings.t('نقرة', 'clicks', 'clics'),
                  ),
                ],
              ),
            ),

            // ═══ Actions ═══
            const SizedBox(height: 6),
            Divider(height: 1, color: cs.outlineVariant.withValues(alpha: .5)),
            Row(
              children: [
                Expanded(
                  child: _action(
                    context,
                    icon: isActive
                        ? Icons.visibility_off_rounded
                        : Icons.visibility_rounded,
                    label: isActive
                        ? AppStrings.t('تعطيل', 'Disable', 'Désactiver')
                        : AppStrings.t('تفعيل', 'Enable', 'Activer'),
                    color: isActive ? cs.onSurfaceVariant : cs.primary,
                    onTap: onToggle,
                  ),
                ),
                _divider(cs),
                Expanded(
                  child: _action(
                    context,
                    icon: Icons.edit_rounded,
                    label: AppStrings.t('تعديل', 'Edit', 'Modifier'),
                    color: cs.primary,
                    onTap: onEdit,
                  ),
                ),
                _divider(cs),
                Expanded(
                  child: _action(
                    context,
                    icon: Icons.delete_rounded,
                    label: AppStrings.t('حذف', 'Delete', 'Supprimer'),
                    color: cs.error,
                    onTap: onDelete,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  // ============================================================
  Widget _statChip(
    ColorScheme cs, {
    required IconData icon,
    required String value,
    required String label,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: cs.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: cs.outlineVariant.withValues(alpha: .5)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: cs.onSurfaceVariant),
          const SizedBox(width: 5),
          Flexible(child: Text(
            value, maxLines: 1, overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w900,
              color: cs.onSurface,
            ),
          )),
          const SizedBox(width: 3),
          Flexible(child: Text(
            label, maxLines: 1, overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 10.5,
              fontWeight: FontWeight.w600,
              color: cs.onSurfaceVariant,
            ),
          )),
        ],
      ),
    );
  }

  Widget _action(
    BuildContext context, {
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 10),
          child: SafeRow(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, color: color, size: 16),
              const SizedBox(width: 5),
              Text(
                label,
                style: TextStyle(
                  color: color,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _divider(ColorScheme cs) => Container(
    width: 1,
    height: 32,
    color: cs.outlineVariant.withValues(alpha: .5),
  );

  static int? _parseInt(dynamic v) {
    if (v == null) return null;
    if (v is int) return v;
    if (v is num) return v.toInt();
    return int.tryParse(v.toString());
  }
}
