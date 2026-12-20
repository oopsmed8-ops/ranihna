import 'package:flutter/material.dart';
import '../models/post_model.dart';
import '../services/social_service.dart';
import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';
import '../widgets/common/app_empty.dart';
import '../widgets/common/app_error.dart';
import '../widgets/common/app_loader.dart';
import '../widgets/social/post_card.dart';

class HashtagPostsScreen extends StatefulWidget {
  final String tag;

  const HashtagPostsScreen({super.key, required this.tag});

  @override
  State<HashtagPostsScreen> createState() => _HashtagPostsScreenState();
}

class _HashtagPostsScreenState extends State<HashtagPostsScreen> {
  List<PostModel> _posts = [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    final posts = await SocialService.fetchPostsByHashtag(widget.tag);

    if (!mounted) return;
    setState(() {
      _posts = posts;
      _loading = false;
      if (posts.isEmpty) _error = null;
    });
  }

  Future<void> _refreshPost(int id) async {
    final updated = await SocialService.fetchPost(id);
    if (updated == null || !mounted) return;
    setState(() {
      final i = _posts.indexWhere((p) => p.id == id);
      if (i != -1) _posts[i] = updated;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        title: Text('#${widget.tag}'),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
      ),
      body: SafeArea(
        child: _loading
            ? const AppLoader()
            : _error != null
                ? AppError(message: _error!, onRetry: _load)
                : _posts.isEmpty
                    ? _empty()
                    : RefreshIndicator(
                        color: AppColors.primary,
                        onRefresh: _load,
                        child: ListView.builder(
                          padding: const EdgeInsets.all(12),
                          itemCount: _posts.length,
                          itemBuilder: (_, i) => PostCard(
                            post: _posts[i],
                            onTap: () {},
                            onComment: () {},
                            onReactionChanged: () =>
                                _refreshPost(_posts[i].id),
                          ),
                        ),
                      ),
      ),
    );
  }

  Widget _empty() {
    return ListView(
      children: [
        const SizedBox(height: 100),
        AppEmpty(
          message: 'لا توجد منشورات بـ #${widget.tag}',
          icon: Icons.tag_rounded,
        ),
      ],
    );
  }
}