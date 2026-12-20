// lib/widgets/repair/repair_media_picker.dart

import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:file_picker/file_picker.dart';
import '../../models/pending_media_model.dart';
import '../../models/repair_limits_model.dart';
import '../../core/app_strings.dart';
import '../../theme/app_radius.dart';
import 'audio_recorder_sheet.dart';

import 'package:test_flutter/widgets/common/safe_row.dart';
class RepairMediaPicker extends StatefulWidget {
  final RepairLimits limits;
  final List<PendingMedia> media;
  final ValueChanged<List<PendingMedia>> onChanged;

  const RepairMediaPicker({
    super.key,
    required this.limits,
    required this.media,
    required this.onChanged,
  });

  @override
  State<RepairMediaPicker> createState() => _RepairMediaPickerState();
}

class _RepairMediaPickerState extends State<RepairMediaPicker> {
  final ImagePicker _picker = ImagePicker();

  ColorScheme get _cs => Theme.of(context).colorScheme;
  bool get _isDark => Theme.of(context).brightness == Brightness.dark;

  int _countOf(String type) =>
      widget.media.where((m) => m.mediaType == type).length;

  bool _canAdd(String type) => _countOf(type) < widget.limits.maxCountFor(type);

  // ============================================================
  // Pick Images
  // ============================================================
  Future<void> _pickImages(ImageSource source) async {
    if (!_canAdd('image')) {
      _snack(
        AppStrings.t(
          'الحد الأقصى ${widget.limits.maxImages} صور',
          'Max ${widget.limits.maxImages} images',
          'Max ${widget.limits.maxImages} images',
        ),
      );
      return;
    }

    try {
      final List<XFile> picked;
      if (source == ImageSource.camera) {
        final p = await _picker.pickImage(
          source: ImageSource.camera,
          imageQuality: 70,
          maxWidth: 1600,
          maxHeight: 1600,
        );
        picked = p == null ? [] : [p];
      } else {
        picked = await _picker.pickMultiImage(
          imageQuality: 70,
          maxWidth: 1600,
          maxHeight: 1600,
        );
      }

      if (picked.isEmpty) return;

      final remaining = widget.limits.maxImages - _countOf('image');
      final toAdd = picked.take(remaining).toList();
      final maxBytes = widget.limits.imageMaxBytes;
      final rejected = <String>[];

      for (final x in toAdd) {
        final f = File(x.path);
        final size = await f.length();
        if (size > maxBytes) {
          rejected.add(x.name);
          continue;
        }
        widget.media.add(
          PendingMedia(
            file: f,
            mediaType: 'image',
            originalName: x.name,
            sizeBytes: size,
          ),
        );
      }

      if (rejected.isNotEmpty) {
        _snack(
          AppStrings.t(
            '${rejected.length} صورة تجاوزت الحد',
            '${rejected.length} images exceeded limit',
            '${rejected.length} images trop grandes',
          ),
        );
      }
      _emit();
    } catch (e) {
      _snack('$e');
    }
  }

  // ============================================================
  Future<void> _pickVideo(ImageSource source) async {
    if (!_canAdd('video')) {
      _snack(
        AppStrings.t(
          'الحد الأقصى ${widget.limits.maxVideos} فيديو',
          'Max ${widget.limits.maxVideos} videos',
          'Max ${widget.limits.maxVideos} vidéos',
        ),
      );
      return;
    }

    try {
      final p = await _picker.pickVideo(
        source: source,
        maxDuration: const Duration(minutes: 5),
      );
      if (p == null) return;

      final f = File(p.path);
      final size = await f.length();
      if (size > widget.limits.videoMaxBytes) {
        _snack(
          AppStrings.t(
            'الفيديو يتجاوز الحد',
            'Video exceeds limit',
            'Vidéo trop grande',
          ),
        );
        return;
      }

      widget.media.add(
        PendingMedia(
          file: f,
          mediaType: 'video',
          originalName: p.name,
          sizeBytes: size,
        ),
      );
      _emit();
    } catch (e) {
      _snack('$e');
    }
  }

