import 'package:flutter/material.dart';
import '../models/post_model.dart';
import '../services/social_service.dart';
import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';
import '../widgets/common/app_error.dart';
import '../widgets/common/app_loader.dart';
import '../widgets/social/comment_section.dart';
import '../widgets/social/post_card.dart';
import '../core/localized_text.dart';

import 'package:test_flutter/widgets/common/safe_row.dart';
class PostDetailsScreen extends StatefulWidget {
  final int postId;

  const PostDetailsScreen({super.key, required this.postId});

  @override
  State<PostDetailsScreen> createState() => _PostDetailsScreenState();
}

class _PostDetailsScreenState extends State<PostDetailsScreen> {
  PostModel? _post;
  bool _loading = true;
  String? _error;
  int _commentsCount = 0;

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

    final post = await SocialService.fetchPost(widget.postId);

    if (!mounted) return;
    setState(() {
      _post = post;
      _commentsCount = post?.commentsCount ?? 0;
      _loading = false;
      if (post == null) _error = 'تعذّر تحميل المنشور';
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        title: const LText('📝 المنشور'),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
      ),
      body: SafeArea(
        child: _loading
            ? const AppLoader()
            : _error != null
                ? AppError(message: _error!, onRetry: _load)
                : _buildContent(),
      ),
    );
  }

  Widget _buildContent() {
    final post = _post!;

    return Column(
      children: [
        // Post
        Expanded(
          flex: 1,
          child: SingleChildScrollView(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: PostCard(
                post: post,
                onTap: () {},
                onComment: () {},
                onReactionChanged: _load,
              ),
            ),
          ),
        ),

        // Comments
        Expanded(
          flex: 2,
          child: Container(
            decoration: const BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
              boxShadow: [
                BoxShadow(
                  color: Colors.black12,
                  blurRadius: 12,
                  offset: Offset(0, -2),
                ),
              ],
            ),
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.all(12),
                  child: SafeRow(
                    children: [
                      const Icon(Icons.chat_bubble_rounded,
                          color: AppColors.primary, size: 20),
                      const SizedBox(width: 8),
                      Text('التعليقات ($_commentsCount)',
                          style: AppTextStyles.h3.copyWith(fontSize: 15)),
                    ],
                  ),
                ),
                const Divider(height: 1),
                Expanded(
                  child: CommentSection(
                    postId: post.id,
                    onCountChanged: (n) => setState(() => _commentsCount = n),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}