import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../../services/settings_service_v2.dart';
import '../../services/social_service.dart';
import '../../core/upload_service_v2.dart';
import '../../core/app_strings.dart';
import '../../theme/app_radius.dart';
import '../common/app_button.dart';
import 'upload_progress_dialog.dart';

import 'package:test_flutter/widgets/common/safe_row.dart';
class CreatePostSheet extends StatefulWidget {
  final VoidCallback onCreated;

  const CreatePostSheet({super.key, required this.onCreated});

  @override
  State<CreatePostSheet> createState() => _CreatePostSheetState();
}

class _CreatePostSheetState extends State<CreatePostSheet> {
  final _ctrl = TextEditingController();

  final List<File> _pickedImages = [];
  final List<File> _pickedVideos = [];

  String _visibility = 'public';
  bool _posting = false;
  AppLimits? _limits;

  @override
  void initState() {
    super.initState();
    _loadLimits();
  }

  Future<void> _loadLimits() async {
    final l = await SettingsServiceV2.fetchLimits();
    if (mounted) setState(() => _limits = l);
  }

  // ============================================================
  // Theme
  // ============================================================
  ColorScheme get _cs => Theme.of(context).colorScheme;
  bool get _isDark => Theme.of(context).brightness == Brightness.dark;
  Color get _surface => _cs.surface;
  Color get _surfaceAlt => _cs.surfaceContainerHighest;
  Color get _textPrimary => _cs.onSurface;
  Color get _textSecondary => _cs.onSurfaceVariant;

  // ============================================================
  // Pickers
  // ============================================================
  Future<void> _pickImage() async {
    try {
      final picked = await ImagePicker().pickMultiImage(
        imageQuality: 75,
        maxWidth: 1200,
      );
      if (picked.isEmpty) return;

      for (final f in picked) {
        final size = await File(f.path).length();
        if (_limits != null && size > _limits!.imageMaxBytes) {
          _snack(
            AppStrings.t(
              'الصورة "${f.name}" تتجاوز ${_limits!.imageMb} MB',
              'Image "${f.name}" exceeds ${_limits!.imageMb} MB',
              'L\'image "${f.name}" dépasse ${_limits!.imageMb} Mo',
            ),
          );
          continue;
        }
        _pickedImages.add(File(f.path));
      }
      setState(() {});
    } catch (e) {
      _snack('$e');
    }
  }

  Future<void> _pickVideo() async {
    if (_limits?.videoUploadAllowed != true) {
      _snack(
        AppStrings.t(
          'رفع الفيديو معطّل حالياً',
          'Video upload is disabled',
          'Le téléchargement vidéo est désactivé',
        ),
      );
      return;
    }

    try {
      final picked = await ImagePicker().pickVideo(
        source: ImageSource.gallery,
        maxDuration: const Duration(minutes: 5),
      );
      if (picked == null) return;

      final size = await File(picked.path).length();
      if (_limits != null && size > _limits!.videoMaxBytes) {
        _snack(
          AppStrings.t(
            'الفيديو يتجاوز ${_limits!.videoMb} MB',
            'Video exceeds ${_limits!.videoMb} MB',
            'La vidéo dépasse ${_limits!.videoMb} Mo',
          ),
        );
        return;
      }
      setState(() => _pickedVideos.add(File(picked.path)));
    } catch (e) {
      _snack('$e');
    }
  }

  Future<void> _takePhoto() async {
    try {
      final picked = await ImagePicker().pickImage(
        source: ImageSource.camera,
        imageQuality: 75,
        maxWidth: 1200,
      );
      if (picked == null) return;
      setState(() => _pickedImages.add(File(picked.path)));
    } catch (e) {
      _snack('$e');
    }
  }

  Future<void> _recordVideo() async {
    if (_limits?.cameraVideoAllowed != true) {
      _snack(
        AppStrings.t(
          'تصوير الفيديو معطّل حالياً',
          'Video recording is disabled',
          'L\'enregistrement vidéo est désactivé',
        ),
      );
      return;
    }

    try {
      final picked = await ImagePicker().pickVideo(
        source: ImageSource.camera,
        maxDuration: const Duration(minutes: 5),
      );
      if (picked == null) return;

      final size = await File(picked.path).length();
      if (_limits != null && size > _limits!.videoMaxBytes) {
        _snack(
          AppStrings.t(
            'الفيديو يتجاوز ${_limits!.videoMb} MB',
            'Video exceeds ${_limits!.videoMb} MB',
            'La vidéo dépasse ${_limits!.videoMb} Mo',
          ),
        );
        return;
      }
      setState(() => _pickedVideos.add(File(picked.path)));
    } catch (e) {
      _snack('$e');
    }
  }

