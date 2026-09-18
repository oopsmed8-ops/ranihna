import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../../services/settings_service_v2.dart';
import '../../services/social_service.dart';
import '../../core/upload_service_v2.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_radius.dart';
import '../../theme/app_text_styles.dart';
import '../common/app_button.dart';
import 'upload_progress_dialog.dart';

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

  // ============ Pickers ============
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
          _snack('⚠️ "${f.name}" يتجاوز ${_limits!.imageMb} MB');
          continue;
        }
        _pickedImages.add(File(f.path));
      }
      setState(() {});
    } catch (e) {
      _snack('❌ $e');
    }
  }

  Future<void> _pickVideo() async {
    if (_limits?.videoUploadAllowed != true) {
      _snack('❌ رفع الفيديو معطّل حالياً');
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
        _snack('⚠️ الفيديو يتجاوز ${_limits!.videoMb} MB');
        return;
      }
      setState(() => _pickedVideos.add(File(picked.path)));
    } catch (e) {
      _snack('❌ $e');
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
      _snack('❌ $e');
    }
  }

  Future<void> _recordVideo() async {
    if (_limits?.cameraVideoAllowed != true) {
      _snack('❌ تصوير الفيديو معطّل حالياً');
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
        _snack('⚠️ الفيديو يتجاوز ${_limits!.videoMb} MB');
        return;
      }
      setState(() => _pickedVideos.add(File(picked.path)));
    } catch (e) {
      _snack('❌ $e');
    }
  }

  // ============ Submit ============
  Future<void> _submit() async {
    final text = _ctrl.text.trim();
    if (text.isEmpty && _pickedImages.isEmpty && _pickedVideos.isEmpty) {
      _snack('⚠️ اكتب نصاً أو أضف وسائط');
      return;
    }

    if (_limits != null && text.length > _limits!.postMaxChars) {
      _snack('⚠️ المحتوى يتجاوز ${_limits!.postMaxChars} حرف');
      return;
    }

    final totalMedia = _pickedImages.length + _pickedVideos.length;
    if (_limits != null && totalMedia > _limits!.postMaxMedia) {
      _snack('⚠️ عدد الوسائط يتجاوز ${_limits!.postMaxMedia}');
      return;
    }

    setState(() => _posting = true);

    // عرض dialog التقدم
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

    // رفع الصور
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
              ((processed - 1) + fileProgress) / (totalFiles == 0 ? 1 : totalFiles);
          // ignore: use_build_context_synchronously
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

    // رفع الفيديوهات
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
              ((processed - 1) + fileProgress) / (totalFiles == 0 ? 1 : totalFiles);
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

    // إغلاق dialog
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
      _snack('✅ تم نشر المنشور');
    } else {
      _snack('❌ ${res['message'] ?? 'فشل'}');
    }
  }

  void _snack(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg), behavior: SnackBarBehavior.floating),
    );
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  // ============ Build ============
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.only(
        left: 16,
        right: 16,
        top: 12,
        bottom: MediaQuery.of(context).viewInsets.bottom + 16,
      ),
      decoration: const BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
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

            Row(
              children: [
                Text('✍️ منشور جديد', style: AppTextStyles.h3),
                const Spacer(),
                PopupMenuButton<String>(
                  initialValue: _visibility,
                  onSelected: (v) => setState(() => _visibility = v),
                  itemBuilder: (_) => const [
                    PopupMenuItem(value: 'public', child: Text('🌍 عام')),
                    PopupMenuItem(value: 'friends', child: Text('👥 الأصدقاء')),
                    PopupMenuItem(value: 'private', child: Text('🔒 خاص')),
                  ],
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceAlt,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          _visibility == 'public'
                              ? Icons.public_rounded
                              : _visibility == 'friends'
                                  ? Icons.group_rounded
                                  : Icons.lock_rounded,
                          size: 14,
                          color: AppColors.primary,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          _visibility == 'public'
                              ? 'عام'
                              : _visibility == 'friends'
                                  ? 'الأصدقاء'
                                  : 'خاص',
                          style: const TextStyle(
                              fontSize: 11, color: AppColors.primary),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),

            TextField(
              controller: _ctrl,
              maxLines: 5,
              maxLength: _limits?.postMaxChars ?? 5000,
              decoration: InputDecoration(
                hintText: 'بمَ تفكّر؟',
                filled: true,
                fillColor: AppColors.surfaceAlt,
                counterStyle: AppTextStyles.caption,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(AppRadius.lg),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
            const SizedBox(height: 8),

            // Media previews
            if (_pickedImages.isNotEmpty || _pickedVideos.isNotEmpty)
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  ..._pickedImages.asMap().entries.map((e) => _mediaPreview(
                        e.value,
                        isVideo: false,
                        onRemove: () =>
                            setState(() => _pickedImages.removeAt(e.key)),
                      )),
                  ..._pickedVideos.asMap().entries.map((e) => _mediaPreview(
                        e.value,
                        isVideo: true,
                        onRemove: () =>
                            setState(() => _pickedVideos.removeAt(e.key)),
                      )),
                ],
              ),

            const SizedBox(height: 12),
            const Divider(height: 1),

            // Limits hint
            if (_limits != null)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(
                  '💡 الحدود: صور ${_limits!.imageMb}MB • فيديو ${_limits!.videoMb}MB • أقصى وسائط ${_limits!.postMaxMedia}',
                  style: AppTextStyles.caption.copyWith(fontSize: 10),
                  textAlign: TextAlign.center,
                ),
              ),

            // Media buttons
            Row(
              children: [
                Expanded(
                  child: _mediaButton(
                    icon: Icons.photo_library_rounded,
                    label: 'صور',
                    color: AppColors.store,
                    onTap: _pickImage,
                  ),
                ),
                Expanded(
                  child: _mediaButton(
                    icon: Icons.videocam_rounded,
                    label: 'فيديو',
                    color: _limits?.videoUploadAllowed == true
                        ? AppColors.error
                        : AppColors.textHint,
                    onTap: _limits?.videoUploadAllowed == true
                        ? _pickVideo
                        : null,
                  ),
                ),
                Expanded(
                  child: _mediaButton(
                    icon: Icons.camera_alt_rounded,
                    label: 'صورة',
                    color: AppColors.primary,
                    onTap: _takePhoto,
                  ),
                ),
                Expanded(
                  child: _mediaButton(
                    icon: Icons.videocam_outlined,
                    label: 'تصوير',
                    color: _limits?.cameraVideoAllowed == true
                        ? const Color(0xFF5E35B1)
                        : AppColors.textHint,
                    onTap: _limits?.cameraVideoAllowed == true
                        ? _recordVideo
                        : null,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),

            AppButton(
              label: '📤 نشر',
              loading: _posting,
              onPressed: _submit,
            ),
          ],
        ),
      ),
    );
  }

  Widget _mediaPreview(File f,
      {required bool isVideo, required VoidCallback onRemove}) {
    return Stack(
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(10),
          child: isVideo
              ? Container(
                  width: 80, height: 80,
                  color: Colors.black87,
                  alignment: Alignment.center,
                  child: const Icon(Icons.play_circle_fill_rounded,
                      color: Colors.white, size: 30),
                )
              : Image.file(f, width: 80, height: 80, fit: BoxFit.cover),
        ),
        Positioned(
          top: -6,
          right: -6,
          child: Material(
            color: AppColors.error,
            shape: const CircleBorder(),
            child: InkWell(
              customBorder: const CircleBorder(),
              onTap: onRemove,
              child: const Padding(
                padding: EdgeInsets.all(3),
                child: Icon(Icons.close_rounded,
                    size: 14, color: Colors.white),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _mediaButton({
    required IconData icon,
    required String label,
    required Color color,
    VoidCallback? onTap,
  }) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: Column(
          children: [
            Icon(icon, color: color, size: 22),
            const SizedBox(height: 4),
            Text(label,
                style: TextStyle(
                  fontSize: 10.5,
                  color: color,
                  fontWeight: FontWeight.w600,
                )),
          ],
        ),
      ),
    );
  }
}