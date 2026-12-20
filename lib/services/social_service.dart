import '../core/api_client.dart';
import '../core/constants.dart';
import '../core/session_manager.dart';
import '../models/comment_model.dart';
import '../models/post_model.dart';
import '../models/user_model_light.dart';

class SocialService {
  // ═══════════════════════════════════════════════════════════════
  // Posts
  // ═══════════════════════════════════════════════════════════════

  static Future<List<PostModel>> fetchPosts({
    int limit = 30,
    int offset = 0,
    int? userId,
    String feedType = 'all',
  }) async {
    final u = await SessionManager.getUser();
    final currentUserId = u?['id'] ?? 0;

    String endpoint;
    if (userId != null) {
      endpoint =
          '/api/posts/user/$userId?current_user_id=$currentUserId&limit=$limit&offset=$offset';
    } else {
      endpoint =
          '/api/posts?limit=$limit&offset=$offset&current_user_id=$currentUserId&feed_type=$feedType';
    }

    final res = await ApiClient.get(AppConstants.full(endpoint));
    if (res['success'] != true) return [];

    return ((res['posts'] as List?) ?? [])
        .map((e) => PostModel.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();
  }

  static Future<PostModel?> fetchPost(int id) async {
    final u = await SessionManager.getUser();
    final currentUserId = u?['id'] ?? 0;

    final res = await ApiClient.get(
      AppConstants.full('/api/posts/$id?current_user_id=$currentUserId'),
    );
    if (res['success'] != true) return null;
    return PostModel.fromJson(Map<String, dynamic>.from(res['post'] as Map));
  }

  static Future<Map<String, dynamic>> createPost({
    required String content,
    String visibility = 'public',
    String? locationName,
    double? latitude,
    double? longitude,
    List<Map<String, dynamic>> media = const [],
    Map<String, dynamic>? poll,
  }) async {
    final u = await SessionManager.getUser();
    if (u == null) return {'success': false, 'message': 'يجب تسجيل الدخول'};

    return ApiClient.post(
      AppConstants.full('/api/posts/create'),
      {
        'user_id': u['id'],
        'content': content,
        'visibility': visibility,
        if (locationName != null) 'location_name': locationName,
        if (latitude != null) 'latitude': latitude,
        if (longitude != null) 'longitude': longitude,
        if (media.isNotEmpty) 'media': media,
        if (poll != null) 'poll': poll,
      },
    );
  }

  static Future<Map<String, dynamic>> updatePost({
    required int id,
    String? content,
    String? visibility,
    String? locationName,
  }) async {
    final u = await SessionManager.getUser();
    if (u == null) return {'success': false, 'message': 'يجب تسجيل الدخول'};

    return ApiClient.post(
      AppConstants.full('/api/posts/$id/update'),
      {
        'user_id': u['id'],
        if (content != null) 'content': content,
        if (visibility != null) 'visibility': visibility,
        if (locationName != null) 'location_name': locationName,
      },
    );
  }

  static Future<Map<String, dynamic>> deletePost(int id) async {
    final u = await SessionManager.getUser();
    if (u == null) return {'success': false, 'message': 'يجب تسجيل الدخول'};

    return ApiClient.post(
      AppConstants.full('/api/posts/$id/delete'),
      {'user_id': u['id']},
    );
  }

  static Future<Map<String, dynamic>> togglePin(int id) async {
    final u = await SessionManager.getUser();
    if (u == null) return {'success': false, 'message': 'يجب تسجيل الدخول'};

    return ApiClient.post(
      AppConstants.full('/api/posts/$id/pin'),
      {'user_id': u['id']},
    );
  }

  // ═══════════════════════════════════════════════════════════════
  // Comments
  // ═══════════════════════════════════════════════════════════════

  static Future<List<CommentModel>> fetchComments(int postId) async {
    final res = await ApiClient.get(
      AppConstants.full('/api/posts/$postId/comments'),
    );
    if (res['success'] != true) return [];
    return ((res['comments'] as List?) ?? [])
        .map((e) => CommentModel.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();
  }

  static Future<Map<String, dynamic>> addComment({
    required int postId,
    required String content,
    int? parentId,
  }) async {
    final u = await SessionManager.getUser();
    if (u == null) return {'success': false, 'message': 'يجب تسجيل الدخول'};

    return ApiClient.post(
      AppConstants.full('/api/comments/add'),
      {
        'post_id': postId,
        'user_id': u['id'],
        'content': content,
        if (parentId != null) 'parent_id': parentId,
      },
    );
  }

  static Future<Map<String, dynamic>> deleteComment(int commentId) async {
    final u = await SessionManager.getUser();
    if (u == null) return {'success': false, 'message': 'يجب تسجيل الدخول'};

    return ApiClient.post(
      AppConstants.full('/api/comments/$commentId/delete'),
      {'user_id': u['id']},
    );
  }

  // ═══════════════════════════════════════════════════════════════
  // Reactions
  // ═══════════════════════════════════════════════════════════════

  static Future<Map<String, dynamic>> toggleReaction({
    required String targetType,
    required int targetId,
    required String reactionType,
  }) async {
    final u = await SessionManager.getUser();
    if (u == null) return {'success': false, 'message': 'يجب تسجيل الدخول'};

    return ApiClient.post(
      AppConstants.full('/api/reactions/toggle'),
      {
        'user_id': u['id'],
        'target_type': targetType,
        'target_id': targetId,
        'reaction_type': reactionType,
      },
    );
  }

  static Future<Map<String, dynamic>> fetchReactions({
    required String targetType,
    required int targetId,
  }) async {
    final res = await ApiClient.get(
      AppConstants.full(
          '/api/reactions?target_type=$targetType&target_id=$targetId'),
    );
    if (res['success'] != true) return {};
    return res;
  }

  // ═══════════════════════════════════════════════════════════════
  // Bookmarks
  // ═══════════════════════════════════════════════════════════════

  static Future<Map<String, dynamic>> toggleBookmark(int postId) async {
    final u = await SessionManager.getUser();
    if (u == null) return {'success': false, 'message': 'يجب تسجيل الدخول'};

    return ApiClient.post(
      AppConstants.full('/api/bookmarks/toggle'),
      {
        'user_id': u['id'],
        'post_id': postId,
      },
    );
  }

  static Future<List<PostModel>> fetchBookmarks({
    int limit = 30,
    int offset = 0,
  }) async {
    final u = await SessionManager.getUser();
    if (u == null) return [];

    final res = await ApiClient.get(
      AppConstants.full(
          '/api/bookmarks?user_id=${u['id']}&limit=$limit&offset=$offset'),
    );

    if (res['success'] != true) return [];

    return ((res['posts'] as List?) ?? [])
        .map((e) => PostModel.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();
  }

  // ═══════════════════════════════════════════════════════════════
  // Reposts
  // ═══════════════════════════════════════════════════════════════

  static Future<Map<String, dynamic>> toggleRepost(int postId) async {
    final u = await SessionManager.getUser();
    if (u == null) return {'success': false, 'message': 'يجب تسجيل الدخول'};

    return ApiClient.post(
      AppConstants.full('/api/reposts/toggle'),
      {
        'user_id': u['id'],
        'post_id': postId,
      },
    );
  }

  // ═══════════════════════════════════════════════════════════════
  // Follow / Unfollow
  // ═══════════════════════════════════════════════════════════════

  static Future<Map<String, dynamic>> toggleFollow(int targetUserId) async {
    final u = await SessionManager.getUser();
    if (u == null) return {'success': false, 'message': 'يجب تسجيل الدخول'};

    return ApiClient.post(
      AppConstants.full('/api/follows/toggle'),
      {
        'follower_id': u['id'],
        'following_id': targetUserId,
      },
    );
  }

  static Future<bool> isFollowing(int targetUserId) async {
    final u = await SessionManager.getUser();
    if (u == null) return false;

    try {
      final res = await ApiClient.get(
        AppConstants.full(
            '/api/users/${u['id']}/is-following/$targetUserId'),
      );

      return res['success'] == true && res['is_following'] == true;
    } catch (_) {
      return false;
    }
  }

  /// إحصائيات المتابعة (عدد المتابعين + المتابَعين)
  static Future<Map<String, int>> fetchFollowStats(int userId) async {
    try {
      final res = await ApiClient.get(
        AppConstants.full('/api/users/$userId/follow-stats'),
      );

      if (res['success'] != true) {
        return {'followers': 0, 'following': 0};
      }

      final stats = (res['stats'] as Map?)?.cast<String, dynamic>() ?? {};
      return {
        'followers': _toInt(stats['followers']),
        'following': _toInt(stats['following']),
      };
    } catch (_) {
      return {'followers': 0, 'following': 0};
    }
  }

  /// قائمة المتابعين
  static Future<List<UserLight>> fetchFollowers(
    int userId, {
    int limit = 100,
  }) async {
    try {
      final res = await ApiClient.get(
        AppConstants.full('/api/users/$userId/followers?limit=$limit'),
      );

      if (res['success'] != true) return [];

      return ((res['followers'] as List?) ?? [])
          .map((e) => UserLight.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList();
    } catch (_) {
      return [];
    }
  }

  /// قائمة المتابَعين
  static Future<List<UserLight>> fetchFollowing(
    int userId, {
    int limit = 100,
  }) async {
    try {
      final res = await ApiClient.get(
        AppConstants.full('/api/users/$userId/following?limit=$limit'),
      );

      if (res['success'] != true) return [];

      return ((res['following'] as List?) ?? [])
          .map((e) => UserLight.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList();
    } catch (_) {
      return [];
    }
  }

  // ═══════════════════════════════════════════════════════════════
  // Polls
  // ═══════════════════════════════════════════════════════════════

  static Future<Map<String, dynamic>> votePoll({
    required int pollId,
    required int optionId,
  }) async {
    final u = await SessionManager.getUser();
    if (u == null) return {'success': false, 'message': 'يجب تسجيل الدخول'};

    return ApiClient.post(
      AppConstants.full('/api/polls/vote'),
      {
        'poll_id': pollId,
        'option_id': optionId,
        'user_id': u['id'],
      },
    );
  }

  // ═══════════════════════════════════════════════════════════════
  // Hashtags & Trending
  // ═══════════════════════════════════════════════════════════════

  static Future<List<Map<String, dynamic>>> fetchTrendingHashtags({
    int limit = 20,
  }) async {
    try {
      final res = await ApiClient.get(
        AppConstants.full('/api/hashtags/trending?limit=$limit'),
      );
      if (res['success'] != true) return [];

      return ((res['hashtags'] as List?) ?? [])
          .map((e) => Map<String, dynamic>.from(e as Map))
          .toList();
    } catch (_) {
      return [];
    }
  }

  static Future<List<PostModel>> fetchPostsByHashtag(
    String tag, {
    int limit = 30,
    int offset = 0,
  }) async {
    final u = await SessionManager.getUser();
    final cur = u?['id'] ?? 0;
    final encoded = Uri.encodeComponent(tag);

    try {
      final res = await ApiClient.get(
        AppConstants.full(
            '/api/hashtags/$encoded/posts?user_id=$cur&limit=$limit&offset=$offset'),
      );

      if (res['success'] != true) return [];

      return ((res['posts'] as List?) ?? [])
          .map((e) => PostModel.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList();
    } catch (_) {
      return [];
    }
  }

  // ═══════════════════════════════════════════════════════════════
  // Mentions
  // ═══════════════════════════════════════════════════════════════

  static Future<List<Map<String, dynamic>>> fetchMyMentions({
    int limit = 50,
    int offset = 0,
  }) async {
    final u = await SessionManager.getUser();
    if (u == null) return [];

    try {
      final res = await ApiClient.get(
        AppConstants.full(
            '/api/mentions?user_id=${u['id']}&limit=$limit&offset=$offset'),
      );

      if (res['success'] != true) return [];

      return ((res['mentions'] as List?) ?? [])
          .map((e) => Map<String, dynamic>.from(e as Map))
          .toList();
    } catch (_) {
      return [];
    }
  }

  // ═══════════════════════════════════════════════════════════════
  // Stats
  // ═══════════════════════════════════════════════════════════════

  static Future<Map<String, dynamic>> fetchStats({int? userId}) async {
    try {
      final endpoint = userId != null
          ? '/api/social/stats?user_id=$userId'
          : '/api/social/stats';
      final res = await ApiClient.get(AppConstants.full(endpoint));
      if (res['success'] != true) return {};
      return (res['stats'] as Map?)?.cast<String, dynamic>() ?? {};
    } catch (_) {
      return {};
    }
  }

  // ═══════════════════════════════════════════════════════════════
  // Private helpers
  // ═══════════════════════════════════════════════════════════════

  static int _toInt(dynamic v) {
    if (v is int) return v;
    if (v is num) return v.toInt();
    return int.tryParse(v?.toString() ?? '') ?? 0;
  }
}