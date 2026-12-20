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

  // ✅ جديد
  final bool isBookmarked;
  final int repostsCount;
  final int bookmarksCount;
  final List<String> hashtags;
  final Map<String, dynamic>? poll;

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
    this.isBookmarked = false,
    this.repostsCount = 0,
    this.bookmarksCount = 0,
    this.hashtags = const [],
    this.poll,
  });

  factory PostModel.fromJson(Map<String, dynamic> j) => PostModel(
        id: _toInt(j['id']),
        userId: _toInt(j['user_id']),
        userName: j['user_name']?.toString() ?? '',
        userAvatar: j['user_avatar']?.toString() ?? '',
        userVerified: _toBool(j['user_verified']),
        content: j['content']?.toString() ?? '',
        visibility: j['visibility']?.toString() ?? 'public',
        locationName: j['location_name']?.toString(),
        latitude: _toDouble(j['latitude']),
        longitude: _toDouble(j['longitude']),
        isPinned: _toBool(j['is_pinned']),
        createdAt: j['created_at']?.toString() ?? '',
        media: ((j['media'] as List?) ?? [])
            .map((e) =>
                PostMedia.fromJson(Map<String, dynamic>.from(e as Map)))
            .toList(),
        commentsCount: _toInt(j['comments_count']),
        reactionsCount: _toInt(j['reactions_count']),
        reactionsSummary: _mapInt(j['reactions_summary']),
        userReaction: j['user_reaction']?.toString(),
        isBookmarked: _toBool(j['is_bookmarked']),
        repostsCount: _toInt(j['reposts_count']),
        bookmarksCount: _toInt(j['bookmarks_count']),
        hashtags: ((j['hashtags'] as List?) ?? [])
            .map((e) => e.toString())
            .toList(),
        poll: j['poll'] is Map
            ? Map<String, dynamic>.from(j['poll'] as Map)
            : null,
      );

  PostModel copyWith({
    int? commentsCount,
    int? reactionsCount,
    Map<String, int>? reactionsSummary,
    String? userReaction,
    bool clearUserReaction = false,
    bool? isBookmarked,
    int? repostsCount,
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
        isBookmarked: isBookmarked ?? this.isBookmarked,
        repostsCount: repostsCount ?? this.repostsCount,
        bookmarksCount: bookmarksCount,
        hashtags: hashtags,
        poll: poll,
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

  static int _toInt(dynamic v) {
    if (v is int) return v;
    if (v is num) return v.toInt();
    return int.tryParse(v?.toString() ?? '') ?? 0;
  }

  static double? _toDouble(dynamic v) {
    if (v == null) return null;
    if (v is num) return v.toDouble();
    return double.tryParse(v.toString());
  }

  static bool _toBool(dynamic v) {
    if (v is bool) return v;
    if (v is int) return v == 1;
    if (v is num) return v != 0;
    final s = v?.toString().toLowerCase() ?? '';
    return s == 'true' || s == '1';
  }

  static Map<String, int> _mapInt(dynamic v) {
    if (v is! Map) return {};
    return v.map((k, val) => MapEntry(
          k.toString(),
          val is num ? val.toInt() : int.tryParse(val.toString()) ?? 0,
        ));
  }
}

class PostMedia {
  final int id;
  final String mediaType;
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
        id: PostModel._toInt(j['id']),
        mediaType: j['media_type']?.toString() ?? 'image',
        fileUrl: j['file_url']?.toString() ?? '',
        thumbnailUrl: j['thumbnail_url']?.toString(),
        fileSize: PostModel._toInt(j['file_size']),
        durationSeconds: PostModel._toInt(j['duration_seconds']),
        displayOrder: PostModel._toInt(j['display_order']),
      );

  bool get isImage => mediaType == 'image';
  bool get isVideo => mediaType == 'video';
  bool get isAudio => mediaType == 'audio';
}