  // ============================================================
  // Submit
  // ============================================================
  Future<void> _submit() async {
    final text = _ctrl.text.trim();
    if (text.isEmpty && _pickedImages.isEmpty && _pickedVideos.isEmpty) {
      _snack(
        AppStrings.t(
          'اكتب نصاً أو أضف وسائط',
          'Write text or add media',
          'Écrivez un texte ou ajoutez un média',
        ),
      );
      return;
    }

    if (_limits != null && text.length > _limits!.postMaxChars) {
      _snack(
        AppStrings.t(
          'المحتوى يتجاوز ${_limits!.postMaxChars} حرف',
          'Content exceeds ${_limits!.postMaxChars} characters',
          'Le contenu dépasse ${_limits!.postMaxChars} caractères',
        ),
      );
      return;
    }

    final totalMedia = _pickedImages.length + _pickedVideos.length;
    if (_limits != null && totalMedia > _limits!.postMaxMedia) {
      _snack(
        AppStrings.t(
          'عدد الوسائط يتجاوز ${_limits!.postMaxMedia}',
          'Media count exceeds ${_limits!.postMaxMedia}',
          'Le nombre de médias dépasse ${_limits!.postMaxMedia}',
        ),
      );
      return;
    }

    setState(() => _posting = true);

    double progress = 0;
    int currentIndex = 0;
    String currentName = '';
    final totalFiles = _pickedImages.length + _pickedVideos.length;

    if (!mounted) return;
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => StatefulBuilder(
        builder: (_, setD) => UploadProgressDialog(
          progress: progress,
          currentIndex: currentIndex,
          totalFiles: totalFiles,
          currentFilename: currentName,
        ),
      ),
    );

    final List<Map<String, dynamic>> media = [];
    int processed = 0;

    for (final img in _pickedImages) {
      processed++;
      currentIndex = processed - 1;
      currentName = img.path.split(Platform.pathSeparator).last;

      final r = await UploadServiceV2.uploadFile(
        file: img,
        type: 'post',
        onProgress: (sent, total) {
          final fileProgress = total > 0 ? sent / total : 0;
          progress =
              ((processed - 1) + fileProgress) /
              (totalFiles == 0 ? 1 : totalFiles);
          if (mounted) setState(() {});
        },
      );

      if (r != null) {
        media.add({
          'media_type': 'image',
          'file_url': r.url,
          'file_size': r.size,
        });
      }
    }

    for (final vid in _pickedVideos) {
      processed++;
      currentIndex = processed - 1;
      currentName = vid.path.split(Platform.pathSeparator).last;

      final r = await UploadServiceV2.uploadFile(
        file: vid,
        type: 'video',
        onProgress: (sent, total) {
          final fileProgress = total > 0 ? sent / total : 0;
          progress =
              ((processed - 1) + fileProgress) /
              (totalFiles == 0 ? 1 : totalFiles);
          if (mounted) setState(() {});
        },
      );

      if (r != null) {
        media.add({
          'media_type': 'video',
          'file_url': r.url,
          'thumbnail_url': r.thumbnailUrl,
          'file_size': r.size,
        });
      }
    }

    if (mounted) Navigator.pop(context);

    final res = await SocialService.createPost(
      content: text,
      visibility: _visibility,
      media: media,
    );

    if (!mounted) return;
    setState(() => _posting = false);

