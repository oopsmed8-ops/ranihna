import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:file_picker/file_picker.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../../core/upload_service_v2.dart';
import '../../core/app_strings.dart';
import '../../theme/app_radius.dart';

class ReceiptPicker extends StatefulWidget {
  final String? initialUrl;
  final String? initialType;
  final ValueChanged<Map<String, dynamic>?>? onUploaded;
  final int maxBytes;
  final List<String> allowedTypes;

  const ReceiptPicker({
    super.key,
    this.initialUrl,
    this.initialType,
    this.onUploaded,
    this.maxBytes = 10 * 1024 * 1024,
    this.allowedTypes = const ['image', 'pdf'],
  });

  @override
  State<ReceiptPicker> createState() => _ReceiptPickerState();
}

class _ReceiptPickerState extends State<ReceiptPicker> {
  File? _pickedFile;
  String? _remoteUrl;
  String? _remoteType;
  int _remoteSize = 0;

  bool _uploading = false;
  double _progress = 0;
  String? _error;

  @override
  void initState() {
    super.initState();
    _remoteUrl = widget.initialUrl;
    _remoteType = widget.initialType;
  }

  bool get _hasFile =>
      _pickedFile != null || (_remoteUrl != null && _remoteUrl!.isNotEmpty);

  bool get _allowImage => widget.allowedTypes.contains('image');
  bool get _allowPdf => widget.allowedTypes.contains('pdf');

  int get _maxMb => (widget.maxBytes / 1024 / 1024).round();

  // ============================================================
  // Theme
  // ============================================================
  ColorScheme get _cs => Theme.of(context).colorScheme;
  bool get _isDark => Theme.of(context).brightness == Brightness.dark;

  // ============================================================
  Future<void> _pickSource() async {
    FocusScope.of(context).unfocus();

    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      backgroundColor: _cs.surface,
      builder: (_) => SafeArea(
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
              AppStrings.t('إرفاق الدليل', 'Attach proof', 'Joindre la preuve'),
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w900,
                color: _cs.onSurface,
              ),
            ),
            const SizedBox(height: 12),

            if (_allowImage) ...[
              _sourceTile(
                icon: Icons.photo_library_rounded,
                color: _cs.primary,
                title: AppStrings.t(
                  'من المعرض',
                  'From gallery',
                  'Depuis la galerie',
                ),
                subtitle: AppStrings.t(
                  'اختر لقطة شاشة',
                  'Choose a screenshot',
                  'Choisissez une capture',
                ),
                onTap: () {
                  Navigator.pop(context);
                  _pickImage(ImageSource.gallery);
                },
              ),
              _sourceTile(
                icon: Icons.camera_alt_rounded,
                color: _cs.tertiary,
                title: AppStrings.t(
                  'التقاط صورة',
                  'Take photo',
                  'Prendre une photo',
                ),
                subtitle: AppStrings.t(
                  'صوّر الوصل مباشرة',
                  'Capture the receipt',
                  'Capturez le reçu',
                ),
                onTap: () {
                  Navigator.pop(context);
                  _pickImage(ImageSource.camera);
                },
              ),
            ],

            if (_allowPdf)
              _sourceTile(
                icon: Icons.picture_as_pdf_rounded,
                color: _cs.error,
                title: AppStrings.t('ملف PDF', 'PDF file', 'Fichier PDF'),
                subtitle: AppStrings.t(
                  'اختر ملفاً من جهازك',
                  'Choose a file from your device',
                  'Choisissez un fichier',
                ),
                onTap: () {
                  Navigator.pop(context);
                  _pickPdf();
                },
              ),

