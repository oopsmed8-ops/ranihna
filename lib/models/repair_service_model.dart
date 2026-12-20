// lib/models/repair_service_model.dart

class RepairServiceModel {
  final int id;
  final String name;
  final String description;
  final String icon;
  final String category;
  final double price;
  final String duration;
  final bool isActive;
  final int displayOrder;
  final String? imageUrl;
  final bool showPrice;
  final bool showDuration;
  final List<RepairMediaModel> media;
  final List<RepairItemModel> items;

  RepairServiceModel({
    required this.id,
    required this.name,
    required this.description,
    required this.icon,
    required this.category,
    required this.price,
    required this.duration,
    required this.isActive,
    this.displayOrder = 0,
    this.imageUrl,
    this.showPrice = true,
    this.showDuration = true,
    this.media = const [],
    required this.items,
  });

  factory RepairServiceModel.fromJson(Map<String, dynamic> j) {
    final rawItems = (j['items'] as List?) ?? [];
    final items = rawItems
        .map((e) => RepairItemModel.fromJson(
              Map<String, dynamic>.from(e as Map),
            ))
        .toList();

    final rawMedia = (j['media'] as List?) ?? [];
    final media = rawMedia
        .map((e) => RepairMediaModel.fromJson(
              Map<String, dynamic>.from(e as Map),
            ))
        .toList();

    return RepairServiceModel(
      id: _parseInt(j['id']) ?? 0,
      name: j['name']?.toString() ?? '',
      description: j['description']?.toString() ?? '',
      icon: j['icon']?.toString() ?? '🔧',
      category: j['category']?.toString() ?? 'general',
      price: _parseDouble(j['price']),
      duration: j['duration']?.toString() ?? '',
      isActive: _parseBool(j['is_active']),
      displayOrder: _parseInt(j['display_order']) ?? 0,
      imageUrl: _nullIfEmpty(j['image_url']),
      showPrice: _parseBool(j['show_price'], defaultValue: true),
      showDuration: _parseBool(j['show_duration'], defaultValue: true),
      media: media,
      items: items,
    );
  }

  bool get shouldShowPrice => showPrice && price > 0;
  bool get shouldShowDuration =>
      showDuration && duration.trim().isNotEmpty;
  bool get hasImage => imageUrl != null && imageUrl!.isNotEmpty;

  List<String> get allImageUrls {
    final urls = <String>[];
    if (hasImage) urls.add(imageUrl!);
    urls.addAll(media.where((m) => m.isImage).map((m) => m.fileUrl));
    return urls;
  }

  static int? _parseInt(dynamic v) {
    if (v == null) return null;
    if (v is int) return v;
    if (v is num) return v.toInt();
    return int.tryParse(v.toString());
  }

  static double _parseDouble(dynamic v) {
    if (v == null) return 0.0;
    if (v is num) return v.toDouble();
    return double.tryParse(v.toString()) ?? 0.0;
  }

  static bool _parseBool(dynamic v, {bool defaultValue = false}) {
    if (v == null) return defaultValue;
    if (v is bool) return v;
    if (v is int) return v == 1;
    if (v is num) return v != 0;
    final s = v.toString().toLowerCase();
    if (s == 'true' || s == '1') return true;
    if (s == 'false' || s == '0') return false;
    return defaultValue;
  }

  static String? _nullIfEmpty(dynamic v) {
    if (v == null) return null;
    final s = v.toString().trim();
    return s.isEmpty ? null : s;
  }
}

// ============================================================
// RepairItemModel — الخدمات الفرعية
// ============================================================
class RepairItemModel {
  final int id;
  final String name;
  final String description;
  final double price;
  final bool isActive;

  RepairItemModel({
    required this.id,
    required this.name,
    required this.description,
    required this.price,
    this.isActive = true,
  });

  factory RepairItemModel.fromJson(Map<String, dynamic> j) =>
      RepairItemModel(
        id: (j['id'] is int)
            ? j['id']
            : int.tryParse(j['id']?.toString() ?? '') ?? 0,
        name: j['item_name']?.toString() ?? '',
        description: j['item_description']?.toString() ?? '',
        price: (j['price'] is num)
            ? (j['price'] as num).toDouble()
            : double.tryParse(j['price']?.toString() ?? '') ?? 0.0,
        isActive: j['is_active'] == null ||
            j['is_active'] == true ||
            j['is_active'] == 1,
      );

  bool get hasPrice => price > 0;
}

// ============================================================
// RepairMediaModel — الوسائط الإضافية للخدمة/الطلب
// ============================================================
class RepairMediaModel {
  final int id;
  final int serviceId;
  final String mediaType; // image | video | audio | file
  final String fileUrl;
  final String? thumbnailUrl;
  final int fileSize;
  final int displayOrder;
  final String? originalFilename;

  RepairMediaModel({
    required this.id,
    required this.serviceId,
    required this.mediaType,
    required this.fileUrl,
    this.thumbnailUrl,
    this.fileSize = 0,
    this.displayOrder = 0,
    this.originalFilename,
  });

  factory RepairMediaModel.fromJson(Map<String, dynamic> j) =>
      RepairMediaModel(
        id: (j['id'] is int)
            ? j['id']
            : int.tryParse(j['id']?.toString() ?? '') ?? 0,
        serviceId: (j['service_id'] is int)
            ? j['service_id']
            : (j['request_id'] is int)
                ? j['request_id']
                : int.tryParse(
                        (j['service_id'] ?? j['request_id'])
                                ?.toString() ??
                            '') ??
                    0,
        mediaType: j['media_type']?.toString() ?? 'image',
        fileUrl: j['file_url']?.toString() ?? '',
        thumbnailUrl: j['thumbnail_url']?.toString(),
        fileSize: (j['file_size'] is int)
            ? j['file_size']
            : int.tryParse(j['file_size']?.toString() ?? '') ?? 0,
        displayOrder: (j['display_order'] is int)
            ? j['display_order']
            : int.tryParse(j['display_order']?.toString() ?? '') ?? 0,
        originalFilename: j['original_filename']?.toString(),
      );

  bool get isImage => mediaType == 'image';
  bool get isVideo => mediaType == 'video';
  bool get isAudio => mediaType == 'audio';
  bool get isFile => mediaType == 'file' || mediaType == 'document';

  String get icon {
    switch (mediaType) {
      case 'image':
        return '🖼️';
      case 'video':
        return '🎥';
      case 'audio':
        return '🎤';
      case 'file':
        return '📄';
      default:
        return '📎';
    }
  }

  String get sizeLabel {
    if (fileSize < 1024) return '$fileSize B';
    if (fileSize < 1024 * 1024) {
      return '${(fileSize / 1024).toStringAsFixed(1)} KB';
    }
    return '${(fileSize / (1024 * 1024)).toStringAsFixed(1)} MB';
  }
}