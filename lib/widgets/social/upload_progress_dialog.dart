import 'package:flutter/material.dart';
import '../../core/app_strings.dart';
import '../../theme/app_radius.dart';

class UploadProgressDialog extends StatelessWidget {
  final double progress;
  final int currentIndex;
  final int totalFiles;
  final String currentFilename;

  const UploadProgressDialog({
    super.key,
    required this.progress,
    required this.currentIndex,
    required this.totalFiles,
    required this.currentFilename,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final percent = (progress * 100).clamp(0, 100).toStringAsFixed(0);

    return Dialog(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.xl),
      ),
      backgroundColor: cs.surface,
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // ═══ Icon ═══
            Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                color: cs.primary.withValues(alpha: .12),
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.cloud_upload_rounded,
                color: cs.primary,
                size: 36,
              ),
            ),
            const SizedBox(height: 16),

            // ═══ Title ═══
            Text(
              AppStrings.t(
                'جاري الرفع...',
                'Uploading...',
                'Téléchargement...',
              ),
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w900,
                color: cs.onSurface,
              ),
            ),

            // ═══ File counter ═══
            if (totalFiles > 1) ...[
              const SizedBox(height: 4),
              Text(
                AppStrings.t(
                  'ملف ${currentIndex + 1} من $totalFiles',
                  'File ${currentIndex + 1} of $totalFiles',
                  'Fichier ${currentIndex + 1} sur $totalFiles',
                ),
                style: TextStyle(fontSize: 11.5, color: cs.onSurfaceVariant),
              ),
            ],

            const SizedBox(height: 20),

            // ═══ Progress Bar ═══
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: LinearProgressIndicator(
                value: progress,
                minHeight: 10,
                backgroundColor: cs.surfaceContainerHighest,
                valueColor: AlwaysStoppedAnimation<Color>(cs.primary),
              ),
            ),
            const SizedBox(height: 10),

            // ═══ Filename + Percent ═══
            Row(
              children: [
                Expanded(
                  child: Text(
                    currentFilename,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 11, color: cs.onSurfaceVariant),
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: cs.primary.withValues(alpha: .12),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    '$percent%',
                    style: TextStyle(
                      fontWeight: FontWeight.w900,
                      color: cs.primary,
                      fontSize: 12.5,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
