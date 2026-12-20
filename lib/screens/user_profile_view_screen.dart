import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../core/api_client.dart';
import '../core/constants.dart';
import '../core/session_manager.dart';
import '../core/tracking_manager.dart';
import '../models/conversation_model.dart';
import '../models/post_model.dart';
import '../services/chat_service.dart';
import '../services/social_service.dart';
import '../theme/app_colors.dart';
import '../theme/app_radius.dart';
import '../theme/app_shadows.dart';
import '../theme/app_text_styles.dart';
import '../widgets/common/app_empty.dart';
import '../widgets/common/app_error.dart';
import '../widgets/common/app_loader.dart';
import '../widgets/social/post_card.dart';
import '../widgets/social/user_list_tile.dart';
import 'chat_screen.dart';
import 'followers_screen.dart';
import 'following_screen.dart';
import 'post_details_screen.dart';
import '../core/localized_text.dart';

class UserProfileViewScreen extends StatefulWidget {
  final int userId;

  const UserProfileViewScreen({super.key, required this.userId});

  @override
  State<UserProfileViewScreen> createState() =>
      _UserProfileViewScreenState();
}

class _UserProfileViewScreenState extends State<UserProfileViewScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabCtrl;

  Map<String, dynamic>? _profile;
  List<PostModel> _posts = [];
  Map<String, dynamic> _stats = {};

  // ✅ متابعة
  bool _isFollowing = false;
  bool _loadingFollow = false;
  int _followersCount = 0;
  int _followingCount = 0;

  bool _loading = true;
  bool _startingChat = false;
  String? _error;
  bool _isMe = false;

  @override
  void initState() {
    super.initState();
    _tabCtrl = TabController(length: 2, vsync: this);
    _load();
  }

  @override
  void dispose() {
    _tabCtrl.dispose();
    super.dispose();
  }

  // ═══════════════ Load ═══════════════
  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    final me = await SessionManager.getUser();
    final isMe = me != null && me['id'] == widget.userId;

    final results = await Future.wait([
      ApiClient.get(
        AppConstants.full('/api/profile/${widget.userId}'),
      ),
      SocialService.fetchPosts(userId: widget.userId),
      SocialService.fetchStats(userId: widget.userId),
      SocialService.fetchFollowStats(widget.userId),
      isMe
          ? Future.value(<String, dynamic>{'is_following': false})
          : SocialService.isFollowing(widget.userId)
              .then((v) => {'is_following': v}),
    ]);

    if (!mounted) return;

    final profileRes = results[0] as Map<String, dynamic>;
    final posts = results[1] as List<PostModel>;
    final stats = results[2] as Map<String, dynamic>;
    final followStats = results[3] as Map<String, int>;
    final followingRes = results[4] as Map<String, dynamic>;

    if (profileRes['success'] != true) {
      setState(() {
        _loading = false;
        _error = 'تعذّر تحميل الملف';
      });
      return;
    }

    setState(() {
      _isMe = isMe;
      _profile = Map<String, dynamic>.from(profileRes['profile'] as Map);
      _posts = posts;
      _stats = stats;
      _followersCount = followStats['followers'] ?? 0;
      _followingCount = followStats['following'] ?? 0;
      _isFollowing = followingRes['is_following'] == true;
      _loading = false;
    });

    TrackingManager.trackScreen('UserProfileViewScreen');
  }

  Future<void> _refreshPost(int postId) async {
    final updated = await SocialService.fetchPost(postId);
    if (updated == null || !mounted) return;
    setState(() {
      final idx = _posts.indexWhere((p) => p.id == postId);
      if (idx != -1) _posts[idx] = updated;
    });
  }

  // ═══════════════ Actions ═══════════════
  Future<void> _toggleFollow() async {
    if (_loadingFollow || _isMe) return;
    setState(() => _loadingFollow = true);

    final res = await SocialService.toggleFollow(widget.userId);

    if (!mounted) return;
    setState(() => _loadingFollow = false);

    if (res['success'] == true) {
      final following = res['following'] == true;
      setState(() {
        _isFollowing = following;
        _followersCount += following ? 1 : -1;
        if (_followersCount < 0) _followersCount = 0;
      });
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(res['message']?.toString() ?? 'فشل'),
          behavior: SnackBarBehavior.floating,
          backgroundColor: AppColors.error,
        ),
      );
    }
  }

  Future<void> _startChat() async {
    if (_startingChat) return;
    setState(() => _startingChat = true);

    final convId = await ChatService.startConversation(widget.userId);

    if (!mounted) return;
    setState(() => _startingChat = false);

    if (convId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: LText('❌ فشل فتح المحادثة')),
      );
      return;
    }

    final p = _profile!;
    final other = ConversationUser(
      id: p['id'] ?? 0,
      name: p['name'] ?? '',
      avatarUrl: p['avatar_url'] ?? '',
      isVerified: p['is_verified'] == 1 || p['is_verified'] == true,
    );

    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ChatScreen(
          conversationId: convId,
          otherUser: other,
        ),
      ),
    );
  }

  void _openFollowers() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => FollowersScreen(
          userId: widget.userId,
          userName: _profile?['name']?.toString(),
        ),
      ),
    ).then((_) => _reloadFollowStats());
  }

  void _openFollowing() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => FollowingScreen(
          userId: widget.userId,
          userName: _profile?['name']?.toString(),
        ),
      ),
    ).then((_) => _reloadFollowStats());
  }

  Future<void> _reloadFollowStats() async {
    final stats = await SocialService.fetchFollowStats(widget.userId);
    if (!mounted) return;
    setState(() {
      _followersCount = stats['followers'] ?? 0;
      _followingCount = stats['following'] ?? 0;
    });
  }

  // ═══════════════ Build ═══════════════
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: _loading
          ? const Scaffold(body: AppLoader())
          : _error != null
              ? Scaffold(
                  appBar: AppBar(
                    title: const LText('👤 الملف'),
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                  ),
                  body: AppError(message: _error!, onRetry: _load),
                )
              : _buildContent(),
    );
  }

  Widget _buildContent() {
    final p = _profile!;
    final name = p['name']?.toString() ?? 'مستخدم';
    final avatar = p['avatar_url']?.toString() ?? '';
    final isVerified = p['is_verified'] == 1 || p['is_verified'] == true;
    final profession = p['profession']?.toString() ?? '';

    return NestedScrollView(
      headerSliverBuilder: (_, __) => [
        SliverAppBar(
          pinned: true,
          expandedHeight: 280,
          backgroundColor: AppColors.primary,
          foregroundColor: Colors.white,
          actions: [
            if (!_isMe)
              IconButton(
                tooltip: 'دردشة',
                icon: _startingChat
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          color: Colors.white,
                          strokeWidth: 2,
                        ),
                      )
                    : const Icon(Icons.chat_bubble_rounded),
                onPressed: _startingChat ? null : _startChat,
              ),
          ],
          flexibleSpace: FlexibleSpaceBar(
            background: _header(name, avatar, isVerified, profession),
          ),
        ),
        SliverToBoxAdapter(
          child: Column(
            children: [
              // Info + Stats + Action
              Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    _statsRow(),
                    const SizedBox(height: 12),
                    _metaInfo(p),
                    const SizedBox(height: 12),
                    _actionButton(),
                  ],
                ),
              ),

              // Tabs
              Container(
                color: AppColors.surface,
                child: TabBar(
                  controller: _tabCtrl,
                  labelColor: AppColors.primary,
                  unselectedLabelColor: AppColors.textSecondary,
                  indicatorColor: AppColors.primary,
                  indicatorWeight: 2.5,
                  labelStyle: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 13,
                  ),
                  tabs: [
                    Tab(text: '📱 المنشورات (${_posts.length})'),
                    const Tab(text: '📸 الوسائط'),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
      body: TabBarView(
        controller: _tabCtrl,
        children: [
          _postsTab(),
          _mediaTab(),
        ],
      ),
    );
  }

  // ═══════════════ Header ═══════════════
  Widget _header(
      String name, String avatar, bool isVerified, String profession) {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF1E88E5), Color(0xFF0D47A1)],
        ),
      ),
      child: SafeArea(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const SizedBox(height: 40),
            Stack(
              children: [
                CircleAvatar(
                  radius: 52,
                  backgroundColor: Colors.white.withValues(alpha: 0.25),
                  backgroundImage: avatar.isNotEmpty
                      ? CachedNetworkImageProvider(avatar)
                      : null,
                  child: avatar.isEmpty
                      ? Text(
                          name.isNotEmpty ? name[0].toUpperCase() : '?',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 42,
                            fontWeight: FontWeight.bold,
                          ),
                        )
                      : null,
                ),
                if (isVerified)
                  Positioned(
                    bottom: 0,
                    right: 0,
                    child: Container(
                      padding: const EdgeInsets.all(4),
                      decoration: const BoxDecoration(
                        color: Colors.white,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.verified_rounded,
                          color: Color(0xFF1E88E5), size: 18),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Text(
                name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            if (profession.isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(profession,
                  style: const TextStyle(
                      color: Colors.white70, fontSize: 13)),
            ],
          ],
        ),
      ),
    );
  }

  // ═══════════════ Stats Row (Followers/Following/Posts) ═══════════════
  Widget _statsRow() {
    return Row(
      children: [
        _statBox(
          icon: Icons.article_rounded,
          color: AppColors.primary,
          value: '${_posts.length}',
          label: 'منشور',
          onTap: null,
        ),
        const SizedBox(width: 8),
        _statBox(
          icon: Icons.people_alt_rounded,
          color: AppColors.info,
          value: '$_followersCount',
          label: 'متابع',
          onTap: _openFollowers,
        ),
        const SizedBox(width: 8),
        _statBox(
          icon: Icons.person_add_alt_1_rounded,
          color: AppColors.success,
          value: '$_followingCount',
          label: 'يتابع',
          onTap: _openFollowing,
        ),
      ],
    );
  }

  Widget _statBox({
    required IconData icon,
    required Color color,
    required String value,
    required String label,
    VoidCallback? onTap,
  }) {
    return Expanded(
      child: Material(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        child: InkWell(
          borderRadius: BorderRadius.circular(AppRadius.lg),
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(AppRadius.lg),
              border: Border.all(color: color.withValues(alpha: 0.15)),
              boxShadow: AppShadows.soft,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, color: color, size: 20),
                const SizedBox(height: 6),
                Text(value,
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: color,
                    )),
                const SizedBox(height: 2),
                Text(label,
                    style: AppTextStyles.caption.copyWith(fontSize: 11)),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ═══════════════ Meta Info ═══════════════
  Widget _metaInfo(Map<String, dynamic> p) {
    final workplace = p['workplace']?.toString() ?? '';
    final locationName = p['location_name']?.toString() ?? '';
    final bio = p['bio']?.toString() ?? '';
    final phone = p['phone']?.toString() ?? '';

    final hasMeta = workplace.isNotEmpty ||
        locationName.isNotEmpty ||
        bio.isNotEmpty ||
        (_isMe && phone.isNotEmpty);

    if (!hasMeta) return const SizedBox.shrink();

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        boxShadow: AppShadows.soft,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (bio.isNotEmpty) ...[
            LText('📝 نبذة', style: AppTextStyles.title.copyWith(fontSize: 13)),
            const SizedBox(height: 6),
            Text(bio, style: AppTextStyles.body),
            const SizedBox(height: 12),
          ],
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              if (workplace.isNotEmpty)
                _chip(Icons.work_outline_rounded, workplace, AppColors.primary),
              if (locationName.isNotEmpty)
                _chip(Icons.location_on_outlined, locationName,
                    AppColors.flexy),
              if (_isMe && phone.isNotEmpty)
                _chip(Icons.phone_outlined, phone, AppColors.success),
            ],
          ),
        ],
      ),
    );
  }

  Widget _chip(IconData icon, String text, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: color.withValues(alpha: 0.25)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: color),
          const SizedBox(width: 5),
          Flexible(child: Text(text, maxLines: 1, overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 12,
                color: color,
                fontWeight: FontWeight.w600,
              ))),
        ],
      ),
    );
  }

  // ═══════════════ Action Button ═══════════════
  Widget _actionButton() {
    if (_isMe) {
      return SizedBox(
        width: double.infinity,
        height: 46,
        child: OutlinedButton.icon(
          onPressed: () => Navigator.pop(context),
          icon: const Icon(Icons.edit_rounded, size: 18),
          label: const LText('هذا ملفك الشخصي',
              style: TextStyle(fontWeight: FontWeight.w700)),
          style: OutlinedButton.styleFrom(
            foregroundColor: AppColors.primary,
            side: const BorderSide(color: AppColors.primary, width: 1.5),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppRadius.md),
            ),
          ),
        ),
      );
    }

    return Row(
      children: [
        // زر المتابعة
        Expanded(
          flex: 1,
          child: SizedBox(
            height: 46,
            child: ElevatedButton.icon(
              onPressed: _loadingFollow ? null : _toggleFollow,
              icon: _loadingFollow
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                        color: Colors.white,
                        strokeWidth: 2,
                      ),
                    )
                  : Icon(
                      _isFollowing
                          ? Icons.person_remove_alt_1_rounded
                          : Icons.person_add_alt_1_rounded,
                      size: 18,
                    ),
              label: Text(
                _isFollowing ? 'إلغاء المتابعة' : 'متابعة',
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor:
                    _isFollowing ? AppColors.textSecondary : AppColors.primary,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppRadius.md),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(width: 10),
        // زر الدردشة
        Expanded(
          flex: 1,
          child: SizedBox(
            height: 46,
            child: OutlinedButton.icon(
              onPressed: _startingChat ? null : _startChat,
              icon: _startingChat
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.chat_bubble_rounded, size: 18),
              label: const LText('دردشة',
                  style: TextStyle(fontWeight: FontWeight.w700)),
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.primary,
                side: const BorderSide(color: AppColors.primary, width: 1.5),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppRadius.md),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  // ═══════════════ Posts Tab ═══════════════
  Widget _postsTab() {
    if (_posts.isEmpty) {
      return ListView(
        children: const [
          SizedBox(height: 80),
          AppEmpty(
            message: '📭 لا توجد منشورات',
            icon: Icons.article_outlined,
          ),
        ],
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(12),
      itemCount: _posts.length,
      itemBuilder: (_, i) {
        final p = _posts[i];
        return PostCard(
          post: p,
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => PostDetailsScreen(postId: p.id),
            ),
          ).then((_) => _load()),
          onComment: () {},
          onReactionChanged: () => _refreshPost(p.id),
        );
      },
    );
  }

  // ═══════════════ Media Tab ═══════════════
  Widget _mediaTab() {
    final allMedia = <Map<String, dynamic>>[];
    for (final post in _posts) {
      for (final m in post.media) {
        allMedia.add({
          'url': m.fileUrl,
          'type': m.mediaType,
        });
      }
    }

    if (allMedia.isEmpty) {
      return ListView(
        children: const [
          SizedBox(height: 80),
          AppEmpty(
            message: '📸 لا توجد وسائط',
            icon: Icons.photo_library_outlined,
          ),
        ],
      );
    }

    return GridView.builder(
      padding: const EdgeInsets.all(8),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 3,
        crossAxisSpacing: 4,
        mainAxisSpacing: 4,
      ),
      itemCount: allMedia.length,
      itemBuilder: (_, i) {
        final m = allMedia[i];
        return ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: m['type'] == 'image'
              ? CachedNetworkImage(
                  imageUrl: m['url'],
                  fit: BoxFit.cover,
                  placeholder: (_, __) =>
                      Container(color: AppColors.surfaceAlt),
                  errorWidget: (_, __, ___) => Container(
                    color: AppColors.surfaceAlt,
                    child: const Icon(Icons.image_not_supported),
                  ),
                )
              : Container(
                  color: Colors.black87,
                  alignment: Alignment.center,
                  child: Icon(
                    m['type'] == 'video'
                        ? Icons.play_circle_fill_rounded
                        : Icons.audiotrack_rounded,
                    color: Colors.white,
                    size: 32,
                  ),
                ),
        );
      },
    );
  }
}