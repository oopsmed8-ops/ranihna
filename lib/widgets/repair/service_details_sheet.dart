import 'package:flutter/material.dart';
import '../../models/repair_service_model.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_radius.dart';
import '../../theme/app_text_styles.dart';
import '../common/app_button.dart';

class ServiceDetailsSheet extends StatelessWidget {
  final RepairServiceModel service;
  final VoidCallback onRequest;

  const ServiceDetailsSheet({
    super.key,
    required this.service,
    required this.onRequest,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
      decoration: const BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.xxl)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // handle
          Center(
            child: Container(
              width: 44, height: 4,
              decoration: BoxDecoration(
                color: AppColors.border,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: 16),

          // Header
          Row(
            children: [
              Container(
                width: 52, height: 52,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF4ECDC4), Color(0xFF2AA89F)],
                  ),
                  borderRadius: BorderRadius.circular(AppRadius.md),
                ),
                child: Text(service.icon,
                    style: const TextStyle(fontSize: 26)),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(service.name, style: AppTextStyles.h3),
                    if (service.duration.isNotEmpty)
                      Text('⏱️ ${service.duration}',
                          style: AppTextStyles.caption),
                  ],
                ),
              ),
            ],
          ),

          const SizedBox(height: 16),

          if (service.description.isNotEmpty)
            Text(service.description, style: AppTextStyles.body),

          const SizedBox(height: 16),

          // Items
          if (service.items.isNotEmpty) ...[
            Text('🛠️ الخدمات الفرعية', style: AppTextStyles.title),
            const SizedBox(height: 8),
            ...service.items.map((item) => Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Row(
                    children: [
                      const Icon(Icons.check_circle,
                          size: 18, color: AppColors.success),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(item.name, style: AppTextStyles.body),
                      ),
                      if (item.price > 0)
                        Text('${item.price.toStringAsFixed(0)} DA',
                            style: AppTextStyles.price),
                    ],
                  ),
                )),
            const SizedBox(height: 12),
          ],

          // Price
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.success.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(AppRadius.md),
            ),
            child: Row(
              children: [
                const Icon(Icons.payments_outlined,
                    color: AppColors.success),
                const SizedBox(width: 8),
                Text(
                  service.price > 0
                      ? '${service.price.toStringAsFixed(0)} DA'
                      : 'حسب التقييم',
                  style: AppTextStyles.price.copyWith(fontSize: 18),
                ),
              ],
            ),
          ),

          const SizedBox(height: 20),

          AppButton(
            label: '📝 طلب تصليح',
            onPressed: onRequest,
            icon: Icons.build_circle_outlined,
          ),
        ],
      ),
    );
  }
}