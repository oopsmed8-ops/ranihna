// lib/widgets/admin/product_image_manager.dart

import 'dart:io';
import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:image_picker/image_picker.dart';
import '../../core/upload_service_v2.dart';
import '../../models/product_image_model.dart';
import '../../services/product_image_service.dart';
import '../../services/settings_service_v2.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_radius.dart';
import '../../core/app_strings.dart';
import '../../core/app_locale.dart';

import 'package:test_flutter/widgets/common/safe_row.dart';
class ProductImageManager extends StatefulWidget {
  final int? productId;
  final int maxMain;
  final int? maxSecondary;
  final VoidCallback? onChanged;

  const ProductImageManager({
    super.key,
    this.productId,
    this.maxMain = 3,
    this.maxSecondary,
    this.onChanged,
  });

  @override
  State<ProductImageManager> createState() => ProductImageManagerState();
}

class ProductImageManagerState extends State<ProductImageManager> {
  List<ProductImageModel> _mainImages = [];
  List<ProductImageModel> _secondaryImages = [];

  final List<_LocalImage> _pendingMain = [];
  final List<_LocalImage> _pendingSecondary = [];

  bool _loading = false;
  bool _uploading = false;
  double _progress = 0;

  int _maxSecondary = 10;

  // ============================================================
  ColorScheme get _cs => Theme.of(context).colorScheme;
  bool get _isDark => Theme.of(context).brightness == Brightness.dark;

  bool get _isNewProduct => widget.productId == null;

  int get _totalMain => _mainImages.length + _pendingMain.length;
  int get _totalSecondary => _secondaryImages.length + _pendingSecondary.length;

  bool get _canAddMain => _totalMain < widget.maxMain;
  bool get _canAddSecondary => _totalSecondary < _maxSecondary;

  bool get hasPending =>
      _pendingMain.isNotEmpty || _pendingSecondary.isNotEmpty;
  bool get isUploading => _uploading;

  Map<String, int> get pendingCounts => {
    'main': _pendingMain.length,
    'secondary': _pendingSecondary.length,
    'total': _pendingMain.length + _pendingSecondary.length,
  };

  // ============================================================
  @override
  void initState() {
    super.initState();
    _maxSecondary = widget.maxSecondary ?? 10;
    _loadSecondarySetting();
    if (!_isNewProduct) _loadExisting();
  }

  Future<void> _loadSecondarySetting() async {
    if (widget.maxSecondary != null) return;
    try {
      final value = await SettingsServiceV2.fetchMaxSecondaryImages();
      if (!mounted) return;
      setState(() => _maxSecondary = value);
    } catch (_) {}
  }

  Future<void> _loadExisting() async {
    setState(() => _loading = true);
    final res = await ProductImageService.fetchImages(
      widget.productId!,
      randomize: false,
    );
    if (!mounted) return;
    setState(() {
      _mainImages = res['main'] ?? [];
      _secondaryImages = res['secondary'] ?? [];
      _loading = false;
    });
  }

  // ============================================================
  // Add
  // ============================================================
  Future<void> _addMainImage() async {
    if (!_canAddMain) {
      _snack(
        AppStrings.t(
          'الحد الأقصى ${widget.maxMain} صور رئيسية',
          'Maximum ${widget.maxMain} main images',
          'Maximum ${widget.maxMain} images principales',
        ),
      );
      return;
    }
    await _pickAndUpload(isMain: true);
  }

  Future<void> _addSecondaryImage() async {
    if (!_canAddSecondary) {
      _snack(
        AppStrings.t(
          'الحد الأقصى $_maxSecondary صور ثانوية',
          'Maximum $_maxSecondary secondary images',
          'Maximum $_maxSecondary images secondaires',
        ),
      );
      return;
    }
    await _pickAndUpload(isMain: false);
  }

