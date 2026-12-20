// lib/widgets/repair/repair_service_editor.dart

import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../core/upload_service_v2.dart';
import '../../models/repair_service_model.dart';
import '../../services/admin_service.dart';
import '../../core/app_strings.dart';
import '../../core/app_locale.dart';
import '../../theme/app_radius.dart';
import '../admin/image_picker_field.dart';
import '../common/app_button.dart';
import '../common/app_text_field.dart';

import 'package:test_flutter/widgets/common/safe_row.dart';
class RepairServiceEditor extends StatefulWidget {
  final RepairServiceModel? service;
  final VoidCallback onSaved;

  const RepairServiceEditor({super.key, this.service, required this.onSaved});

  @override
  State<RepairServiceEditor> createState() => _RepairServiceEditorState();
}

class _RepairServiceEditorState extends State<RepairServiceEditor> {
  final _formKey = GlobalKey<FormState>();

  final _nameCtrl = TextEditingController();
  final _descCtrl = TextEditingController();
  final _iconCtrl = TextEditingController(text: '🔧');
  final _priceCtrl = TextEditingController(text: '0');
  final _durationCtrl = TextEditingController();
  final _orderCtrl = TextEditingController();

  File? _pickedImage;
  String? _existingImageUrl;

  bool _showPrice = true;
  bool _showDuration = true;
  bool _saving = false;

  double _progress = 0;
  int _currentIdx = 0;
  int _totalFiles = 0;
  String _currentFile = '';

  final List<_EditableItem> _items = [];

  List<RepairMediaModel> _existingMedia = [];
  final List<File> _newMediaFiles = [];

  bool get _isEdit => widget.service != null;

  // ============================================================
  ColorScheme get _cs => Theme.of(context).colorScheme;
  bool get _isDark => Theme.of(context).brightness == Brightness.dark;

  Color get _accent =>
      _isDark ? const Color(0xFF72DED4) : const Color(0xFF4ECDC4);

  Color get _surface => _cs.surface;
  Color get _surfaceAlt => _cs.surfaceContainerHighest;
  Color get _textPrimary => _cs.onSurface;
  Color get _textSecondary => _cs.onSurfaceVariant;
  Color get _border => _cs.outlineVariant.withValues(alpha: .6);

  @override
  void initState() {
    super.initState();

    if (_isEdit) {
      final s = widget.service!;
      _nameCtrl.text = s.name;
      _descCtrl.text = s.description;
      _iconCtrl.text = s.icon;
      _priceCtrl.text = s.price.toStringAsFixed(0);
      _durationCtrl.text = s.duration;
      _orderCtrl.text = (s.displayOrder + 1).toString();
      _showPrice = s.showPrice;
      _showDuration = s.showDuration;
      _existingImageUrl = s.imageUrl;

      for (final item in s.items) {
        _items.add(_EditableItem.fromModel(item));
      }

      _existingMedia = List.from(s.media);
    } else {
      _orderCtrl.text = '1';
    }
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _descCtrl.dispose();
    _iconCtrl.dispose();
    _priceCtrl.dispose();
    _durationCtrl.dispose();
    _orderCtrl.dispose();
    for (final item in _items) {
      item.dispose();
    }
    super.dispose();
  }