  // ============================================================
  Future<void> _pickAudio() async {
    if (!_canAdd('audio')) {
      _snack(
        AppStrings.t(
          'الحد الأقصى ${widget.limits.maxAudios} تسجيلات',
          'Max ${widget.limits.maxAudios} audios',
          'Max ${widget.limits.maxAudios} audios',
        ),
      );
      return;
    }

    final choice = await showModalBottomSheet<String>(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 12),
            Text(
              AppStrings.t(
                'إضافة تسجيل صوتي',
                'Add audio recording',
                'Ajouter un audio',
              ),
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w900,
                color: _cs.onSurface,
              ),
            ),
            const SizedBox(height: 8),
            ListTile(
              leading: Container(
                width: 40,
                height: 40,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: _cs.error.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(Icons.mic_rounded, color: _cs.error, size: 20),
              ),
              title: Text(
                AppStrings.t(
                  'تسجيل جديد',
                  'New recording',
                  'Nouvel enregistrement',
                ),
              ),
              subtitle: Text(
                AppStrings.t(
                  'سجّل صوتك مباشرة',
                  'Record your voice',
                  'Enregistrez votre voix',
                ),
              ),
              onTap: () => Navigator.pop(context, 'record'),
            ),
            ListTile(
              leading: Container(
                width: 40,
                height: 40,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: _cs.tertiary.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  Icons.audiotrack_rounded,
                  color: _cs.tertiary,
                  size: 20,
                ),
              ),
              title: Text(
                AppStrings.t(
                  'اختيار من الملفات',
                  'Pick from files',
                  'Choisir depuis les fichiers',
                ),
              ),
              subtitle: Text(
                AppStrings.t(
                  'ملف صوتي موجود',
                  'Existing audio file',
                  'Fichier audio existant',
                ),
              ),
              onTap: () => Navigator.pop(context, 'pick'),
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );

    if (choice == 'record') {
      final recorded = await showModalBottomSheet<File>(
        context: context,
        isScrollControlled: true,
        backgroundColor: Colors.transparent,
        builder: (_) => const AudioRecorderSheet(maxDuration: 180),
      );

      if (recorded == null) return;

      final size = await recorded.length();
      if (size > widget.limits.audioMaxBytes) {
        _snack(
          AppStrings.t(
            'التسجيل يتجاوز الحد',
            'Recording exceeds limit',
            'Enregistrement trop grand',
          ),
        );
        return;
      }

      widget.media.add(
        PendingMedia(
          file: recorded,
          mediaType: 'audio',
          originalName: 'rec_${DateTime.now().millisecondsSinceEpoch}.m4a',
          sizeBytes: size,
        ),
      );
      _emit();
    } else if (choice == 'pick') {
      try {
        final res = await FilePicker.platform.pickFiles(
          type: FileType.custom,
          allowedExtensions: [
            'mp3',
            'wav',
            'm4a',
            'aac',
            'ogg',
            'opus',
            'flac',
            'amr',
          ],
          allowMultiple: false,
        );
        if (res == null || res.files.isEmpty) return;

        final pf = res.files.first;
        if (pf.path == null) return;

        final f = File(pf.path!);
        final size = await f.length();

        if (size > widget.limits.audioMaxBytes) {
          _snack(
            AppStrings.t(
              'الملف يتجاوز الحد',
              'File exceeds limit',
              'Fichier trop grand',
            ),
          );
          return;
        }

        widget.media.add(
          PendingMedia(
            file: f,
            mediaType: 'audio',
            originalName: pf.name,
            sizeBytes: size,
          ),
        );
        _emit();
      } catch (e) {
        _snack('$e');
      }
    }
  }

  // ============================================================
  Future<void> _pickFile() async {
    if (!_canAdd('file')) {
      _snack(
        AppStrings.t(
          'الحد الأقصى ${widget.limits.maxFiles} ملفات',
          'Max ${widget.limits.maxFiles} files',
          'Max ${widget.limits.maxFiles} fichiers',
        ),
      );
      return;
    }

    try {
      final res = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: [
          'pdf',
          'doc',
          'docx',
          'odt',
          'rtf',
          'xls',
          'xlsx',
          'csv',
          'ppt',
          'pptx',
          'txt',
          'json',
          'md',
        ],
        allowMultiple: false,
      );
      if (res == null || res.files.isEmpty) return;

      final pf = res.files.first;
      if (pf.path == null) return;

      final f = File(pf.path!);
      final size = await f.length();
      if (size > widget.limits.fileMaxBytes) {
        _snack(
          AppStrings.t(
            'الملف يتجاوز الحد',
            'File exceeds limit',
            'Fichier trop grand',
          ),
        );
        return;
      }

      widget.media.add(
        PendingMedia(
          file: f,
          mediaType: 'file',
          originalName: pf.name,
          sizeBytes: size,
        ),
      );
      _emit();
    } catch (e) {
      _snack('$e');
    }
  }

  // ============================================================
  void _remove(int index) {
    setState(() => widget.media.removeAt(index));
    _emit();
  }

  void _emit() {
    if (mounted) setState(() {});
    widget.onChanged(List.from(widget.media));
  }

  void _snack(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 2),
      ),
    );
  }

  // ============================================================
  // Source Sheets
  // ============================================================
  Future<void> _pickImageSource() async {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 12),
            Text(
              AppStrings.t('إضافة صورة', 'Add image', 'Ajouter une image'),
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w900,
                color: _cs.onSurface,
              ),
            ),
            const SizedBox(height: 8),
            ListTile(
              leading: Icon(Icons.camera_alt_rounded, color: _cs.primary),
              title: Text(AppStrings.t('الكاميرا', 'Camera', 'Appareil photo')),
              onTap: () {
                Navigator.pop(context);
                _pickImages(ImageSource.camera);
              },
            ),
            ListTile(
              leading: Icon(Icons.photo_library_rounded, color: _cs.tertiary),
              title: Text(AppStrings.t('معرض الصور', 'Gallery', 'Galerie')),
              onTap: () {
                Navigator.pop(context);
                _pickImages(ImageSource.gallery);
              },
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }

  Future<void> _pickVideoSource() async {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 12),
            Text(
              AppStrings.t('إضافة فيديو', 'Add video', 'Ajouter une vidéo'),
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w900,
                color: _cs.onSurface,
              ),
            ),
            const SizedBox(height: 8),
            ListTile(
              leading: Icon(Icons.videocam_rounded, color: _cs.primary),
              title: Text(
                AppStrings.t(
                  'تصوير فيديو',
                  'Record video',
                  'Enregistrer une vidéo',
                ),
              ),
              onTap: () {
                Navigator.pop(context);
                _pickVideo(ImageSource.camera);
              },
            ),
            ListTile(
              leading: Icon(Icons.video_library_rounded, color: _cs.tertiary),
              title: Text(
                AppStrings.t(
                  'اختيار من المعرض',
                  'Pick from gallery',
                  'Choisir depuis la galerie',
                ),
              ),
              onTap: () {
                Navigator.pop(context);
                _pickVideo(ImageSource.gallery);
              },
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }

  // ============================================================
  // Build
  // ============================================================
  @override
  Widget build(BuildContext context) {
    final cs = _cs;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: _pickButton(
                icon: Icons.photo_library_rounded,
                label: AppStrings.t('صور', 'Images', 'Images'),
                color: cs.tertiary,
                count: _countOf('image'),
                max: widget.limits.maxImages,
                onTap: _canAdd('image') ? _pickImageSource : null,
              ),
            ),
            const SizedBox(width: 6),
            Expanded(
              child: _pickButton(
                icon: Icons.videocam_rounded,
                label: AppStrings.t('فيديو', 'Video', 'Vidéo'),
                color: cs.error,
                count: _countOf('video'),
                max: widget.limits.maxVideos,
                onTap: _canAdd('video') ? _pickVideoSource : null,
              ),
            ),
            const SizedBox(width: 6),
            Expanded(
              child: _pickButton(
                icon: Icons.audiotrack_rounded,
                label: AppStrings.t('صوت', 'Audio', 'Audio'),
                color: cs.secondary,
                count: _countOf('audio'),
                max: widget.limits.maxAudios,
                onTap: _canAdd('audio') ? _pickAudio : null,
              ),
            ),
            const SizedBox(width: 6),
            Expanded(
              child: _pickButton(
                icon: Icons.attach_file_rounded,
                label: AppStrings.t('ملف', 'File', 'Fichier'),
                color: cs.primary,
                count: _countOf('file'),
                max: widget.limits.maxFiles,
                onTap: _canAdd('file') ? _pickFile : null,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: cs.primary.withValues(alpha: 0.06),
            borderRadius: BorderRadius.circular(AppRadius.md),
            border: Border.all(color: cs.primary.withValues(alpha: 0.2)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SafeRow(
                children: [
                  Icon(Icons.info_outline_rounded, size: 14, color: cs.primary),
                  const SizedBox(width: 6),
                  Text(
                    AppStrings.t(
                      'الحدود المسموحة',
                      'Allowed limits',
                      'Limites autorisées',
                    ),
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: cs.primary,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 10,
                runSpacing: 4,
                children: [
                  _limitChip(
                    Icons.image_rounded,
                    '${widget.limits.maxImages} × ${widget.limits.imageLabel}',
                    cs.tertiary,
                  ),
                  _limitChip(
                    Icons.videocam_rounded,
                    '${widget.limits.maxVideos} × ${widget.limits.videoLabel}',
                    cs.error,
                  ),
                  _limitChip(
                    Icons.audiotrack_rounded,
                    '${widget.limits.maxAudios} × ${widget.limits.audioLabel}',
                    cs.secondary,
                  ),
                  _limitChip(
                    Icons.description_rounded,
                    '${widget.limits.maxFiles} × ${widget.limits.fileLabel}',
                    cs.primary,
                  ),
                ],
              ),
            ],
          ),
        ),
        if (widget.media.isNotEmpty) ...[
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: widget.media.asMap().entries.map((e) {
              return _mediaTile(e.value, () => _remove(e.key));
            }).toList(),
          ),
        ],
      ],
    );
  }

  Widget _limitChip(IconData icon, String label, Color color) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 12, color: color),
        const SizedBox(width: 4),
        Flexible(child: Text(
          label, maxLines: 1, overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: 10,
            color: color,
            fontWeight: FontWeight.w600,
          ),
        )),
      ],
    );
  }

  Widget _pickButton({
    required IconData icon,
    required String label,
    required Color color,
    required int count,
    required int max,
    required VoidCallback? onTap,
  }) {
    final cs = _cs;
    final enabled = onTap != null;
    final isFull = count >= max;

    return Material(
      color: enabled
          ? color.withValues(alpha: 0.08)
          : cs.surfaceContainerHighest,
      borderRadius: BorderRadius.circular(AppRadius.md),
      child: InkWell(
        borderRadius: BorderRadius.circular(AppRadius.md),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppRadius.md),
            border: Border.all(
              color: enabled
                  ? color.withValues(alpha: 0.25)
                  : cs.outlineVariant,
            ),
          ),
          child: Column(
            children: [
              Icon(
                icon,
                color: enabled ? color : cs.onSurfaceVariant,
                size: 20,
              ),
              const SizedBox(height: 4),
              Text(
                label,
                style: TextStyle(
                  fontSize: 11,
                  color: enabled ? color : cs.onSurfaceVariant,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                isFull ? AppStrings.t('ممتلئ', 'Full', 'Plein') : '$count/$max',
                style: TextStyle(
                  fontSize: 9,
                  color: enabled
                      ? color.withValues(alpha: 0.7)
                      : cs.onSurfaceVariant,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _mediaTile(PendingMedia m, VoidCallback onRemove) {
    final cs = _cs;
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Container(
          width: 80,
          height: 80,
          decoration: BoxDecoration(
            color: cs.surfaceContainerHighest,
            borderRadius: BorderRadius.circular(AppRadius.md),
            border: Border.all(color: cs.outlineVariant),
          ),
          clipBehavior: Clip.antiAlias,
          child: _buildTileContent(m),
        ),
        Positioned(
          top: -6,
          right: -6,
          child: Material(
            color: cs.error,
            shape: const CircleBorder(),
            child: InkWell(
              customBorder: const CircleBorder(),
              onTap: onRemove,
              child: Padding(
                padding: const EdgeInsets.all(4),
                child: Icon(
                  Icons.close_rounded,
                  size: 14,
                  color: _isDark ? Colors.black : Colors.white,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildTileContent(PendingMedia m) {
    final cs = _cs;

    if (m.mediaType == 'image') {
      return Image.file(
        m.file,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) =>
            Icon(Icons.broken_image_rounded, color: cs.onSurfaceVariant),
      );
    }

    Color bg;
    Color fg;
    IconData icon;

    switch (m.mediaType) {
      case 'video':
        bg = cs.error.withValues(alpha: 0.12);
        fg = cs.error;
        icon = Icons.play_circle_fill_rounded;
        break;
      case 'audio':
        bg = cs.secondary.withValues(alpha: 0.12);
        fg = cs.secondary;
        icon = Icons.audiotrack_rounded;
        break;
      case 'file':
        bg = cs.primary.withValues(alpha: 0.12);
        fg = cs.primary;
        icon = Icons.description_rounded;
        break;
      default:
        bg = cs.surfaceContainerHighest;
        fg = cs.onSurfaceVariant;
        icon = Icons.insert_drive_file_rounded;
    }

    return Container(
      color: bg,
      padding: const EdgeInsets.all(6),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, color: fg, size: 26),
          const SizedBox(height: 4),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 2),
            child: Text(
              m.originalName,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 8,
                color: cs.onSurface,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          const SizedBox(height: 2),
          Text(
            m.sizeLabel,
            style: TextStyle(fontSize: 8, color: cs.onSurfaceVariant),
          ),
        ],
      ),
    );
  }
}
