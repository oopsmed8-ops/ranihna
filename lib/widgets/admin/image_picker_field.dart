import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../../core/image_picker_helper.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_radius.dart';
import '../../theme/app_text_styles.dart';

class ImagePickerField extends StatefulWidget {
  final String? initialUrl;
  final ValueChanged<File?> onPicked;

  const ImagePickerField({
    super.key,
    this.initialUrl,
    required this.onPicked,
  });

  @override
  State<ImagePickerField> createState() => _ImagePickerFieldState();
}

class _ImagePickerFieldState extends State<ImagePickerField> {
  File? _file;
  String? _remoteUrl;

  @override
  void initState() {
    super.initState();
    _remoteUrl = widget.initialUrl;

    // ✅ استرجاع الصورة المفقودة (بعد إعادة تشغيل التطبيق)
    final recovered = ImagePickerHelper.pendingLostFile;
    if (recovered != null && recovered.existsSync()) {
      _file = recovered;
      _remoteUrl = null;
      ImagePickerHelper.clearPendingLostFile();
      WidgetsBinding.instance.addPostFrameCallback((_) {
        widget.onPicked(_file);
      });
    }
  }

  Future<void> _pick(ImageSource source) async {
    // ✅ استخدام الـ helper مع جودة منخفضة
    final file = await ImagePickerHelper.pickImage(
      source: source,
      imageQuality: 40,
      maxWidth: 600,
      maxHeight: 600,
    );

    if (file == null) return;
    if (!mounted) return;

    setState(() {
      _file = file;
      _remoteUrl = null;
    });
    widget.onPicked(_file);
  }

  Future<void> _pickSource() async {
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
            const Text('اختيار الصورة', style: AppTextStyles.h3),
            const SizedBox(height: 8),
            ListTile(
              leading: const Icon(Icons.camera_alt_rounded,
                  color: AppColors.primary),
              title: const Text('📷 الكاميرا'),
              onTap: () {
                Navigator.pop(context);
                _pick(ImageSource.camera);
              },
            ),
            ListTile(
              leading: const Icon(Icons.photo_library_rounded,
                  color: AppColors.store),
              title: const Text('🖼️ معرض الصور'),
              onTap: () {
                Navigator.pop(context);
                _pick(ImageSource.gallery);
              },
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }

  void _clear() {
    setState(() {
      _file = null;
      _remoteUrl = null;
    });
    widget.onPicked(null);
  }

  @override
  Widget build(BuildContext context) {
    Widget? preview;
    if (_file != null) {
      preview = Image.file(_file!, fit: BoxFit.cover);
    } else if (_remoteUrl != null && _remoteUrl!.isNotEmpty) {
      preview = Image.network(
        _remoteUrl!,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => const Icon(Icons.image_not_supported),
      );
    }

    return Column(
      children: [
        GestureDetector(
          onTap: _pickSource,
          child: Container(
            height: 180,
            width: double.infinity,
            decoration: BoxDecoration(
              color: AppColors.surfaceAlt,
              borderRadius: BorderRadius.circular(AppRadius.lg),
              border: Border.all(color: AppColors.border),
            ),
            child: preview != null
                ? ClipRRect(
                    borderRadius: BorderRadius.circular(AppRadius.lg),
                    child: preview,
                  )
                : Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: const [
                      Icon(Icons.add_photo_alternate_rounded,
                          size: 48, color: AppColors.textHint),
                      SizedBox(height: 8),
                      Text('اضغط لاختيار صورة',
                          style: AppTextStyles.caption),
                    ],
                  ),
          ),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: _pickSource,
                icon: const Icon(Icons.image_rounded, size: 18),
                label: Text(preview == null ? 'اختيار' : 'تغيير'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.primary,
                  side: const BorderSide(color: AppColors.primary),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppRadius.md),
                  ),
                ),
              ),
            ),
            if (preview != null) ...[
              const SizedBox(width: 8),
              OutlinedButton.icon(
                onPressed: _clear,
                icon: const Icon(Icons.delete_rounded, size: 18),
                label: const Text('حذف'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.error,
                  side: const BorderSide(color: AppColors.error),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppRadius.md),
                  ),
                ),
              ),
            ],
          ],
        ),
      ],
    );
  }
}