// lib/widgets/common/app_error.dart

import 'package:flutter/material.dart';
import '../../core/app_strings.dart';
import '../../theme/app_radius.dart';
import 'app_button.dart';

class AppError extends StatelessWidget {
  final String message;
  final VoidCallback? onRetry;
  final IconData icon;
  final String? retryLabel;

  const AppError({
    super.key,
    required this.message,
    this.onRetry,
    this.icon = Icons.error_outline_rounded,
    this.retryLabel,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Icon في دائرة
            Container(
              width: 88,
              height: 88,
              decoration: BoxDecoration(
                color: cs.error.withValues(alpha: .10),
                shape: BoxShape.circle,
                border: Border.all(
                  color: cs.error.withValues(alpha: .20),
                  width: 1.5,
                ),
              ),
              child: Icon(icon, size: 44, color: cs.error),
            ),

            const SizedBox(height: 18),

            // Message
            Text(
              message,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 14.5,
                fontWeight: FontWeight.w600,
                color: cs.onSurface,
                height: 1.5,
              ),
            ),

            // Retry Button
            if (onRetry != null) ...[
              const SizedBox(height: 20),
              AppButton(
                label:
                    retryLabel ??
                    AppStrings.t('إعادة المحاولة', 'Retry', 'Réessayer'),
                onPressed: onRetry!,
                icon: Icons.refresh_rounded,
                color: cs.primary,
              ),
            ],
          ],
        ),
      ),
    );
  }
}