  Future<void> _pickAndUpload({required bool isMain}) async {
    final source = await _pickSource();
    if (source == null) return;

    try {
      final picker = ImagePicker();
      final picked = await picker.pickImage(
        source: source,
        imageQuality: 75,
        maxWidth: 1600,
        maxHeight: 1600,
      );
      if (picked == null) return;

      final file = File(picked.path);

      if (_isNewProduct) {
        setState(() {
          if (isMain) {
            _pendingMain.add(_LocalImage(file: file, isMain: true));
          } else {
            _pendingSecondary.add(_LocalImage(file: file, isMain: false));
          }
        });
        widget.onChanged?.call();
        return;
      }

      setState(() {
        _uploading = true;
        _progress = 0;
      });

      final res = await UploadServiceV2.uploadFile(
        file: file,
        type: 'product',
        onProgress: (sent, total) {
          if (total == 0) return;
          if (mounted) setState(() => _progress = sent / total);
        },
      );

      if (!mounted) return;

      if (res == null) {
        setState(() => _uploading = false);
        _snack(
          AppStrings.t(
            'فشل رفع الصورة',
            'Upload failed',
            'Échec du téléchargement',
          ),
        );
        return;
      }

      final addRes = await ProductImageService.addImage(
        productId: widget.productId!,
        fileUrl: res.url,
        isMain: isMain,
      );

      setState(() => _uploading = false);

      if (addRes['success'] == true) {
        await _loadExisting();
        widget.onChanged?.call();
      } else {
        _snack(
          addRes['message']?.toString() ??
              AppStrings.t(
                'فشل الحفظ',
                'Save failed',
                'Échec de l\'enregistrement',
              ),
        );
      }
    } catch (e) {
      if (mounted) setState(() => _uploading = false);
      _snack('$e');
    }
  }