  // ============================================================
  // Save
  // ============================================================
  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _saving = true;
      _progress = 0;
      _currentIdx = 0;
      _totalFiles = 1 + _newMediaFiles.length;
      _currentFile = '';
    });

    // ═══ 1. الصورة الرئيسية ═══
    String? imageUrl = _existingImageUrl;
    if (_pickedImage != null) {
      setState(() {
        _currentIdx = 1;
        _currentFile = _pickedImage!.path.split(Platform.pathSeparator).last;
        _progress = 0;
      });

      final r = await UploadServiceV2.uploadFile(
        file: _pickedImage!,
        type: 'repair_service',
        onProgress: (sent, total) {
          if (!mounted || total == 0) return;
          setState(() => _progress = (sent / total) * (1 / _totalFiles));
        },
      );

      if (r == null) {
        if (!mounted) return;
        setState(() => _saving = false);
        _snack(
          AppStrings.t(
            'فشل رفع الصورة الرئيسية',
            'Failed to upload main image',
            'Échec du téléchargement',
          ),
          isError: true,
        );
        return;
      }
      imageUrl = r.url;
    }

    // ═══ 2. الوسائط الإضافية ═══
    final List<Map<String, dynamic>> newMedia = [];
    if (_newMediaFiles.isNotEmpty) {
      for (int i = 0; i < _newMediaFiles.length; i++) {
        final f = _newMediaFiles[i];
        final idx = i + 2;

        if (!mounted) return;
        setState(() {
          _currentIdx = idx;
          _currentFile = f.path.split(Platform.pathSeparator).last;
        });

        final r = await UploadServiceV2.uploadFile(
          file: f,
          type: 'repair_service',
          onProgress: (sent, total) {
            if (!mounted || total == 0) return;
            setState(() {
              _progress = ((idx - 1) + (sent / total)) / _totalFiles;
            });
          },
        );

        if (r != null) {
          newMedia.add({
            'media_type': r.mediaType,
            'file_url': r.url,
            if (r.thumbnailUrl != null) 'thumbnail_url': r.thumbnailUrl,
            'file_size': r.size,
          });
        }
      }
    }

    // ═══ 3. بناء items ═══
    final List<Map<String, dynamic>> itemsJson = _items
        .where((i) => i.nameCtrl.text.trim().isNotEmpty)
        .map<Map<String, dynamic>>(
          (i) => {
            'name': i.nameCtrl.text.trim(),
            'description': i.descCtrl.text.trim(),
            'price': double.tryParse(i.priceCtrl.text.trim()) ?? 0.0,
          },
        )
        .toList();

    // ═══ 4. استدعاء الـ API ═══
    final order = int.tryParse(_orderCtrl.text.trim()) ?? 1;
    final res = _isEdit
        ? await AdminService.updateRepairService(
            id: widget.service!.id,
            name: _nameCtrl.text.trim(),
            description: _descCtrl.text.trim(),
            icon: _iconCtrl.text.trim(),
            price: double.tryParse(_priceCtrl.text.trim()) ?? 0,
            duration: _durationCtrl.text.trim(),
            displayOrder: order - 1,
            imageUrl: imageUrl,
            showPrice: _showPrice,
            showDuration: _showDuration,
          )
        : await AdminService.addRepairService(
            name: _nameCtrl.text.trim(),
            description: _descCtrl.text.trim(),
            icon: _iconCtrl.text.trim(),
            price: double.tryParse(_priceCtrl.text.trim()) ?? 0,
            duration: _durationCtrl.text.trim(),
            displayOrder: order - 1,
            imageUrl: imageUrl,
            showPrice: _showPrice,
            showDuration: _showDuration,
            items: itemsJson,
          );

    if (!mounted) return;

    if (res['success'] != true) {
      setState(() => _saving = false);
      _snack(
        res['message']?.toString() ??
            AppStrings.t('فشل الحفظ', 'Save failed', 'Échec'),
        isError: true,
      );
      return;
    }

    // ═══ 5. الخدمات الفرعية ═══
    final serviceId = _isEdit
        ? widget.service!.id
        : (res['service_id'] is int ? res['service_id'] as int : 0);

    if (_isEdit && serviceId > 0) {
      for (final old in widget.service!.items) {
        await AdminService.deleteRepairServiceItem(old.id);
      }
      for (final item in itemsJson) {
        await AdminService.addRepairServiceItem(
          serviceId: serviceId,
          itemName: (item['name'] as String?) ?? '',
          itemDescription: (item['description'] as String?) ?? '',
          price: ((item['price'] as num?) ?? 0).toDouble(),
        );
      }
    }

    // ═══ 6. ربط الوسائط ═══
    if (serviceId > 0 && newMedia.isNotEmpty) {
      for (final m in newMedia) {
        await AdminService.addRepairServiceMedia(
          serviceId: serviceId,
          mediaType: (m['media_type'] as String?) ?? 'image',
          fileUrl: (m['file_url'] as String?) ?? '',
          thumbnailUrl: m['thumbnail_url'] as String?,
          fileSize: ((m['file_size'] as num?) ?? 0).toInt(),
        );
      }
    }

    if (!mounted) return;
    setState(() => _saving = false);
    Navigator.pop(context);
    widget.onSaved();
    _snack(AppStrings.t('تم الحفظ', 'Saved', 'Enregistré'));
  }

  void _snack(String msg, {bool isError = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        behavior: SnackBarBehavior.floating,
        backgroundColor: isError ? _cs.error : null,
      ),
    );
  }

  // ============================================================
  // Build
  // ============================================================
  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: AppLocaleController.instance.direction,
      child: Container(
        padding: EdgeInsets.only(
          left: 20,
          right: 20,
          top: 16,
          bottom: MediaQuery.of(context).viewInsets.bottom + 20,
        ),
        decoration: BoxDecoration(
          color: _surface,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        ),
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.92,
        ),
        child: Stack(
          children: [
            // ═══ Content ═══
            SingleChildScrollView(
              child: Form(
                key: _formKey,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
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

                    // ═══ Header ═══
                    Row(
                      children: [
                        Container(
                          width: 46,
                          height: 46,
                          decoration: BoxDecoration(
                            color: _accent.withValues(alpha: .12),
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Icon(
                            _isEdit
                                ? Icons.edit_rounded
                                : Icons.add_circle_rounded,
                            color: _accent,
                            size: 22,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                _isEdit
                                    ? AppStrings.t(
                                        'تعديل خدمة',
                                        'Edit service',
                                        'Modifier le service',
                                      )
                                    : AppStrings.t(
                                        'خدمة جديدة',
                                        'New service',
                                        'Nouveau service',
                                      ),
                                style: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w900,
                                  color: _textPrimary,
                                ),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                _isEdit
                                    ? AppStrings.t(
                                        'حدّث بيانات الخدمة',
                                        'Update service details',
                                        'Mettre à jour les détails',
                                      )
                                    : AppStrings.t(
                                        'أضف خدمة تصليح جديدة',
                                        'Add a new repair service',
                                        'Ajouter un nouveau service',
                                      ),
                                style: TextStyle(
                                  fontSize: 12,
                                  color: _textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 20),

                    // ═══ Main Image ═══
                    _sectionTitle(
                      Icons.image_rounded,
                      AppStrings.t(
                        'الصورة الرئيسية',
                        'Main image',
                        'Image principale',
                      ),
                    ),
                    const SizedBox(height: 10),
                    ImagePickerField(
                      initialUrl: _existingImageUrl,
                      size: 160,
                      onPicked: (file) => setState(() => _pickedImage = file),
                    ),

                    const SizedBox(height: 22),

                    // ═══ Basic Info ═══
                    _sectionTitle(
                      Icons.info_outline_rounded,
                      AppStrings.t(
                        'المعلومات الأساسية',
                        'Basic info',
                        'Informations de base',
                      ),
                    ),
                    const SizedBox(height: 10),

                    AppTextField(
                      controller: _nameCtrl,
                      label: AppStrings.t(
                        'اسم الخدمة',
                        'Service name',
                        'Nom du service',
                      ),
                      icon: Icons.build_circle_outlined,
                      validator: (v) => (v == null || v.trim().isEmpty)
                          ? AppStrings.t(
                              'اسم الخدمة مطلوب',
                              'Service name required',
                              'Nom requis',
                            )
                          : null,
                    ),
                    const SizedBox(height: 12),

                    AppTextField(
                      controller: _descCtrl,
                      label: AppStrings.t(
                        'الوصف',
                        'Description',
                        'Description',
                      ),
                      icon: Icons.description_outlined,
                      maxLines: 3,
                      validator: (v) => (v == null || v.trim().isEmpty)
                          ? AppStrings.t(
                              'الوصف مطلوب',
                              'Description required',
                              'Description requise',
                            )
                          : null,
                    ),
                    const SizedBox(height: 12),

                    Row(
                      children: [
                        Expanded(
                          child: AppTextField(
                            controller: _iconCtrl,
                            label: AppStrings.t('الرمز', 'Icon', 'Icône'),
                            icon: Icons.emoji_emotions_outlined,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: AppTextField(
                            controller: _orderCtrl,
                            label: AppStrings.t('الترتيب', 'Order', 'Ordre'),
                            icon: Icons.format_list_numbered_rounded,
                            keyboardType: TextInputType.number,
                            formatters: [
                              FilteringTextInputFormatter.digitsOnly,
                            ],
                            validator: (v) {
                              final n = int.tryParse(v ?? '');
                              if (n == null || n < 1) {
                                return AppStrings.t('≥ 1', '≥ 1', '≥ 1');
                              }
                              return null;
                            },
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 22),

                    // ═══ Price & Duration ═══
                    _sectionTitle(
                      Icons.attach_money_rounded,
                      AppStrings.t(
                        'السعر والمدة',
                        'Price & duration',
                        'Prix et durée',
                      ),
                    ),
                    const SizedBox(height: 10),

                    AppTextField(
                      controller: _priceCtrl,
                      label: AppStrings.t(
                        'السعر (DA)',
                        'Price (DA)',
                        'Prix (DA)',
                      ),
                      icon: Icons.attach_money_rounded,
                      keyboardType: TextInputType.number,
                      formatters: [FilteringTextInputFormatter.digitsOnly],
                    ),
                    const SizedBox(height: 8),
                    _switchTile(
                      title: AppStrings.t(
                        'إظهار السعر للعميل',
                        'Show price to customer',
                        'Afficher le prix au client',
                      ),
                      subtitle: _showPrice
                          ? AppStrings.t(
                              'سيظهر السعر',
                              'Price will be shown',
                              'Le prix sera affiché',
                            )
                          : AppStrings.t(
                              'سيُخفى السعر',
                              'Price will be hidden',
                              'Le prix sera masqué',
                            ),
                      value: _showPrice,
                      icon: Icons.visibility_rounded,
                      onChanged: (v) => setState(() => _showPrice = v),
                    ),

                    const SizedBox(height: 12),

                    AppTextField(
                      controller: _durationCtrl,
                      label: AppStrings.t('المدة', 'Duration', 'Durée'),
                      icon: Icons.schedule_rounded,
                    ),
                    const SizedBox(height: 8),
                    _switchTile(
                      title: AppStrings.t(
                        'إظهار المدة للعميل',
                        'Show duration to customer',
                        'Afficher la durée au client',
                      ),
                      subtitle: _showDuration
                          ? AppStrings.t(
                              'ستظهر المدة',
                              'Duration will be shown',
                              'La durée sera affichée',
                            )
                          : AppStrings.t(
                              'ستُخفى المدة',
                              'Duration will be hidden',
                              'La durée sera masquée',
                            ),
                      value: _showDuration,
                      icon: Icons.timer_rounded,
                      onChanged: (v) => setState(() => _showDuration = v),
                    ),

                    const SizedBox(height: 22),

                    // ═══ Sub-services ═══
                    _sectionTitle(
                      Icons.build_rounded,
                      AppStrings.t(
                        'الخدمات الفرعية',
                        'Sub-services',
                        'Sous-services',
                      ),
                    ),
                    const SizedBox(height: 4),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: Text(
                        AppStrings.t(
                          'أضف خدمات تفصيلية داخل هذه الخدمة (اختياري)',
                          'Add detailed services inside this service (optional)',
                          'Ajoutez des services détaillés (facultatif)',
                        ),
                        style: TextStyle(fontSize: 11.5, color: _textSecondary),
                      ),
                    ),
                    const SizedBox(height: 12),

                    ..._items.asMap().entries.map((entry) {
                      return _buildItemCard(entry.key, entry.value);
                    }),

                    const SizedBox(height: 8),
                    OutlinedButton.icon(
                      onPressed: () {
                        setState(() => _items.add(_EditableItem()));
                      },
                      icon: const Icon(Icons.add_rounded, size: 18),
                      label: Text(
                        AppStrings.t(
                          'إضافة خدمة فرعية',
                          'Add sub-service',
                          'Ajouter un sous-service',
                        ),
                      ),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: _accent,
                        side: BorderSide(color: _accent),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(AppRadius.md),
                        ),
                        padding: const EdgeInsets.symmetric(vertical: 12),
                      ),
                    ),

                    const SizedBox(height: 22),

                    // ═══ Additional Images ═══
                    _sectionTitle(
                      Icons.photo_library_rounded,
                      AppStrings.t(
                        'صور إضافية للخدمة',
                        'Additional service images',
                        'Images supplémentaires',
                      ),
                    ),
                    const SizedBox(height: 4),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: Text(
                        AppStrings.t(
                          'حتى 10 صور (تظهر في صفحة تفاصيل الخدمة)',
                          'Up to 10 images (shown in service details)',
                          'Jusqu\'à 10 images',
                        ),
                        style: TextStyle(fontSize: 11.5, color: _textSecondary),
                      ),
                    ),
                    const SizedBox(height: 12),

                    MultiImagePickerField(
                      initialUrls: _existingMedia
                          .where((m) => m.isImage)
                          .map((m) => m.fileUrl)
                          .toList(),
                      initialFiles: _newMediaFiles,
                      maxImages: 10,
                      onChanged: (urls, files) {
                        _existingMedia.removeWhere(
                          (m) => m.isImage && !urls.contains(m.fileUrl),
                        );
                        _newMediaFiles
                          ..clear()
                          ..addAll(files);
                      },
                    ),

                    const SizedBox(height: 26),

                    // ═══ Save Button ═══
                    AppButton(
                      label: _isEdit
                          ? AppStrings.t(
                              'تحديث الخدمة',
                              'Update service',
                              'Mettre à jour',
                            )
                          : AppStrings.t(
                              'إضافة الخدمة',
                              'Add service',
                              'Ajouter le service',
                            ),
                      icon: _isEdit ? Icons.save_rounded : Icons.add_rounded,
                      color: _accent,
                      loading: _saving,
                      onPressed: _save,
                    ),
                  ],
                ),
              ),
            ),

            // ═══ Progress Overlay ═══
            if (_saving && _totalFiles > 0)
              Positioned.fill(
                child: Container(
                  color: Colors.black.withValues(alpha: .55),
                  alignment: Alignment.center,
                  child: Container(
                    padding: const EdgeInsets.all(20),
                    margin: const EdgeInsets.symmetric(horizontal: 30),
                    decoration: BoxDecoration(
                      color: _surface,
                      borderRadius: BorderRadius.circular(AppRadius.lg),
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.cloud_upload_rounded,
                          color: _accent,
                          size: 42,
                        ),
                        const SizedBox(height: 10),
                        Text(
                          _totalFiles > 1
                              ? AppStrings.t(
                                  'جاري الرفع ($_currentIdx/$_totalFiles)',
                                  'Uploading ($_currentIdx/$_totalFiles)',
                                  'Téléchargement ($_currentIdx/$_totalFiles)',
                                )
                              : AppStrings.t(
                                  'جاري الرفع...',
                                  'Uploading...',
                                  'Téléchargement...',
                                ),
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w900,
                            color: _textPrimary,
                          ),
                        ),
                        const SizedBox(height: 6),
                        if (_currentFile.isNotEmpty)
                          Text(
                            _currentFile,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 11,
                              color: _textSecondary,
                            ),
                          ),
                        const SizedBox(height: 14),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: LinearProgressIndicator(
                            value: _progress.clamp(0.0, 1.0),
                            minHeight: 10,
                            backgroundColor: _cs.outlineVariant,
                            valueColor: AlwaysStoppedAnimation<Color>(_accent),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          '${(_progress * 100).clamp(0, 100).toStringAsFixed(0)}%',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w900,
                            color: _accent,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  // ============================================================
  // Section Title
  // ============================================================
  Widget _sectionTitle(IconData icon, String text) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: SafeRow(
        children: [
          Container(
            width: 4,
            height: 18,
            decoration: BoxDecoration(
              color: _accent,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(width: 8),
          Icon(icon, size: 15, color: _accent),
          const SizedBox(width: 6),
          Text(
            text,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w900,
              color: _textPrimary,
            ),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // Switch Tile
  // ============================================================
  Widget _switchTile({
    required String title,
    required String subtitle,
    required bool value,
    required IconData icon,
    required ValueChanged<bool> onChanged,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 4),
      decoration: BoxDecoration(
        color: _surfaceAlt,
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: _border),
      ),
      child: SwitchListTile(
        value: value,
        onChanged: onChanged,
        activeColor: _accent,
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
        secondary: Icon(
          icon,
          color: value ? _accent : _textSecondary,
          size: 20,
        ),
        title: Text(
          title,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w700,
            color: _textPrimary,
          ),
        ),
        subtitle: Text(
          subtitle,
          style: TextStyle(fontSize: 11, color: _textSecondary),
        ),
      ),
    );
  }

  // ============================================================
  // Item Card
  // ============================================================
  Widget _buildItemCard(int index, _EditableItem item) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: _surfaceAlt,
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: _border),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                width: 28,
                height: 28,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: _accent.withValues(alpha: .15),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  '${index + 1}',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w900,
                    color: _accent,
                  ),
                ),
              ),
              const Spacer(),
              IconButton(
                onPressed: () {
                  setState(() {
                    item.dispose();
                    _items.removeAt(index);
                  });
                },
                icon: Icon(
                  Icons.delete_outline_rounded,
                  color: _cs.error,
                  size: 20,
                ),
                tooltip: AppStrings.t('حذف', 'Delete', 'Supprimer'),
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(),
              ),
            ],
          ),
          const SizedBox(height: 8),
          AppTextField(
            controller: item.nameCtrl,
            label: AppStrings.t(
              'اسم الخدمة الفرعية',
              'Sub-service name',
              'Nom du sous-service',
            ),
            icon: Icons.label_outline,
          ),
          const SizedBox(height: 8),
          AppTextField(
            controller: item.descCtrl,
            label: AppStrings.t(
              'الوصف (اختياري)',
              'Description (optional)',
              'Description (facultatif)',
            ),
            icon: Icons.description_outlined,
            maxLines: 2,
          ),
          const SizedBox(height: 8),
          AppTextField(
            controller: item.priceCtrl,
            label: AppStrings.t('السعر (DA)', 'Price (DA)', 'Prix (DA)'),
            icon: Icons.attach_money_rounded,
            keyboardType: TextInputType.number,
            formatters: [FilteringTextInputFormatter.digitsOnly],
          ),
        ],
      ),
    );
  }
}

// ============================================================
class _EditableItem {
  final TextEditingController nameCtrl;
  final TextEditingController descCtrl;
  final TextEditingController priceCtrl;
  final int? existingId;

  _EditableItem({
    this.existingId,
    String name = '',
    String description = '',
    double price = 0,
  }) : nameCtrl = TextEditingController(text: name),
       descCtrl = TextEditingController(text: description),
       priceCtrl = TextEditingController(
         text: price > 0 ? price.toStringAsFixed(0) : '',
       );

  factory _EditableItem.fromModel(RepairItemModel m) => _EditableItem(
    existingId: m.id,
    name: m.name,
    description: m.description,
    price: m.price,
  );

  void dispose() {
    nameCtrl.dispose();
    descCtrl.dispose();
    priceCtrl.dispose();
  }
}
