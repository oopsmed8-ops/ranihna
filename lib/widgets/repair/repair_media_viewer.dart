// lib/widgets/repair/repair_media_viewer.dart

import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../models/repair_service_model.dart';
import '../../core/app_strings.dart';
import '../../core/app_locale.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_radius.dart';

import 'package:test_flutter/widgets/common/safe_row.dart';
class RepairMediaViewer extends StatelessWidget {
  final List<RepairMediaModel> media;
  final bool compact;

  const RepairMediaViewer({
    super.key,
    required this.media,
    this.compact = false,
  });

  bool get _hasMedia => media.isNotEmpty;

  ColorScheme _cs(BuildContext c) => Theme.of(c).colorScheme;
  bool _isDark(BuildContext c) => Theme.of(c).brightness == Brightness.dark;

  Color _textPrimary(BuildContext c) => _cs(c).onSurface;
  Color _textSecondary(BuildContext c) => _cs(c).onSurfaceVariant;
  Color _textHint(BuildContext c) =>
      _cs(c).onSurfaceVariant.withValues(alpha: .55);
  Color _border(BuildContext c) => _cs(c).outlineVariant.withValues(alpha: .5);

  // ============================================================
  @override
  Widget build(BuildContext context) {
    if (!_hasMedia) return const SizedBox.shrink();

    final images = media.where((m) => m.isImage).toList();
    final videos = media.where((m) => m.isVideo).toList();
    final audios = media.where((m) => m.isAudio).toList();
    final files = media.where((m) => m.isFile).toList();

    return Directionality(
      textDirection: AppLocaleController.instance.direction,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // العداد
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                if (images.isNotEmpty)
                  _countChip(
                    context,
                    icon: Icons.image_rounded,
                    label: AppStrings.t('صور', 'Images', 'Images'),
                    count: images.length,
                    color: _isDark(context)
                        ? const Color(0xFFFF8A8A)
                        : AppColors.store,
                  ),
                if (videos.isNotEmpty)
                  _countChip(
                    context,
                    icon: Icons.videocam_rounded,
                    label: AppStrings.t('فيديو', 'Videos', 'Vidéos'),
                    count: videos.length,
                    color: _isDark(context)
                        ? const Color(0xFFEF9A9A)
                        : AppColors.error,
                  ),
                if (audios.isNotEmpty)
                  _countChip(
                    context,
                    icon: Icons.mic_rounded,
                    label: AppStrings.t('صوتيات', 'Audios', 'Audios'),
                    count: audios.length,
                    color: _isDark(context)
                        ? const Color(0xFFFFB74D)
                        : AppColors.warning,
                  ),
                if (files.isNotEmpty)
                  _countChip(
                    context,
                    icon: Icons.description_rounded,
                    label: AppStrings.t('ملفات', 'Files', 'Fichiers'),
                    count: files.length,
                    color: _isDark(context)
                        ? const Color(0xFF64B5F6)
                        : AppColors.info,
                  ),
              ],
            ),
          ),

          // الصور
          if (images.isNotEmpty) ...[
            _sectionLabel(
              context,
              AppStrings.t('الصور', 'Images', 'Images'),
              Icons.photo_library_rounded,
            ),
            const SizedBox(height: 8),
            _imageGrid(images, context),
            const SizedBox(height: 14),
          ],

          // الفيديو
          if (videos.isNotEmpty) ...[
            _sectionLabel(
              context,
              AppStrings.t('الفيديو', 'Videos', 'Vidéos'),
              Icons.videocam_rounded,
            ),
            const SizedBox(height: 8),
            ...videos.map((v) => _videoTile(v, context)),
            const SizedBox(height: 14),
          ],

          // الصوت
          if (audios.isNotEmpty) ...[
            _sectionLabel(
              context,
              AppStrings.t(
                'التسجيلات الصوتية',
                'Audio recordings',
                'Enregistrements audio',
              ),
              Icons.audiotrack_rounded,
            ),
            const SizedBox(height: 8),
            ...audios.map((a) => _audioTile(a, context)),
            const SizedBox(height: 14),
          ],

          // الملفات
          if (files.isNotEmpty) ...[
            _sectionLabel(
              context,
              AppStrings.t('الملفات', 'Files', 'Fichiers'),
              Icons.attach_file_rounded,
            ),
            const SizedBox(height: 8),
            ...files.map((f) => _fileTile(f, context)),
          ],
        ],
      ),
    );
  }

  // ============================================================
  // Image Grid
  // ============================================================
  Widget _imageGrid(List<RepairMediaModel> images, BuildContext context) {
    final count = images.length;
    final isCompact = compact || count > 3;

    if (count == 1) {
      return _singleImage(images.first, context, height: 200);
    }

    if (count == 2) {
      return Row(
        children: [
          Expanded(child: _singleImage(images[0], context, height: 140)),
          const SizedBox(width: 6),
          Expanded(child: _singleImage(images[1], context, height: 140)),
        ],
      );
    }

    return GridView.count(
      crossAxisCount: isCompact ? 3 : 2,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      mainAxisSpacing: 6,
      crossAxisSpacing: 6,
      childAspectRatio: 1.0,
      children: images.take(9).map((m) {
        return _singleImage(m, context, height: 100);
      }).toList(),
    );
  }

  Widget _singleImage(
    RepairMediaModel m,
    BuildContext context, {
    double height = 140,
  }) {
    final cs = _cs(context);

    return GestureDetector(
      onTap: () => _openImage(context, m.fileUrl),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(AppRadius.md),
        child: SizedBox(
          height: height,
          child: CachedNetworkImage(
            imageUrl: m.fileUrl,
            fit: BoxFit.cover,
            placeholder: (_, __) => Container(
              color: cs.surfaceContainerHighest,
              child: const Center(
                child: SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
              ),
            ),
            errorWidget: (_, __, ___) => Container(
              color: cs.surfaceContainerHighest,
              alignment: Alignment.center,
              child: Icon(
                Icons.broken_image_rounded,
                color: _textHint(context),
                size: 32,
              ),
            ),
          ),
        ),
      ),
    );
  }

  // ============================================================
  // Video Tile
  // ============================================================
  Widget _videoTile(RepairMediaModel m, BuildContext context) {
    final cs = _cs(context);
    final thumb = m.thumbnailUrl;

    return Container(
      margin: const EdgeInsets.only(bottom: 6),
      decoration: BoxDecoration(
        color: cs.surface,
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: _border(context)),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => _openUrl(m.fileUrl),
        child: Row(
          children: [
            SizedBox(
              width: 80,
              height: 60,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  if (thumb != null && thumb.isNotEmpty)
                    CachedNetworkImage(
                      imageUrl: thumb,
                      fit: BoxFit.cover,
                      placeholder: (_, __) => Container(color: Colors.black87),
                      errorWidget: (_, __, ___) =>
                          Container(color: Colors.black87),
                    )
                  else
                    Container(color: Colors.black87),
                  const Center(
                    child: Icon(
                      Icons.play_circle_fill_rounded,
                      color: Colors.white,
                      size: 28,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    AppStrings.t('فيديو', 'Video', 'Vidéo'),
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                      color: _textPrimary(context),
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    m.sizeLabel,
                    style: TextStyle(
                      fontSize: 10.5,
                      color: _textSecondary(context),
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
            Icon(
              Icons.open_in_new_rounded,
              size: 18,
              color: _textHint(context),
            ),
            const SizedBox(width: 10),
          ],
        ),
      ),
    );
  }

  // ============================================================
  // Audio Tile
  // ============================================================
  Widget _audioTile(RepairMediaModel m, BuildContext context) {
    final cs = _cs(context);
    final isDark = _isDark(context);
    final color = isDark ? const Color(0xFFFFB74D) : AppColors.warning;

    return Container(
      margin: const EdgeInsets.only(bottom: 6),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: cs.surface,
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: _border(context)),
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: color.withValues(alpha: .12),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(Icons.audiotrack_rounded, color: color, size: 22),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  m.originalFilename ??
                      AppStrings.t(
                        'تسجيل صوتي',
                        'Audio recording',
                        'Enregistrement audio',
                      ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w800,
                    color: _textPrimary(context),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  m.sizeLabel,
                  style: TextStyle(
                    fontSize: 10.5,
                    color: _textSecondary(context),
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            onPressed: () => _openUrl(m.fileUrl),
            icon: Icon(Icons.play_circle_rounded, color: color),
            tooltip: AppStrings.t('تشغيل', 'Play', 'Lire'),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // File Tile
  // ============================================================
  Widget _fileTile(RepairMediaModel m, BuildContext context) {
    final cs = _cs(context);
    final isDark = _isDark(context);
    final color = isDark ? const Color(0xFF64B5F6) : AppColors.info;

    return Container(
      margin: const EdgeInsets.only(bottom: 6),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: cs.surface,
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: _border(context)),
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: color.withValues(alpha: .12),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(Icons.description_rounded, color: color, size: 22),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  m.originalFilename ?? AppStrings.t('ملف', 'File', 'Fichier'),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w800,
                    color: _textPrimary(context),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  m.sizeLabel,
                  style: TextStyle(
                    fontSize: 10.5,
                    color: _textSecondary(context),
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            onPressed: () => _openUrl(m.fileUrl),
            icon: Icon(Icons.download_rounded, color: color),
            tooltip: AppStrings.t('فتح', 'Open', 'Ouvrir'),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // Helpers
  // ============================================================
  Widget _sectionLabel(BuildContext context, String text, IconData icon) {
    final isDark = _isDark(context);
    final color = isDark ? const Color(0xFF72DED4) : AppColors.repair;

    return SafeRow(
      children: [
        Container(
          width: 3,
          height: 14,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(2),
          ),
        ),
        const SizedBox(width: 6),
        Icon(icon, size: 14, color: color),
        const SizedBox(width: 5),
        Text(
          text,
          style: TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w800,
            color: _textPrimary(context),
          ),
        ),
      ],
    );
  }

  Widget _countChip(
    BuildContext context, {
    required IconData icon,
    required String label,
    required int count,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: .10),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: color.withValues(alpha: .28)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: color),
          const SizedBox(width: 5),
          Flexible(child: Text(
            label, maxLines: 1, overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 10.5,
              color: color,
              fontWeight: FontWeight.w800,
            ),
          )),
          const SizedBox(width: 5),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
            decoration: BoxDecoration(
              color: color.withValues(alpha: .18),
              borderRadius: BorderRadius.circular(999),
            ),
            child: Text(
              '$count',
              style: TextStyle(
                fontSize: 10,
                color: color,
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _openImage(BuildContext context, String url) {
    showDialog(
      context: context,
      builder: (_) => Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.all(16),
        child: Stack(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(AppRadius.lg),
              child: InteractiveViewer(
                minScale: 0.5,
                maxScale: 4.0,
                child: CachedNetworkImage(
                  imageUrl: url,
                  fit: BoxFit.contain,
                  placeholder: (_, __) => const Center(
                    child: CircularProgressIndicator(color: Colors.white),
                  ),
                  errorWidget: (_, __, ___) => const Icon(
                    Icons.broken_image_rounded,
                    color: Colors.white,
                    size: 60,
                  ),
                ),
              ),
            ),
            Positioned(
              top: 8,
              right: 8,
              child: Material(
                color: Colors.black.withValues(alpha: 0.6),
                shape: const CircleBorder(),
                child: InkWell(
                  customBorder: const CircleBorder(),
                  onTap: () => Navigator.pop(context),
                  child: const Padding(
                    padding: EdgeInsets.all(8),
                    child: Icon(
                      Icons.close_rounded,
                      color: Colors.white,
                      size: 20,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _openUrl(String url) async {
    try {
      final uri = Uri.parse(url);
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
      }
    } catch (_) {}
  }
}