            const SizedBox(height: 12),
          ],
        ),
      ),
    );
  }

  Widget _sourceTile({
    required IconData icon,
    required Color color,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return ListTile(
      leading: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: color.withValues(alpha: .12),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Icon(icon, color: color, size: 20),
      ),
      title: Text(
        title,
        style: TextStyle(fontWeight: FontWeight.w700, color: _cs.onSurface),
      ),
      subtitle: Text(
        subtitle,
        style: TextStyle(color: _cs.onSurfaceVariant, fontSize: 11.5),
      ),
      onTap: onTap,
    );
  }

  // ============================================================
  Future<void> _pickImage(ImageSource source) async {
    try {
      final picker = ImagePicker();
      final picked = await picker.pickImage(
        source: source,
        imageQuality: 85,
        maxWidth: 1920,
        maxHeight: 1920,
      );
      if (picked == null) return;

      final file = File(picked.path);
      final size = await file.length();

      if (size > widget.maxBytes) {
        _snackError(
          AppStrings.t(
            'الحجم يتجاوز $_maxMb MB',
            'Size exceeds $_maxMb MB',
            'Taille dépasse $_maxMb MB',
          ),
        );
        return;
      }

      setState(() {
        _pickedFile = file;
        _remoteUrl = null;
        _remoteType = null;
        _error = null;
      });

      await _upload(file, 'image');
    } catch (e) {
      _snackError('$e');
    }
  }

  Future<void> _pickPdf() async {
    try {
      final res = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['pdf'],
        allowMultiple: false,
      );
      if (res == null || res.files.isEmpty) return;

      final pf = res.files.first;
      if (pf.path == null) return;

      final file = File(pf.path!);
      final size = await file.length();

      if (size > widget.maxBytes) {
        _snackError(
          AppStrings.t(
            'الحجم يتجاوز $_maxMb MB',
            'Size exceeds $_maxMb MB',
            'Taille dépasse $_maxMb MB',
          ),
        );
        return;
      }

      setState(() {
        _pickedFile = file;
        _remoteUrl = null;
        _remoteType = null;
        _error = null;
      });

      await _upload(file, 'pdf');
    } catch (e) {
      _snackError('$e');
    }
  }

  // ============================================================
  Future<void> _upload(File file, String type) async {
    setState(() {
      _uploading = true;
      _progress = 0;
      _error = null;
    });

    final result = await UploadServiceV2.uploadFile(
      file: file,
      type: 'payment_receipt',
      onProgress: (sent, total) {
        if (total == 0) return;
        if (mounted) setState(() => _progress = sent / total);
      },
    );

    if (!mounted) return;

    if (result == null) {
      setState(() {
        _uploading = false;
        _error = AppStrings.t(
          'فشل رفع الملف',
          'Upload failed',
          'Échec du téléversement',
        );
        _pickedFile = null;
      });
      return;
    }

    setState(() {
      _uploading = false;
      _remoteUrl = result.url;
      _remoteType = type;
      _remoteSize = result.size;
      _pickedFile = null;
    });

    widget.onUploaded?.call({
      'url': result.url,
      'type': type,
      'size': result.size,
    });
  }

  void _remove() {
    setState(() {
      _pickedFile = null;
      _remoteUrl = null;
      _remoteType = null;
      _remoteSize = 0;
      _error = null;
    });
    widget.onUploaded?.call(null);
  }

  void _snackError(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        behavior: SnackBarBehavior.floating,
        backgroundColor: _cs.error,
      ),
    );
  }

  // ============================================================
  @override
  Widget build(BuildContext context) {
    if (_uploading) return _buildUploading();
    if (_hasFile) return _buildPreview();
    return _buildEmpty();
  }

  Widget _buildEmpty() {
    return GestureDetector(
      onTap: _pickSource,
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: _cs.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(AppRadius.lg),
          border: Border.all(
            color: _cs.primary.withValues(alpha: .35),
            width: 1.5,
          ),
        ),
        child: Column(
          children: [
            Container(
              width: 60,
              height: 60,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: _cs.primary.withValues(alpha: 0.12),
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.cloud_upload_rounded,
                color: _cs.primary,
                size: 30,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              AppStrings.t(
                'أرفق دليل التحويل',
                'Attach the transfer proof',
                'Joindre la preuve de transfert',
              ),
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w800,
                color: _cs.onSurface,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              AppStrings.t(
                'لقطة شاشة أو PDF (بحد أقصى $_maxMb MB)',
                'Screenshot or PDF (max $_maxMb MB)',
                'Capture ou PDF (max $_maxMb MB)',
              ),
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 11, color: _cs.onSurfaceVariant),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildUploading() {
    final percent = (_progress * 100).clamp(0, 100).toStringAsFixed(0);

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: _cs.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: _cs.primary.withValues(alpha: .35)),
      ),
      child: Column(
        children: [
          Icon(Icons.cloud_upload_rounded, color: _cs.primary, size: 40),
          const SizedBox(height: 12),
          Text(
            AppStrings.t('جاري الرفع...', 'Uploading...', 'Téléversement...'),
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: _cs.onSurface,
            ),
          ),
          const SizedBox(height: 14),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: _progress,
              minHeight: 8,
              backgroundColor: _cs.outlineVariant,
              valueColor: AlwaysStoppedAnimation<Color>(_cs.primary),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            '$percent%',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w800,
              color: _cs.primary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPreview() {
    if (_pickedFile != null || _remoteType == 'image') {
      return _buildImagePreview();
    }
    return _buildPdfPreview();
  }

  Widget _buildImagePreview() {
    return Stack(
      children: [
        Container(
          decoration: BoxDecoration(
            color: _cs.surfaceContainerHighest,
            borderRadius: BorderRadius.circular(AppRadius.lg),
            border: Border.all(color: _cs.primary.withValues(alpha: .45)),
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ClipRRect(
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(AppRadius.lg),
                ),
                child: AspectRatio(
                  aspectRatio: 4 / 3,
                  child: _pickedFile != null
                      ? Image.file(_pickedFile!, fit: BoxFit.cover)
                      : CachedNetworkImage(
                          imageUrl: _remoteUrl!,
                          fit: BoxFit.cover,
                          placeholder: (_, __) => Container(
                            color: _cs.surfaceContainerHighest,
                            child: const Center(
                              child: CircularProgressIndicator(strokeWidth: 2),
                            ),
                          ),
                          errorWidget: (_, __, ___) => Container(
                            color: _cs.surfaceContainerHighest,
                            alignment: Alignment.center,
                            child: Icon(
                              Icons.broken_image_rounded,
                              color: _cs.onSurfaceVariant,
                              size: 40,
                            ),
                          ),
                        ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(10),
                child: Row(
                  children: [
                    Icon(
                      Icons.check_circle_rounded,
                      color: _cs.primary,
                      size: 18,
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        AppStrings.t(
                          'تم الرفع بنجاح',
                          'Uploaded successfully',
                          'Téléversé avec succès',
                        ),
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                          color: _cs.primary,
                        ),
                      ),
                    ),
                    if (_remoteSize > 0)
                      Text(
                        '${(_remoteSize / 1024).toStringAsFixed(0)} KB',
                        style: TextStyle(
                          fontSize: 11,
                          color: _cs.onSurfaceVariant,
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),

        // زر الحذف
        Positioned(
          top: 8,
          right: 8,
          child: Material(
            color: Colors.black.withValues(alpha: 0.55),
            shape: const CircleBorder(),
            child: InkWell(
              customBorder: const CircleBorder(),
              onTap: _remove,
              child: const Padding(
                padding: EdgeInsets.all(6),
                child: Icon(Icons.close_rounded, color: Colors.white, size: 16),
              ),
            ),
          ),
        ),

        // زر الاستبدال
        Positioned(
          bottom: 50,
          right: 8,
          child: Material(
            color: _cs.primary,
            borderRadius: BorderRadius.circular(999),
            child: InkWell(
              borderRadius: BorderRadius.circular(999),
              onTap: _pickSource,
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.refresh_rounded,
                      color: _isDark ? _cs.onPrimary : Colors.white,
                      size: 14,
                    ),
                    const SizedBox(width: 4),
                    Flexible(child: Text(
                      AppStrings.t('استبدال', 'Replace', 'Remplacer'), maxLines: 1, overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: _isDark ? _cs.onPrimary : Colors.white,
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                      ),
                    )),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildPdfPreview() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: _cs.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: _cs.primary.withValues(alpha: .45)),
      ),
      child: Row(
        children: [
          Container(
            width: 50,
            height: 50,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: _cs.error.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(AppRadius.md),
            ),
            child: Icon(
              Icons.picture_as_pdf_rounded,
              color: _cs.error,
              size: 28,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  AppStrings.t(
                    'تم رفع الملف',
                    'File uploaded',
                    'Fichier téléversé',
                  ),
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    color: _cs.primary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  _remoteSize > 0
                      ? 'PDF — ${(_remoteSize / 1024).toStringAsFixed(0)} KB'
                      : 'PDF',
                  style: TextStyle(fontSize: 11, color: _cs.onSurfaceVariant),
                ),
              ],
            ),
          ),
          IconButton(
            onPressed: _remove,
            icon: Icon(
              Icons.delete_outline_rounded,
              color: _cs.error,
              size: 20,
            ),
          ),
        ],
      ),
    );
  }
}