    if (res['success'] == true) {
      widget.onCreated();
      Navigator.pop(context);
      _snack(
        AppStrings.t('تم نشر المنشور', 'Post published', 'Publication publiée'),
      );
    } else {
      _snack(
        res['message']?.toString() ?? AppStrings.t('فشل', 'Failed', 'Échec'),
      );
    }
  }

  void _snack(String msg) {
    if (!mounted || msg.isEmpty) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        behavior: SnackBarBehavior.floating,
        backgroundColor: _cs.error,
      ),
    );
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  // ============================================================
  // Visibility meta
  // ============================================================
  IconData get _visibilityIcon {
    switch (_visibility) {
      case 'friends':
        return Icons.group_rounded;
      case 'private':
        return Icons.lock_rounded;
      default:
        return Icons.public_rounded;
    }
  }

  String get _visibilityLabel {
    switch (_visibility) {
      case 'friends':
        return AppStrings.t('الأصدقاء', 'Friends', 'Amis');
      case 'private':
        return AppStrings.t('خاص', 'Private', 'Privé');
      default:
        return AppStrings.t('عام', 'Public', 'Public');
    }
  }

  // ============================================================
  // Build
  // ============================================================
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.only(
        left: 16,
        right: 16,
        top: 12,
        bottom: MediaQuery.of(context).viewInsets.bottom + 16,
      ),
      decoration: BoxDecoration(
        color: _surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Handle
            Center(
              child: Container(
                width: 44,
                height: 4,
                decoration: BoxDecoration(
                  color: _cs.outlineVariant,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Header
            Row(
              children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: _cs.primary.withValues(alpha: .12),
                    borderRadius: BorderRadius.circular(13),
                  ),
                  child: Icon(
                    Icons.edit_note_rounded,
                    color: _cs.primary,
                    size: 22,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    AppStrings.t(
                      'منشور جديد',
                      'New post',
                      'Nouvelle publication',
                    ),
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w900,
                      color: _textPrimary,
                    ),
                  ),
                ),
                PopupMenuButton<String>(
                  initialValue: _visibility,
                  onSelected: (v) => setState(() => _visibility = v),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                  color: _surface,
                  itemBuilder: (_) => [
                    PopupMenuItem(
                      value: 'public',
                      child: SafeRow(
                        children: [
                          Icon(
                            Icons.public_rounded,
                            size: 18,
                            color: _cs.primary,
                          ),
                          const SizedBox(width: 8),
                          Text(AppStrings.t('عام', 'Public', 'Public')),
                        ],
                      ),
                    ),
                    PopupMenuItem(
                      value: 'friends',
                      child: SafeRow(
                        children: [
                          Icon(
                            Icons.group_rounded,
                            size: 18,
                            color: _cs.primary,
                          ),
                          const SizedBox(width: 8),
                          Text(AppStrings.t('الأصدقاء', 'Friends', 'Amis')),
                        ],
                      ),
                    ),
                    PopupMenuItem(
                      value: 'private',
                      child: SafeRow(
                        children: [
                          Icon(
                            Icons.lock_rounded,
                            size: 18,
                            color: _cs.primary,
                          ),
                          const SizedBox(width: 8),
                          Text(AppStrings.t('خاص', 'Private', 'Privé')),
                        ],
                      ),
                    ),
                  ],
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: _cs.primary.withValues(alpha: .10),
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(
                        color: _cs.primary.withValues(alpha: .25),
                      ),
                    ),
                    child: SafeRow(
                      children: [
                        Icon(_visibilityIcon, size: 14, color: _cs.primary),
                        const SizedBox(width: 5),
                        Text(
                          _visibilityLabel,
                          style: TextStyle(
                            fontSize: 11.5,
                            color: _cs.primary,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(width: 4),
                        Icon(
                          Icons.keyboard_arrow_down_rounded,
                          size: 14,
                          color: _cs.primary,
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),

            // Text field
            TextField(
              controller: _ctrl,
              maxLines: 5,
              maxLength: _limits?.postMaxChars ?? 5000,
              style: TextStyle(color: _textPrimary, fontSize: 14.5),
              decoration: InputDecoration(
                hintText: AppStrings.t(
                  'بمَ تفكّر؟',
                  'What\'s on your mind?',
                  'À quoi pensez-vous ?',
                ),
                hintStyle: TextStyle(color: _textSecondary),
                filled: true,
                fillColor: _surfaceAlt,
                counterStyle: TextStyle(fontSize: 11, color: _textSecondary),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(AppRadius.lg),
                  borderSide: BorderSide.none,
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(AppRadius.lg),
                  borderSide: BorderSide(
                    color: _cs.primary.withValues(alpha: .4),
                    width: 1.5,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 8),

            // Media previews
            if (_pickedImages.isNotEmpty || _pickedVideos.isNotEmpty)
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  ..._pickedImages.asMap().entries.map(
                    (e) => _mediaPreview(
                      e.value,
                      isVideo: false,
                      onRemove: () =>
                          setState(() => _pickedImages.removeAt(e.key)),
                    ),
                  ),
                  ..._pickedVideos.asMap().entries.map(
                    (e) => _mediaPreview(
                      e.value,
                      isVideo: true,
                      onRemove: () =>
                          setState(() => _pickedVideos.removeAt(e.key)),
                    ),
                  ),
                ],
              ),

            const SizedBox(height: 12),
            Divider(height: 1, color: _cs.outlineVariant),

            // Limits hint
            if (_limits != null)
              Padding(
                padding: const EdgeInsets.only(top: 10),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: _cs.primary.withValues(alpha: .06),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: _cs.primary.withValues(alpha: .15),
                    ),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.info_outline_rounded,
                        size: 14,
                        color: _cs.primary,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          AppStrings.t(
                            'الحدود: صورة ${_limits!.imageMb}MB • فيديو ${_limits!.videoMb}MB • أقصى ${_limits!.postMaxMedia} وسائط',
                            'Limits: image ${_limits!.imageMb}MB • video ${_limits!.videoMb}MB • max ${_limits!.postMaxMedia} media',
                            'Limites : image ${_limits!.imageMb}Mo • vidéo ${_limits!.videoMb}Mo • max ${_limits!.postMaxMedia} médias',
                          ),
                          style: TextStyle(
                            fontSize: 10.5,
                            color: _cs.primary,
                            fontWeight: FontWeight.w600,
                            height: 1.4,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),

            const SizedBox(height: 12),

            // Media buttons
            Row(
              children: [
                Expanded(
                  child: _mediaButton(
                    icon: Icons.photo_library_rounded,
                    label: AppStrings.t('صور', 'Images', 'Images'),
                    color: _isDark
                        ? const Color(0xFFFF8A8A)
                        : const Color(0xFFFF6B6B),
                    onTap: _pickImage,
                  ),
                ),
                Expanded(
                  child: _mediaButton(
                    icon: Icons.videocam_rounded,
                    label: AppStrings.t('فيديو', 'Video', 'Vidéo'),
                    color: _limits?.videoUploadAllowed == true
                        ? _cs.error
                        : _textSecondary.withValues(alpha: .5),
                    onTap: _limits?.videoUploadAllowed == true
                        ? _pickVideo
                        : null,
                  ),
                ),
                Expanded(
                  child: _mediaButton(
                    icon: Icons.camera_alt_rounded,
                    label: AppStrings.t('صورة', 'Camera', 'Caméra'),
                    color: _cs.primary,
                    onTap: _takePhoto,
                  ),
                ),
                Expanded(
                  child: _mediaButton(
                    icon: Icons.videocam_outlined,
                    label: AppStrings.t('تصوير', 'Record', 'Enregistrer'),
                    color: _limits?.cameraVideoAllowed == true
                        ? (_isDark
                              ? const Color(0xFFB39DDB)
                              : const Color(0xFF5E35B1))
                        : _textSecondary.withValues(alpha: .5),
                    onTap: _limits?.cameraVideoAllowed == true
                        ? _recordVideo
                        : null,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),

            // Submit
            AppButton(
              label: AppStrings.t('نشر', 'Publish', 'Publier'),
              icon: Icons.send_rounded,
              loading: _posting,
              onPressed: _submit,
            ),
          ],
        ),
      ),
    );
  }

  // ============================================================
  // Media preview
  // ============================================================
  Widget _mediaPreview(
    File f, {
    required bool isVideo,
    required VoidCallback onRemove,
  }) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: isVideo
              ? Container(
                  width: 84,
                  height: 84,
                  color: Colors.black87,
                  alignment: Alignment.center,
                  child: const Icon(
                    Icons.play_circle_fill_rounded,
                    color: Colors.white,
                    size: 32,
                  ),
                )
              : Image.file(f, width: 84, height: 84, fit: BoxFit.cover),
        ),
        Positioned(
          top: -6,
          right: -6,
          child: Material(
            color: _cs.error,
            shape: const CircleBorder(),
            child: InkWell(
              customBorder: const CircleBorder(),
              onTap: onRemove,
              child: Padding(
                padding: const EdgeInsets.all(3),
                child: Icon(Icons.close_rounded, size: 14, color: _cs.onError),
              ),
            ),
          ),
        ),
      ],
    );
  }

  // ============================================================
  // Media button
  // ============================================================
  Widget _mediaButton({
    required IconData icon,
    required String label,
    required Color color,
    VoidCallback? onTap,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 10),
          child: Column(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: .12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: color, size: 20),
              ),
              const SizedBox(height: 6),
              Text(
                label,
                style: TextStyle(
                  fontSize: 11,
                  color: color,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
