import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../../core/image_picker_helper.dart';
import '../../core/app_strings.dart';
import '../../core/app_locale.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_radius.dart';

import 'package:test_flutter/widgets/common/safe_row.dart';
/// ============================================================
/// Single Image Picker — دائري أو مستطيل
/// ============================================================
class ImagePickerField extends StatefulWidget {
  final String? initialUrl;
  final ValueChanged<File?> onPicked;
  final bool circular;
  final double size;
  final String? fallbackText;
  final IconData? fallbackIcon;

  const ImagePickerField({
    super.key,
    this.initialUrl,
    required this.onPicked,
    this.circular = false,
    this.size = 120,
    this.fallbackText,
    this.fallbackIcon,
  });

  @override
  State<ImagePickerField> createState() => _ImagePickerFieldState();
}

class _ImagePickerFieldState extends State<ImagePickerField> {
  File? _file;
  String? _remoteUrl;

  ColorScheme get _cs => Theme.of(context).colorScheme;

  @override
  void initState() {
    super.initState();
    _remoteUrl = widget.initialUrl;

    final recovered = ImagePickerHelper.pendingLostFile;
    if (recovered != null && recovered.existsSync()) {
      _file = recovered;
      _remoteUrl = null;
      ImagePickerHelper.clearPendingLostFile();
      WidgetsBinding.instance.addPostFrameCallback((_) {
        widget.onPicked(_file);
      });
    }

    if (_remoteUrl != null && _remoteUrl!.isNotEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        try {
          precacheImage(
            CachedNetworkImageProvider(_remoteUrl!),
            context,
            onError: (_, __) {},
          );
        } catch (_) {}
      });
    }
  }

  Future<void> _pick(ImageSource source) async {
    final file = await ImagePickerHelper.pickImage(
      source: source,
      imageQuality: 40,
      maxWidth: 800,
      maxHeight: 800,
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
      backgroundColor: _cs.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => SafeArea(
        top: false,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(height: 12),
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: _cs.outlineVariant,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                AppStrings.t(
                  'اختيار الصورة',
                  'Choose image',
                  'Choisir une image',
                ),
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w900,
                  color: _cs.onSurface,
                ),
              ),
              const SizedBox(height: 8),
              ListTile(
                leading: Icon(Icons.camera_alt_rounded, color: _cs.primary),
                title: Text(
                  AppStrings.t('الكاميرا', 'Camera', 'Appareil photo'),
                ),
                onTap: () {
                  Navigator.pop(context);
                  _pick(ImageSource.camera);
                },
              ),
              ListTile(
                leading: Icon(Icons.photo_library_rounded, color: _cs.tertiary),
                title: Text(AppStrings.t('معرض الصور', 'Gallery', 'Galerie')),
                onTap: () {
                  Navigator.pop(context);
                  _pick(ImageSource.gallery);
                },
              ),
              const SizedBox(height: 8),
            ],
          ),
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

  bool get _hasPreview =>
      _file != null || (_remoteUrl != null && _remoteUrl!.isNotEmpty);

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: AppLocaleController.instance.direction,
      child: Column(
        children: [
          GestureDetector(
            onTap: _pickSource,
            child: widget.circular
                ? _buildCircularPreview()
                : _buildRectPreview(),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _pickSource,
                  icon: const Icon(Icons.image_rounded, size: 18),
                  label: Text(
                    _hasPreview
                        ? AppStrings.t('تغيير', 'Change', 'Changer')
                        : AppStrings.t('اختيار', 'Choose', 'Choisir'),
                  ),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: _cs.primary,
                    side: BorderSide(color: _cs.primary),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(AppRadius.md),
                    ),
                  ),
                ),
              ),
              if (_hasPreview) ...[
                const SizedBox(width: 8),
                OutlinedButton.icon(
                  onPressed: _clear,
                  icon: const Icon(Icons.delete_rounded, size: 18),
                  label: Text(AppStrings.t('حذف', 'Remove', 'Retirer')),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: _cs.error,
                    side: BorderSide(color: _cs.error),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(AppRadius.md),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }

  // ============================================================
  // Circular Preview
  // ============================================================
  Widget _buildCircularPreview() {
    final radius = widget.size / 2;

    if (_file != null) {
      return Stack(
        children: [
          CircleAvatar(
            radius: radius,
            backgroundColor: _cs.surfaceContainerHighest,
            backgroundImage: FileImage(_file!),
          ),
          _cameraBadge(),
        ],
      );
    }

    if (_remoteUrl != null && _remoteUrl!.isNotEmpty) {
      return Stack(
        children: [
          CircleAvatar(
            radius: radius,
            backgroundColor: _cs.surfaceContainerHighest,
            backgroundImage: CachedNetworkImageProvider(_remoteUrl!),
            onBackgroundImageError: (_, __) {},
            child: null,
          ),
          _cameraBadge(),
        ],
      );
    }

    return Stack(
      children: [
        CircleAvatar(
          radius: radius,
          backgroundColor: _cs.primary.withValues(alpha: 0.12),
          child: _buildFallbackContent(),
        ),
        _cameraBadge(),
      ],
    );
  }

  // ============================================================
  // Rect Preview
  // ============================================================
  Widget _buildRectPreview() {
    return Container(
      height: widget.size,
      width: double.infinity,
      decoration: BoxDecoration(
        color: _cs.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: _cs.outlineVariant),
      ),
      clipBehavior: Clip.antiAlias,
      child: _buildRectInnerImage(),
    );
  }

  Widget _buildRectInnerImage() {
    if (_file != null) {
      return Image.file(
        _file!,
        fit: BoxFit.cover,
        width: double.infinity,
        height: double.infinity,
      );
    }

    if (_remoteUrl != null && _remoteUrl!.isNotEmpty) {
      return CachedNetworkImage(
        imageUrl: _remoteUrl!,
        fit: BoxFit.cover,
        width: double.infinity,
        height: double.infinity,
        placeholder: (_, __) => Center(
          child: SizedBox(
            width: 24,
            height: 24,
            child: CircularProgressIndicator(
              strokeWidth: 2.5,
              color: _cs.primary,
            ),
          ),
        ),
        errorWidget: (_, __, ___) => _buildRectFallback(),
      );
    }

    return _buildRectFallback();
  }

  Widget _buildRectFallback() {
    return Container(
      color: _cs.surfaceContainerHighest,
      alignment: Alignment.center,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.add_photo_alternate_rounded,
            size: 48,
            color: _cs.onSurfaceVariant,
          ),
          const SizedBox(height: 8),
          Text(
            AppStrings.t(
              'اضغط لاختيار صورة',
              'Tap to choose image',
              'Touchez pour choisir',
            ),
            style: TextStyle(
              fontSize: 12,
              color: _cs.onSurfaceVariant,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  // ============================================================
  Widget _buildFallbackContent() {
    if (widget.fallbackText != null && widget.fallbackText!.isNotEmpty) {
      return Text(
        widget.fallbackText!,
        style: TextStyle(
          color: _cs.primary,
          fontSize: widget.size * 0.35,
          fontWeight: FontWeight.w900,
        ),
      );
    }

    return Icon(
      widget.fallbackIcon ?? Icons.storefront_rounded,
      size: widget.size * 0.4,
      color: _cs.primary,
    );
  }

  Widget _cameraBadge() {
    return Positioned(
      bottom: 0,
      right: 0,
      child: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: _cs.primary,
          shape: BoxShape.circle,
          border: Border.all(color: _cs.surface, width: 2),
        ),
        child: Icon(Icons.camera_alt_rounded, color: _cs.onPrimary, size: 18),
      ),
    );
  }
}

