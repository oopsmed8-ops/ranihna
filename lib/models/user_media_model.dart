class UserMediaModel {
  final int id;
  final int userId;
  final String mediaType; // 'image' | 'video' | 'audio'
  final String fileUrl;
  final String? thumbnailUrl;
  final String? caption;
  final int fileSize;
  final int durationSeconds;
  final int displayOrder;
  final bool isProfilePicture;
  final String createdAt;

  UserMediaModel({
    required this.id,
    required this.userId,
    required this.mediaType,
    required this.fileUrl,
    this.thumbnailUrl,
    this.caption,
    this.fileSize = 0,
    this.durationSeconds = 0,
    this.displayOrder = 0,
    this.isProfilePicture = false,
    required this.createdAt,
  });

  // ============================================================
  // From JSON
  // ============================================================
  factory UserMediaModel.fromJson(Map<String, dynamic> j) {
    return UserMediaModel(
      id: _parseInt(j['id']) ?? 0,
      userId: _parseInt(j['user_id']) ?? 0,
      mediaType: j['media_type']?.toString() ?? 'image',
      fileUrl: j['file_url']?.toString() ?? '',
      thumbnailUrl: j['thumbnail_url']?.toString(),
      caption: j['caption']?.toString(),
      fileSize: _parseInt(j['file_size']) ?? 0,
      durationSeconds: _parseInt(j['duration_seconds']) ?? 0,
      displayOrder: _parseInt(j['display_order']) ?? 0,
      isProfilePicture: _parseBool(j['is_profile_picture']),
      createdAt: j['created_at']?.toString() ?? '',
    );
  }

  // ============================================================
  // Copy With
  // ============================================================
  UserMediaModel copyWith({
    int? id,
    int? userId,
    String? mediaType,
    String? fileUrl,
    String? thumbnailUrl,
    String? caption,
    int? fileSize,
    int? durationSeconds,
    int? displayOrder,
    bool? isProfilePicture,
    String? createdAt,
  }) {
    return UserMediaModel(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      mediaType: mediaType ?? this.mediaType,
      fileUrl: fileUrl ?? this.fileUrl,
      thumbnailUrl: thumbnailUrl ?? this.thumbnailUrl,
      caption: caption ?? this.caption,
      fileSize: fileSize ?? this.fileSize,
      durationSeconds: durationSeconds ?? this.durationSeconds,
      displayOrder: displayOrder ?? this.displayOrder,
      isProfilePicture: isProfilePicture ?? this.isProfilePicture,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  // ============================================================
  // Parsing Helpers
  // ============================================================
  static int? _parseInt(dynamic v) {
    if (v == null) return null;
    if (v is int) return v;
    if (v is num) return v.toInt();
    return int.tryParse(v.toString());
  }

  static bool _parseBool(dynamic v) {
    if (v == null) return false;
    if (v is bool) return v;
    if (v is int) return v == 1;
    if (v is num) return v != 0;
    final s = v.toString().toLowerCase();
    return s == 'true' || s == '1';
  }

  // ============================================================
  // Helpers
  // ============================================================
  bool get isImage => mediaType == 'image';
  bool get isVideo => mediaType == 'video';
  bool get isAudio => mediaType == 'audio';

  /// الحجم بصيغة قابلة للقراءة
  String get fileSizeLabel {
    if (fileSize <= 0) return '—';
    if (fileSize < 1024) return '$fileSize B';
    if (fileSize < 1024 * 1024) {
      return '${(fileSize / 1024).toStringAsFixed(1)} KB';
    }
    return '${(fileSize / (1024 * 1024)).toStringAsFixed(1)} MB';
  }

  /// المدة بصيغة قابلة للقراءة (mm:ss)
  String get durationLabel {
    if (durationSeconds <= 0) return '';
    final minutes = durationSeconds ~/ 60;
    final seconds = durationSeconds % 60;
    return '${minutes.toString().padLeft(2, '0')}:'
        '${seconds.toString().padLeft(2, '0')}';
  }

  /// التاريخ بصيغة مختصرة
  String get dateLabel {
    if (createdAt.isEmpty) return '';
    try {
      final dt = DateTime.parse(createdAt.replaceFirst(' ', 'T'));
      return '${dt.day}/${dt.month}/${dt.year}';
    } catch (_) {
      return createdAt.length >= 10 ? createdAt.substring(0, 10) : createdAt;
    }
  }

  @override
  String toString() =>
      'UserMediaModel(id: $id, type: $mediaType, url: $fileUrl)';

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is UserMediaModel &&
          runtimeType == other.runtimeType &&
          id == other.id;

  @override
  int get hashCode => id.hashCode;
}