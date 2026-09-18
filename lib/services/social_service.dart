import '../core/api_client.dart';
import '../core/constants.dart';
import '../core/session_manager.dart';
import '../models/comment_model.dart';
import '../models/post_model.dart';

class SocialService {
  // ============ Posts ============
  static Future<List<PostModel>> fetchPosts({
    int limit = 30,
    int offset = 0,
    int? userId,
  }) async {
    final u = await SessionManager.getUser();
    final currentUserId = u?['id'] ?? 0;

    final endpoint = userId != null
        ? '/api/posts/user/$userId?current_user_id=$currentUserId&limit=$limit&offset=$offset'
        : '/api/posts?limit=$limit&offset=$offset&current_user_id=$currentUserId';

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

  // ============ Comments ============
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

  // ============ Reactions ============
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

  // ============ Social Stats ============
  static Future<Map<String, dynamic>> fetchStats({int? userId}) async {
    final endpoint = userId != null
        ? '/api/social/stats?user_id=$userId'
        : '/api/social/stats';
    final res = await ApiClient.get(AppConstants.full(endpoint));
    if (res['success'] != true) return {};
    return (res['stats'] as Map?)?.cast<String, dynamic>() ?? {};
  }
}