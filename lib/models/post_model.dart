class PostModel {
  final int id;
  final int userId;
  final String userName;
  final String userAvatar;
  final bool userVerified;
  final String content;
  final String visibility;
  final String? locationName;
  final double? latitude;
  final double? longitude;
  final bool isPinned;
  final String createdAt;
  final List<PostMedia> media;
  final int commentsCount;
  final int reactionsCount;
  final Map<String, int> reactionsSummary;
  final String? userReaction;

  PostModel({
    required this.id,
    required this.userId,
    required this.userName,
    required this.userAvatar,
    required this.userVerified,
    required this.content,
    required this.visibility,
    this.locationName,
    this.latitude,
    this.longitude,
    required this.isPinned,
    required this.createdAt,
    required this.media,
    required this.commentsCount,
    required this.reactionsCount,
    required this.reactionsSummary,
    this.userReaction,
  });

  factory PostModel.fromJson(Map<String, dynamic> j) => PostModel(
        id: j['id'] ?? 0,
        userId: j['user_id'] ?? 0,
        userName: j['user_name'] ?? '',
        userAvatar: j['user_avatar'] ?? '',
        userVerified: j['user_verified'] == 1 || j['user_verified'] == true,
        content: j['content'] ?? '',
        visibility: j['visibility'] ?? 'public',
        locationName: j['location_name'],
        latitude: (j['latitude'] is num)
            ? (j['latitude'] as num).toDouble()
            : null,
        longitude: (j['longitude'] is num)
            ? (j['longitude'] as num).toDouble()
            : null,
        isPinned: j['is_pinned'] == 1 || j['is_pinned'] == true,
        createdAt: j['created_at']?.toString() ?? '',
        media: ((j['media'] as List?) ?? [])
            .map((e) => PostMedia.fromJson(Map<String, dynamic>.from(e as Map)))
            .toList(),
        commentsCount: j['comments_count'] ?? 0,
        reactionsCount: j['reactions_count'] ?? 0,
        reactionsSummary: Map<String, int>.from(
          (j['reactions_summary'] as Map?)?.map(
                (k, v) => MapEntry(k.toString(), (v is num) ? v.toInt() : 0),
              ) ??
              {},
        ),
        userReaction: j['user_reaction'],
      );

  PostModel copyWith({
    int? commentsCount,
    int? reactionsCount,
    Map<String, int>? reactionsSummary,
    String? userReaction,
    bool clearUserReaction = false,
  }) =>
      PostModel(
        id: id,
        userId: userId,
        userName: userName,
        userAvatar: userAvatar,
        userVerified: userVerified,
        content: content,
        visibility: visibility,
        locationName: locationName,
        latitude: latitude,
        longitude: longitude,
        isPinned: isPinned,
        createdAt: createdAt,
        media: media,
        commentsCount: commentsCount ?? this.commentsCount,
        reactionsCount: reactionsCount ?? this.reactionsCount,
        reactionsSummary: reactionsSummary ?? this.reactionsSummary,
        userReaction:
            clearUserReaction ? null : (userReaction ?? this.userReaction),
      );

  String get timeAgo {
    if (createdAt.isEmpty) return '';
    try {
      final dt = DateTime.parse(createdAt.replaceFirst(' ', 'T'));
      final diff = DateTime.now().difference(dt);
      if (diff.inMinutes < 1) return 'الآن';
      if (diff.inMinutes < 60) return '${diff.inMinutes} دقيقة';
      if (diff.inHours < 24) return '${diff.inHours} ساعة';
      if (diff.inDays < 7) return '${diff.inDays} يوم';
      return '${dt.day}/${dt.month}/${dt.year}';
    } catch (_) {
      return createdAt;
    }
  }

  String get topReaction {
    if (reactionsSummary.isEmpty) return '';
    final sorted = reactionsSummary.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    return sorted.first.key;
  }
}

class PostMedia {
  final int id;
  final String mediaType; // image | video | audio
  final String fileUrl;
  final String? thumbnailUrl;
  final int fileSize;
  final int durationSeconds;
  final int displayOrder;

  PostMedia({
    required this.id,
    required this.mediaType,
    required this.fileUrl,
    this.thumbnailUrl,
    required this.fileSize,
    required this.durationSeconds,
    required this.displayOrder,
  });

  factory PostMedia.fromJson(Map<String, dynamic> j) => PostMedia(
        id: j['id'] ?? 0,
        mediaType: j['media_type'] ?? 'image',
        fileUrl: j['file_url'] ?? '',
        thumbnailUrl: j['thumbnail_url'],
        fileSize: j['file_size'] ?? 0,
        durationSeconds: j['duration_seconds'] ?? 0,
        displayOrder: j['display_order'] ?? 0,
      );

  bool get isImage => mediaType == 'image';
  bool get isVideo => mediaType == 'video';
  bool get isAudio => mediaType == 'audio';
}