// ============================================================
// Multi-Image Picker Field
// ============================================================
class MultiImagePickerField extends StatefulWidget {
  final List<String> initialUrls;
  final List<File> initialFiles;
  final int maxImages;
  final void Function(List<String> existingUrls, List<File> newFiles) onChanged;

  const MultiImagePickerField({
    super.key,
    this.initialUrls = const [],
    this.initialFiles = const [],
    this.maxImages = 0,
    required this.onChanged,
  });

  @override
  State<MultiImagePickerField> createState() => _MultiImagePickerFieldState();
}

class _MultiImagePickerFieldState extends State<MultiImagePickerField> {
  late List<String> _urls;
  late List<File> _files;

  ColorScheme get _cs => Theme.of(context).colorScheme;

  @override
  void initState() {
    super.initState();
    _urls = List.from(widget.initialUrls);
    _files = List.from(widget.initialFiles);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      for (final url in _urls.take(3)) {
        try {
          precacheImage(
            CachedNetworkImageProvider(url),
            context,
            onError: (_, __) {},
          );
        } catch (_) {}
      }
    });
  }

  int get _totalCount => _urls.length + _files.length;
  bool get _canAdd => widget.maxImages == 0 || _totalCount < widget.maxImages;

  Future<void> _pickSource() async {
    if (!_canAdd) {
      _snack(
        AppStrings.t(
          'وصلت للحد الأقصى (${widget.maxImages})',
          'Maximum reached (${widget.maxImages})',
          'Maximum atteint (${widget.maxImages})',
        ),
      );
      return;
    }

    showModalBottomSheet(
      context: context,
      backgroundColor: _cs.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => SafeArea(
        top: false,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(height: 12),
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: _cs.outlineVariant,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                AppStrings.t('إضافة صور', 'Add images', 'Ajouter des images'),
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w900,
                  color: _cs.onSurface,
                ),
              ),
              const SizedBox(height: 8),
              ListTile(
                leading: Icon(Icons.photo_library_rounded, color: _cs.tertiary),
                title: Text(
                  AppStrings.t(
                    'اختيار صور متعددة',
                    'Choose multiple images',
                    'Choisir plusieurs images',
                  ),
                ),
                onTap: () {
                  Navigator.pop(context);
                  _pickMultiple();
                },
              ),
              ListTile(
                leading: Icon(Icons.camera_alt_rounded, color: _cs.primary),
                title: Text(
                  AppStrings.t('الكاميرا', 'Camera', 'Appareil photo'),
                ),
                onTap: () {
                  Navigator.pop(context);
                  _pickSingle(ImageSource.camera);
                },
              ),
              const SizedBox(height: 8),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _pickMultiple() async {
    try {
      final picker = ImagePicker();
      final picked = await picker.pickMultiImage(
        imageQuality: 40,
        maxWidth: 1200,
      );
      if (picked.isEmpty) return;

      final remaining = widget.maxImages == 0
          ? picked.length
          : (widget.maxImages - _totalCount);
      final toAdd = picked.take(remaining).toList();

      setState(() {
        _files.addAll(toAdd.map((x) => File(x.path)));
      });
      _emit();

      if (picked.length > remaining && mounted) {
        _snack(
          AppStrings.t(
            'تم تجاهل ${picked.length - remaining} صورة',
            'Ignored ${picked.length - remaining} images',
            '${picked.length - remaining} images ignorées',
          ),
        );
      }
    } catch (e) {
      _snack('❌ $e');
    }
  }

  Future<void> _pickSingle(ImageSource source) async {
    final file = await ImagePickerHelper.pickImage(
      source: source,
      imageQuality: 40,
      maxWidth: 1200,
      maxHeight: 1200,
    );
    if (file == null) return;

    setState(() => _files.add(file));
    _emit();
  }

  void _removeUrl(int i) {
    setState(() => _urls.removeAt(i));
    _emit();
  }

  void _removeFile(int i) {
    setState(() => _files.removeAt(i));
    _emit();
  }

  void _emit() {
    widget.onChanged(List.from(_urls), List.from(_files));
  }

  void _snack(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg), behavior: SnackBarBehavior.floating),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: AppLocaleController.instance.direction,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (_totalCount == 0)
            GestureDetector(
              onTap: _pickSource,
              child: Container(
                height: 140,
                decoration: BoxDecoration(
                  color: _cs.surfaceContainerHighest,
                  borderRadius: BorderRadius.circular(AppRadius.lg),
                  border: Border.all(color: _cs.outlineVariant),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.add_photo_alternate_rounded,
                      size: 40,
                      color: _cs.onSurfaceVariant,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      AppStrings.t(
                        'اضغط لإضافة صور',
                        'Tap to add images',
                        'Touchez pour ajouter',
                      ),
                      style: TextStyle(
                        fontSize: 12,
                        color: _cs.onSurfaceVariant,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
            )
          else
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                ..._urls.asMap().entries.map(
                  (e) => _tile(
                    isRemote: true,
                    url: e.value,
                    onRemove: () => _removeUrl(e.key),
                  ),
                ),
                ..._files.asMap().entries.map(
                  (e) => _tile(
                    isRemote: false,
                    file: e.value,
                    onRemove: () => _removeFile(e.key),
                  ),
                ),
                if (_canAdd) _addTile(),
              ],
            ),

          const SizedBox(height: 8),

          SafeRow(
            children: [
              Icon(
                Icons.info_outline_rounded,
                size: 14,
                color: _cs.onSurfaceVariant,
              ),
              const SizedBox(width: 4),
              Text(
                widget.maxImages == 0
                    ? AppStrings.t(
                        '$_totalCount صورة',
                        '$_totalCount images',
                        '$_totalCount images',
                      )
                    : AppStrings.t(
                        '$_totalCount / ${widget.maxImages}',
                        '$_totalCount / ${widget.maxImages}',
                        '$_totalCount / ${widget.maxImages}',
                      ),
                style: TextStyle(
                  fontSize: 11,
                  color: _cs.onSurfaceVariant,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _addTile() {
    return GestureDetector(
      onTap: _pickSource,
      child: Container(
        width: 90,
        height: 90,
        decoration: BoxDecoration(
          color: _cs.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(AppRadius.md),
          border: Border.all(color: _cs.outlineVariant, width: 1.5),
        ),
        child: Icon(Icons.add_rounded, size: 32, color: _cs.onSurfaceVariant),
      ),
    );
  }

  Widget _tile({
    required bool isRemote,
    String? url,
    File? file,
    required VoidCallback onRemove,
  }) {
    return Stack(
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(AppRadius.md),
          child: SizedBox(
            width: 90,
            height: 90,
            child: isRemote
                ? CachedNetworkImage(
                    imageUrl: url!,
                    fit: BoxFit.cover,
                    placeholder: (_, __) => Center(
                      child: SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: _cs.primary,
                        ),
                      ),
                    ),
                    errorWidget: (_, __, ___) => Icon(
                      Icons.image_not_supported,
                      color: _cs.onSurfaceVariant,
                    ),
                  )
                : Image.file(file!, fit: BoxFit.cover),
          ),
        ),
        Positioned(
          top: -4,
          right: -4,
          child: Material(
            color: _cs.error,
            shape: const CircleBorder(),
            child: InkWell(
              customBorder: const CircleBorder(),
              onTap: onRemove,
              child: Padding(
                padding: const EdgeInsets.all(4),
                child: Icon(
                  Icons.close_rounded,
                  size: 14,
                  color: _cs.onPrimary,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