  Future<ImageSource?> _pickSource() async {
    return showModalBottomSheet<ImageSource>(
      context: context,
      backgroundColor: _cs.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 12),
            Container(
              width: 44,
              height: 4,
              decoration: BoxDecoration(
                color: _cs.outlineVariant,
                borderRadius: BorderRadius.circular(4),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              AppStrings.t('إضافة صورة', 'Add image', 'Ajouter une image'),
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w900,
                color: _cs.onSurface,
              ),
            ),
            const SizedBox(height: 12),
            ListTile(
              leading: Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: _cs.primary.withValues(alpha: .12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  Icons.photo_library_rounded,
                  color: _cs.primary,
                  size: 20,
                ),
              ),
              title: Text(
                AppStrings.t('من المعرض', 'From gallery', 'Depuis la galerie'),
                style: TextStyle(
                  color: _cs.onSurface,
                  fontWeight: FontWeight.w700,
                ),
              ),
              onTap: () => Navigator.pop(context, ImageSource.gallery),
            ),
            ListTile(
              leading: Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: _cs.tertiary.withValues(alpha: .12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  Icons.camera_alt_rounded,
                  color: _cs.tertiary,
                  size: 20,
                ),
              ),
              title: Text(
                AppStrings.t('من الكاميرا', 'From camera', 'Depuis la caméra'),
                style: TextStyle(
                  color: _cs.onSurface,
                  fontWeight: FontWeight.w700,
                ),
              ),
              onTap: () => Navigator.pop(context, ImageSource.camera),
            ),
            const SizedBox(height: 12),
          ],
        ),
      ),
    );
  }

  // ============================================================
  // Delete / Toggle
  // ============================================================
  Future<void> _deleteImage(ProductImageModel img) async {
    final ok = await _confirmDelete();
    if (!ok) return;

    final res = await ProductImageService.deleteImage(img.id);
    if (!mounted) return;

    if (res['success'] == true) {
      await _loadExisting();
      widget.onChanged?.call();
    } else {
      _snack(
        res['message']?.toString() ??
            AppStrings.t(
              'فشل الحذف',
              'Delete failed',
              'Échec de la suppression',
            ),
      );
    }
  }

  Future<void> _toggleMain(ProductImageModel img) async {
    if (!img.isMain && _totalMain >= widget.maxMain) {
      _snack(
        AppStrings.t(
          'الحد الأقصى ${widget.maxMain} صور رئيسية',
          'Maximum ${widget.maxMain} main images',
          'Maximum ${widget.maxMain} images principales',
        ),
      );
      return;
    }

    final res = await ProductImageService.toggleMain(img.id);
    if (!mounted) return;

    if (res['success'] == true) {
      await _loadExisting();
      widget.onChanged?.call();
    } else {
      _snack(
        res['message']?.toString() ??
            AppStrings.t(
              'فشل التبديل',
              'Toggle failed',
              'Échec du basculement',
            ),
      );
    }
  }

  Future<bool> _confirmDelete() async {
    return (await showDialog<bool>(
          context: context,
          builder: (_) => AlertDialog(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppRadius.xl),
            ),
            title: Text(
              AppStrings.t('حذف الصورة', 'Delete image', 'Supprimer l\'image'),
              style: const TextStyle(fontWeight: FontWeight.w900),
            ),
            content: Text(
              AppStrings.t(
                'هل أنت متأكد من حذف هذه الصورة؟',
                'Delete this image?',
                'Supprimer cette image ?',
              ),
              style: const TextStyle(height: 1.5),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: Text(AppStrings.t('تراجع', 'Cancel', 'Annuler')),
              ),
              TextButton(
                onPressed: () => Navigator.pop(context, true),
                style: TextButton.styleFrom(foregroundColor: _cs.error),
                child: Text(
                  AppStrings.t('حذف', 'Delete', 'Supprimer'),
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
              ),
            ],
          ),
        )) ??
        false;
  }

  void _snack(String msg) {
    if (!mounted || msg.isEmpty) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg), behavior: SnackBarBehavior.floating),
    );
  }

  // ============================================================
  // Public methods
  // ============================================================
  Future<List<Map<String, dynamic>>> uploadPendingImages() async {
    if (_pendingMain.isEmpty && _pendingSecondary.isEmpty) return [];

    final result = <Map<String, dynamic>>[];
    final total = _pendingMain.length + _pendingSecondary.length;
    int processed = 0;

    setState(() {
      _uploading = true;
      _progress = 0;
    });

    for (final pending in _pendingMain) {
      final res = await UploadServiceV2.uploadFile(
        file: pending.file,
        type: 'product',
        onProgress: (sent, t) {
          if (t == 0) return;
          if (mounted) {
            setState(() => _progress = (processed + (sent / t)) / total);
          }
        },
      );
      processed++;
      if (res != null) {
        result.add({'file_url': res.url, 'is_main': 1});
      }
    }

    for (final pending in _pendingSecondary) {
      final res = await UploadServiceV2.uploadFile(
        file: pending.file,
        type: 'product',
        onProgress: (sent, t) {
          if (t == 0) return;
          if (mounted) {
            setState(() => _progress = (processed + (sent / t)) / total);
          }
        },
      );
      processed++;
      if (res != null) {
        result.add({'file_url': res.url, 'is_main': 0});
      }
    }

    if (mounted) setState(() => _uploading = false);
    return result;
  }

  void clearPending() {
    if (!mounted) return;
    setState(() {
      _pendingMain.clear();
      _pendingSecondary.clear();
    });
  }

  // ============================================================
  // Build
  // ============================================================
  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return Padding(
        padding: const EdgeInsets.all(20),
        child: Center(child: CircularProgressIndicator(color: _cs.primary)),
      );
    }

    return Stack(
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _sectionHeader(
              title: AppStrings.t(
                'الصور الرئيسية',
                'Main images',
                'Images principales',
              ),
              subtitle: AppStrings.t(
                '$_totalMain / ${widget.maxMain} — تظهر في بطاقة المنتج وتتبدل تلقائياً',
                '$_totalMain / ${widget.maxMain} — Shown in product card, rotate automatically',
                '$_totalMain / ${widget.maxMain} — Affichées dans la carte produit',
              ),
              color: const Color(0xFFF57C00),
              icon: Icons.star_rounded,
            ),
            const SizedBox(height: 10),
            _buildMainGrid(),
            const SizedBox(height: 20),
            _sectionHeader(
              title: AppStrings.t(
                'صور إضافية',
                'Secondary images',
                'Images secondaires',
              ),
              subtitle: AppStrings.t(
                '$_totalSecondary / $_maxSecondary — تظهر في صفحة تفاصيل المنتج',
                '$_totalSecondary / $_maxSecondary — Shown in product details',
                '$_totalSecondary / $_maxSecondary — Affichées dans les détails',
              ),
              color: _cs.primary,
              icon: Icons.photo_library_rounded,
            ),
            const SizedBox(height: 10),
            _buildSecondaryGrid(),
            const SizedBox(height: 12),
          ],
        ),
        if (_uploading)
          Positioned.fill(
            child: Container(
              color: Colors.black.withValues(alpha: 0.5),
              alignment: Alignment.center,
              child: Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: _cs.surface,
                  borderRadius: BorderRadius.circular(AppRadius.lg),
                  border: Border.all(color: _cs.outlineVariant),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.cloud_upload_rounded,
                      color: _cs.primary,
                      size: 40,
                    ),
                    const SizedBox(height: 10),
                    Text(
                      AppStrings.t(
                        'جاري الرفع... ${(_progress * 100).clamp(0, 100).toStringAsFixed(0)}%',
                        'Uploading... ${(_progress * 100).clamp(0, 100).toStringAsFixed(0)}%',
                        'Téléchargement... ${(_progress * 100).clamp(0, 100).toStringAsFixed(0)}%',
                      ),
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                        color: _cs.onSurface,
                      ),
                    ),
                    const SizedBox(height: 10),
                    SizedBox(
                      width: 200,
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(6),
                        child: LinearProgressIndicator(
                          value: _progress.clamp(0, 1),
                          minHeight: 8,
                          backgroundColor: _cs.outlineVariant,
                          valueColor: AlwaysStoppedAnimation(_cs.primary),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildMainGrid() {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        ..._mainImages.map(_remoteTile),
        ..._pendingMain.map((p) => _localTile(p, isMain: true)),
        if (_canAddMain)
          _addTile(
            onTap: _addMainImage,
            label: AppStrings.t('رئيسية', 'Main', 'Principale'),
          ),
      ],
    );
  }

  Widget _buildSecondaryGrid() {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        ..._secondaryImages.map(_remoteTile),
        ..._pendingSecondary.map((p) => _localTile(p, isMain: false)),
        if (_canAddSecondary)
          _addTile(
            onTap: _addSecondaryImage,
            label: AppStrings.t('إضافية', 'Extra', 'Supplémentaire'),
          ),
      ],
    );
  }

  Widget _remoteTile(ProductImageModel img) {
    final starColor = const Color(0xFFF57C00);
    return Stack(
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(AppRadius.md),
          child: SizedBox(
            width: 90,
            height: 90,
            child: CachedNetworkImage(
              imageUrl: img.fileUrl,
              fit: BoxFit.cover,
              placeholder: (_, __) => Container(
                color: _cs.surfaceContainerHighest,
                child: const Center(
                  child: SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                ),
              ),
              errorWidget: (_, __, ___) => Container(
                color: _cs.surfaceContainerHighest,
                child: Icon(
                  Icons.broken_image_rounded,
                  color: _cs.onSurfaceVariant,
                ),
              ),
            ),
          ),
        ),
        if (img.isMain)
          Positioned(
            top: 4,
            left: 4,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
              decoration: BoxDecoration(
                color: starColor,
                borderRadius: BorderRadius.circular(4),
              ),
              child: const Icon(
                Icons.star_rounded,
                size: 10,
                color: Colors.white,
              ),
            ),
          ),
        Positioned(
          top: -6,
          right: -6,
          child: Material(
            color: _cs.error,
            shape: const CircleBorder(),
            child: InkWell(
              customBorder: const CircleBorder(),
              onTap: () => _deleteImage(img),
              child: const Padding(
                padding: EdgeInsets.all(3),
                child: Icon(Icons.close_rounded, size: 12, color: Colors.white),
              ),
            ),
          ),
        ),
        Positioned(
          bottom: -6,
          right: -6,
          child: Material(
            color: img.isMain ? _cs.onSurfaceVariant : starColor,
            shape: const CircleBorder(),
            child: InkWell(
              customBorder: const CircleBorder(),
              onTap: () => _toggleMain(img),
              child: Padding(
                padding: const EdgeInsets.all(3),
                child: Icon(
                  img.isMain ? Icons.star_border_rounded : Icons.star_rounded,
                  size: 12,
                  color: Colors.white,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _localTile(_LocalImage img, {required bool isMain}) {
    final starColor = const Color(0xFFF57C00);
    return Stack(
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(AppRadius.md),
          child: Image.file(img.file, width: 90, height: 90, fit: BoxFit.cover),
        ),
        if (isMain)
          Positioned(
            top: 4,
            left: 4,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
              decoration: BoxDecoration(
                color: starColor,
                borderRadius: BorderRadius.circular(4),
              ),
              child: const Icon(
                Icons.star_rounded,
                size: 10,
                color: Colors.white,
              ),
            ),
          ),
        Positioned(
          bottom: 4,
          left: 4,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
            decoration: BoxDecoration(
              color: AppColors.warning.withValues(alpha: 0.9),
              borderRadius: BorderRadius.circular(4),
            ),
            child: Text(
              AppStrings.t('معلّقة', 'Pending', 'En attente'),
              style: const TextStyle(
                fontSize: 8,
                fontWeight: FontWeight.w700,
                color: Colors.white,
              ),
            ),
          ),
        ),
        Positioned(
          top: -6,
          right: -6,
          child: Material(
            color: _cs.error,
            shape: const CircleBorder(),
            child: InkWell(
              customBorder: const CircleBorder(),
              onTap: () {
                setState(() {
                  if (isMain) {
                    _pendingMain.remove(img);
                  } else {
                    _pendingSecondary.remove(img);
                  }
                });
                widget.onChanged?.call();
              },
              child: const Padding(
                padding: EdgeInsets.all(3),
                child: Icon(Icons.close_rounded, size: 12, color: Colors.white),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _addTile({required VoidCallback onTap, required String label}) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 90,
        height: 90,
        decoration: BoxDecoration(
          color: _cs.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(AppRadius.md),
          border: Border.all(color: _cs.outlineVariant, width: 1.5),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.add_rounded, size: 28, color: _cs.onSurfaceVariant),
            const SizedBox(height: 4),
            Text(
              label,
              style: TextStyle(
                fontSize: 9,
                color: _cs.onSurfaceVariant,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _sectionHeader({
    required String title,
    required String subtitle,
    required Color color,
    required IconData icon,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SafeRow(
          children: [
            Container(
              width: 4,
              height: 16,
              decoration: BoxDecoration(
                color: color,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(width: 8),
            Icon(icon, size: 14, color: color),
            const SizedBox(width: 6),
            Text(
              title,
              style: TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w800,
                color: _cs.onSurface,
              ),
            ),
          ],
        ),
        const SizedBox(height: 3),
        Padding(
          padding: const EdgeInsets.only(left: 26),
          child: Text(
            subtitle,
            style: TextStyle(
              fontSize: 10.5,
              color: _cs.onSurfaceVariant,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
      ],
    );
  }
}

class _LocalImage {
  final File file;
  final bool isMain;
  _LocalImage({required this.file, required this.isMain});
}
