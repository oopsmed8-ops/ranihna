class CommentModel {
  final int id;
  final int postId;
  final int userId;
  final String userName;
  final String userAvatar;
  final bool userVerified;
  final String content;
  final String createdAt;
  final int? parentId;
  final List<CommentModel> replies;

  CommentModel({
    required this.id,
    required this.postId,
    required this.userId,
    required this.userName,
    required this.userAvatar,
    required this.userVerified,
    required this.content,
    required this.createdAt,
    this.parentId,
    required this.replies,
  });

  factory CommentModel.fromJson(Map<String, dynamic> j) => CommentModel(
        id: j['id'] ?? 0,
        postId: j['post_id'] ?? 0,
        userId: j['user_id'] ?? 0,
        userName: j['user_name'] ?? '',
        userAvatar: j['user_avatar'] ?? '',
        userVerified: j['user_verified'] == 1 || j['user_verified'] == true,
        content: j['content'] ?? '',
        createdAt: j['created_at']?.toString() ?? '',
        parentId: j['parent_id'],
        replies: ((j['replies'] as List?) ?? [])
            .map((e) =>
                CommentModel.fromJson(Map<String, dynamic>.from(e as Map)))
            .toList(),
      );

  String get timeAgo {
    if (createdAt.isEmpty) return '';
    try {
      final dt = DateTime.parse(createdAt.replaceFirst(' ', 'T'));
      final diff = DateTime.now().difference(dt);
      if (diff.inMinutes < 1) return 'الآن';
      if (diff.inMinutes < 60) return '${diff.inMinutes} د';
      if (diff.inHours < 24) return '${diff.inHours} س';
      if (diff.inDays < 7) return '${diff.inDays} ي';
      return '${dt.day}/${dt.month}/${dt.year}';
    } catch (_) {
      return createdAt;
    }
  }
}