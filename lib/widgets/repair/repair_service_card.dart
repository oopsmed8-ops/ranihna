import 'package:flutter/material.dart';
import '../../models/repair_service_model.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_radius.dart';
import '../../theme/app_shadows.dart';
import '../../theme/app_text_styles.dart';

class RepairServiceCard extends StatelessWidget {
  final RepairServiceModel service;
  final VoidCallback onTap;

  const RepairServiceCard({
    super.key,
    required this.service,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      child: Material(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        child: InkWell(
          borderRadius: BorderRadius.circular(AppRadius.lg),
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(AppRadius.lg),
              boxShadow: AppShadows.soft,
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Icon
                Container(
                  width: 56,
                  height: 56,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFF4ECDC4), Color(0xFF2AA89F)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(AppRadius.md),
                  ),
                  child: Text(
                    service.icon,
                    style: const TextStyle(fontSize: 26),
                  ),
                ),
                const SizedBox(width: 12),

                // Content
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(service.name, style: AppTextStyles.title),
                      const SizedBox(height: 4),
                      if (service.description.isNotEmpty)
                        Text(
                          service.description,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: AppTextStyles.caption,
                        ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          if (service.price > 0)
                            _chip(
                              '💰 ${service.price.toStringAsFixed(0)} DA',
                              AppColors.success,
                            )
                          else
                            _chip('💰 حسب التقييم', AppColors.info),
                          if (service.duration.isNotEmpty) ...[
                            const SizedBox(width: 6),
                            _chip('⏱️ ${service.duration}', AppColors.warning),
                          ],
                        ],
                      ),
                    ],
                  ),
                ),

                const Icon(Icons.chevron_left, color: AppColors.textHint),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _chip(String label, Color c) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: c.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(AppRadius.pill),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 11,
          color: c,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}