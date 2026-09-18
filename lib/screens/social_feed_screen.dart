import 'package:flutter/material.dart';
import '../core/tracking_manager.dart';
import '../models/post_model.dart';
import '../services/settings_service_v2.dart';
import '../services/social_service.dart';
import '../theme/app_colors.dart';
import '../widgets/common/app_empty.dart';
import '../widgets/common/app_error.dart';
import '../widgets/social/create_post_sheet.dart';
import '../widgets/social/post_card.dart';
import '../widgets/social/post_skeleton.dart';
import 'post_details_screen.dart';

class SocialFeedScreen extends StatefulWidget {
  final int? userId;
  final String? title;

  const SocialFeedScreen({super.key, this.userId, this.title});

  @override
  State<SocialFeedScreen> createState() => _SocialFeedScreenState();
}

class _SocialFeedScreenState extends State<SocialFeedScreen> {
  final _scrollCtrl = ScrollController();

  List<PostModel> _posts = [];
  bool _loading = true;
  bool _loadingMore = false;
  bool _hasMore = true;
  String? _error;

  int _offset = 0;
  int _perPage = 10;

  @override
  void initState() {
    super.initState();
    _scrollCtrl.addListener(_onScroll);
    _bootstrap();
  }

  @override
  void dispose() {
    _scrollCtrl.dispose();
    super.dispose();
  }

  Future<void> _bootstrap() async {
    final limits = await SettingsServiceV2.fetchLimits();
    if (limits != null) _perPage = limits.postsPerPage;
    await _loadFirst();
  }

  Future<void> _loadFirst() async {
    setState(() {
      _loading = true;
      _error = null;
      _posts = [];
      _offset = 0;
      _hasMore = true;
    });

    final posts = await SocialService.fetchPosts(
      limit: _perPage,
      offset: 0,
      userId: widget.userId,
    );

    if (!mounted) return;
    setState(() {
      _posts = posts;
      _offset = posts.length;
      _hasMore = posts.length >= _perPage;
      _loading = false;
    });

    TrackingManager.trackScreen('SocialFeedScreen');
  }

  Future<void> _loadMore() async {
    if (_loadingMore || !_hasMore || _loading) return;

    setState(() => _loadingMore = true);

    final posts = await SocialService.fetchPosts(
      limit: _perPage,
      offset: _offset,
      userId: widget.userId,
    );

    if (!mounted) return;
    setState(() {
      _posts.addAll(posts);
      _offset += posts.length;
      _hasMore = posts.length >= _perPage;
      _loadingMore = false;
    });
  }

  void _onScroll() {
    if (!_scrollCtrl.hasClients) return;
    final threshold = _scrollCtrl.position.maxScrollExtent - 400;
    if (_scrollCtrl.position.pixels >= threshold) _loadMore();
  }

  Future<void> _refreshPost(int postId) async {
    final updated = await SocialService.fetchPost(postId);
    if (updated == null || !mounted) return;
    setState(() {
      final idx = _posts.indexWhere((p) => p.id == postId);
      if (idx != -1) _posts[idx] = updated;
    });
  }

  Future<void> _openDetails(PostModel post) async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => PostDetailsScreen(postId: post.id),
      ),
    );
    _loadFirst();
  }

  void _openCreate() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => CreatePostSheet(onCreated: _loadFirst),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: AppBar(
        title: Text(widget.title ?? '📱 المنشورات'),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
      ),
      floatingActionButton: widget.userId == null
          ? FloatingActionButton.extended(
              onPressed: _openCreate,
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
              icon: const Icon(Icons.edit_rounded),
              label: const Text('منشور جديد'),
            )
          : null,
      body: SafeArea(
        child: _loading
            ? _buildSkeletons()
            : _error != null
                ? AppError(message: _error!, onRetry: _loadFirst)
                : RefreshIndicator(
                    color: AppColors.primary,
                    onRefresh: _loadFirst,
                    child: _posts.isEmpty ? _buildEmpty() : _buildList(),
                  ),
      ),
    );
  }

  Widget _buildSkeletons() {
    return ListView.builder(
      padding: const EdgeInsets.all(12),
      itemCount: 4,
      itemBuilder: (_, i) => PostSkeleton(withMedia: i.isEven),
    );
  }

  Widget _buildEmpty() {
    return ListView(
      children: const [
        SizedBox(height: 120),
        AppEmpty(
          message: '📭 لا توجد منشورات بعد\nكن أول من ينشر!',
          icon: Icons.article_outlined,
        ),
      ],
    );
  }

  Widget _buildList() {
    return ListView.builder(
      controller: _scrollCtrl,
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(12),
      itemCount: _posts.length + (_hasMore ? 1 : 0),
      itemBuilder: (_, i) {
        if (i >= _posts.length) return _buildLoaderTile();
        final p = _posts[i];
        return PostCard(
          post: p,
          onTap: () => _openDetails(p),
          onComment: () => _openDetails(p),
          onReactionChanged: () => _refreshPost(p.id),
        );
      },
    );
  }

  Widget _buildLoaderTile() {
    if (!_loadingMore) return const SizedBox(height: 20);
    return const Padding(
      padding: EdgeInsets.symmetric(vertical: 20),
      child: Center(
        child: SizedBox(
          width: 26,
          height: 26,
          child: CircularProgressIndicator(strokeWidth: 2.5),
        ),
      ),
    );
  }
}