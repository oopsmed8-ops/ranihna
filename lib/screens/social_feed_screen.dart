import 'package:flutter/material.dart';
import '../core/app_strings.dart';
import '../core/app_locale.dart';
import 'package:flutter/services.dart';
import '../core/tracking_manager.dart';
import '../models/post_model.dart';
import '../services/settings_service_v2.dart';
import '../services/social_service.dart';
import '../theme/app_colors.dart';
import '../theme/app_radius.dart';
import '../widgets/common/app_empty.dart';
import '../widgets/social/create_post_sheet.dart';
import '../widgets/social/post_card.dart';
import '../widgets/social/post_skeleton.dart';
import '../widgets/social/trending_hashtags_bar.dart';
import '../widgets/social/social_search_sheet.dart';
import 'post_details_screen.dart';
import 'hashtag_posts_screen.dart';

class SocialFeedScreen extends StatefulWidget {
  final int? userId;
  final String? title;

  const SocialFeedScreen({super.key, this.userId, this.title});

  @override
  State<SocialFeedScreen> createState() => _SocialFeedScreenState();
}

class _SocialFeedScreenState extends State<SocialFeedScreen>
    with SingleTickerProviderStateMixin {
  // ═══════════════════════════════════════════════════════════════
  late TabController _tabCtrl;

  List<_FeedTab> get _tabs => [
    _FeedTab(
      key: 'all',
      label: AppStrings.t('الرئيسية', 'Home', 'Accueil'),
      icon: Icons.home_rounded,
    ),
    _FeedTab(
      key: 'following',
      label: AppStrings.t('أتابع', 'Following', 'Abonnements'),
      icon: Icons.people_rounded,
    ),
    _FeedTab(
      key: 'trending',
      label: AppStrings.t('الرائج', 'Trending', 'Tendances'),
      icon: Icons.trending_up_rounded,
    ),
    _FeedTab(
      key: 'bookmarks',
      label: AppStrings.t('المحفوظات', 'Saved', 'Enregistrés'),
      icon: Icons.bookmark_rounded,
    ),
  ];

  final Map<String, List<PostModel>> _postsByTab = {};
  final Map<String, bool> _loadingByTab = {};
  final Map<String, bool> _loadingMoreByTab = {};
  final Map<String, bool> _hasMoreByTab = {};
  final Map<String, int> _offsetByTab = {};
  final Map<String, ScrollController> _scrollCtrls = {};

  int _perPage = 10;
  bool _initialLoad = true;
  bool _isOwnProfile = false;

  @override
  void initState() {
    super.initState();

    _isOwnProfile = widget.userId == null;

    final tabCount = _isOwnProfile ? _tabs.length : 1;
    _tabCtrl = TabController(length: tabCount, vsync: this);
    _tabCtrl.addListener(_onTabChanged);

    _bootstrap();
  }

  @override
  void dispose() {
    _tabCtrl.removeListener(_onTabChanged);
    _tabCtrl.dispose();
    for (final c in _scrollCtrls.values) {
      c.dispose();
    }
    super.dispose();
  }

  void _onTabChanged() {
    if (_tabCtrl.indexIsChanging) return;
    final tab = _tabs[_tabCtrl.index];
    if (!_postsByTab.containsKey(tab.key)) {
      _loadTab(tab.key);
    }
  }

  // ============================================================
  // Bootstrap
  // ============================================================
  Future<void> _bootstrap() async {
    final limits = await SettingsServiceV2.fetchLimits();
    if (limits != null) _perPage = limits.postsPerPage;

    if (mounted) {
      setState(() => _initialLoad = false);
    }

    await _loadTab(_tabs.first.key);
  }

  ScrollController _getScrollCtrl(String key) {
    return _scrollCtrls.putIfAbsent(key, () {
      final ctrl = ScrollController();
      ctrl.addListener(() => _onScroll(key));
      return ctrl;
    });
  }

  void _onScroll(String key) {
    final ctrl = _scrollCtrls[key];
    if (ctrl == null || !ctrl.hasClients) return;

    final threshold = ctrl.position.maxScrollExtent - 500;
    if (ctrl.position.pixels >= threshold) {
      _loadMore(key);
    }
  }

  // ============================================================
  // Load
  // ============================================================
  Future<void> _loadTab(String key) async {
    setState(() {
      _loadingByTab[key] = true;
      _postsByTab[key] = [];
      _offsetByTab[key] = 0;
      _hasMoreByTab[key] = true;
    });

    List<PostModel> posts = [];

    if (key == 'bookmarks') {
      posts = await SocialService.fetchBookmarks(limit: _perPage, offset: 0);
    } else {
      posts = await SocialService.fetchPosts(
        limit: _perPage,
        offset: 0,
        userId: widget.userId,
        feedType: key,
      );
    }

    if (!mounted) return;

    setState(() {
      _postsByTab[key] = posts;
      _offsetByTab[key] = posts.length;
      _hasMoreByTab[key] = posts.length >= _perPage;
      _loadingByTab[key] = false;
    });

    if (key == 'all' && _isOwnProfile) {
      TrackingManager.trackScreen('SocialFeedScreen');
    }
  }

  Future<void> _loadMore(String key) async {
    if (_loadingMoreByTab[key] == true) return;
    if (_hasMoreByTab[key] != true) return;
    if (_loadingByTab[key] == true) return;

    setState(() => _loadingMoreByTab[key] = true);

    final offset = _offsetByTab[key] ?? 0;

    List<PostModel> posts = [];
    if (key == 'bookmarks') {
      posts = await SocialService.fetchBookmarks(
        limit: _perPage,
        offset: offset,
      );
    } else {
      posts = await SocialService.fetchPosts(
        limit: _perPage,
        offset: offset,
        userId: widget.userId,
        feedType: key,
      );
    }

    if (!mounted) return;

    setState(() {
      final existing = _postsByTab[key] ?? [];
      final existingIds = existing.map((p) => p.id).toSet();
      final newItems = posts.where((p) => !existingIds.contains(p.id)).toList();

      _postsByTab[key] = [...existing, ...newItems];
      _offsetByTab[key] = offset + posts.length;
      _hasMoreByTab[key] = posts.length >= _perPage;
      _loadingMoreByTab[key] = false;
    });
  }

  Future<void> _refresh(String key) async {
    await _loadTab(key);
  }

  // ============================================================
  // Post Actions
  // ============================================================
  Future<void> _refreshPost(int postId) async {
    final updated = await SocialService.fetchPost(postId);
    if (updated == null || !mounted) return;

    setState(() {
      for (final key in _postsByTab.keys) {
        final list = _postsByTab[key];
        if (list == null) continue;
        final i = list.indexWhere((p) => p.id == postId);
        if (i != -1) list[i] = updated;
      }
    });
  }

  Future<void> _openDetails(PostModel post) async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => PostDetailsScreen(postId: post.id)),
    );
    _refresh(_tabs[_tabCtrl.index].key);
  }

  void _openCreate() {
    HapticFeedback.mediumImpact();
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) =>
          CreatePostSheet(onCreated: () => _refresh(_tabs[_tabCtrl.index].key)),
    );
  }

  void _openSearch() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const SocialSearchSheet(),
    );
  }

  void _openHashtag(String tag) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => HashtagPostsScreen(tag: tag)),
    );
  }

  // ============================================================
  // Build
  // ============================================================
  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    return Directionality(
      textDirection: AppLocaleController.instance.direction,
      child: Scaffold(
        backgroundColor: cs.surface,
        appBar: _buildAppBar(context, cs),
        body: SafeArea(
          child: _initialLoad
              ? _buildSkeletons()
              : Column(
                  children: [
                    if (_isOwnProfile) ...[
                      TrendingHashtagsBar(onTap: _openHashtag),
                      _buildCreatePrompt(context, cs),
                    ],
                    Expanded(
                      child: TabBarView(
                        controller: _tabCtrl,
                        children: _isOwnProfile
                            ? _tabs.map((t) => _buildTabView(t)).toList()
                            : [_buildTabView(_tabs.first)],
                      ),
                    ),
                  ],
                ),
        ),
      ),
    );
  }

  // ============================================================
  // Create Prompt
  // ============================================================
  Widget _buildCreatePrompt(BuildContext context, ColorScheme cs) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
      child: Material(
        color: cs.surface,
        borderRadius: BorderRadius.circular(18),
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: _openCreate,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: cs.outlineVariant.withValues(alpha: .5),
              ),
            ),
            child: Row(
              children: [
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: cs.primary.withValues(alpha: .12),
                    shape: BoxShape.circle,
                  ),
                  alignment: Alignment.center,
                  child: Icon(Icons.edit_rounded, color: cs.primary, size: 18),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    AppStrings.t(
                      'بماذا تفكر اليوم؟',
                      'What\'s on your mind?',
                      'À quoi pensez-vous ?',
                    ),
                    style: TextStyle(
                      color: cs.onSurfaceVariant,
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                _quickMediaIcon(context, Icons.image_outlined, cs.primary),
                const SizedBox(width: 6),
                _quickMediaIcon(context, Icons.videocam_outlined, cs.error),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _quickMediaIcon(BuildContext context, IconData icon, Color color) {
    final cs = Theme.of(context).colorScheme;
    return Container(
      width: 32,
      height: 32,
      decoration: BoxDecoration(
        color: color.withValues(alpha: .10),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: color.withValues(alpha: .2)),
      ),
      child: Icon(icon, color: color, size: 17),
    );
  }

  // ============================================================
  // AppBar
  // ============================================================
  PreferredSizeWidget _buildAppBar(BuildContext context, ColorScheme cs) {
    return AppBar(
      title: Text(
        widget.title ?? AppStrings.t('المنشورات', 'Posts', 'Publications'),
        style: TextStyle(fontWeight: FontWeight.w900, color: cs.onSurface),
      ),
      backgroundColor: cs.surface,
      foregroundColor: cs.onSurface,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      iconTheme: IconThemeData(color: cs.onSurface),
      actions: [
        if (_isOwnProfile)
          Padding(
            padding: const EdgeInsetsDirectional.only(end: 2),
            child: TextButton.icon(
              onPressed: _openCreate,
              style: TextButton.styleFrom(
                foregroundColor: cs.primary,
                padding: const EdgeInsets.symmetric(horizontal: 10),
              ),
              icon: const Icon(Icons.add_rounded, size: 19),
              label: Text(
                AppStrings.t('نشر', 'Post', 'Publier'),
                style: const TextStyle(
                  fontWeight: FontWeight.w900,
                  fontSize: 12.5,
                ),
              ),
            ),
          ),
        IconButton(
          icon: const Icon(Icons.search_rounded),
          tooltip: AppStrings.t('بحث', 'Search', 'Rechercher'),
          onPressed: _openSearch,
        ),
      ],
      bottom: _isOwnProfile
          ? PreferredSize(
              preferredSize: const Size.fromHeight(52),
              child: Column(
                children: [
                  Container(
                    height: 1,
                    color: cs.outlineVariant.withValues(alpha: .4),
                  ),
                  Container(
                    color: cs.surface,
                    child: TabBar(
                      controller: _tabCtrl,
                      isScrollable: true,
                      tabAlignment: TabAlignment.start,
                      labelColor: cs.primary,
                      unselectedLabelColor: cs.onSurfaceVariant,
                      indicatorColor: cs.primary,
                      indicatorWeight: 3,
                      indicatorSize: TabBarIndicatorSize.tab,
                      dividerColor: Colors.transparent,
                      labelStyle: const TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 13,
                      ),
                      unselectedLabelStyle: const TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 13,
                      ),
                      tabs: _tabs.map((t) => _buildTab(context, t)).toList(),
                    ),
                  ),
                ],
              ),
            )
          : null,
    );
  }

  Widget _buildTab(BuildContext context, _FeedTab tab) {
    final cs = Theme.of(context).colorScheme;
    return Tab(
      height: 48,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(tab.icon, size: 16),
            const SizedBox(width: 6),
            Flexible(child: Text(tab.label, maxLines: 1, overflow: TextOverflow.ellipsis,)),
          ],
        ),
      ),
    );
  }

  // ============================================================
  // Tab View
  // ============================================================
  Widget _buildTabView(_FeedTab tab) {
    final isLoading = _loadingByTab[tab.key] ?? false;
    final posts = _postsByTab[tab.key] ?? [];
    final hasMore = _hasMoreByTab[tab.key] ?? false;
    final loadingMore = _loadingMoreByTab[tab.key] ?? false;

    if (isLoading && posts.isEmpty) {
      return _buildSkeletons();
    }

    if (posts.isEmpty) {
      return RefreshIndicator(
        onRefresh: () => _refresh(tab.key),
        child: _buildEmpty(tab),
      );
    }

    return RefreshIndicator(
      onRefresh: () => _refresh(tab.key),
      child: ListView.builder(
        controller: _getScrollCtrl(tab.key),
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(12, 12, 12, 112),
        itemCount: posts.length + (hasMore ? 1 : 0),
        itemBuilder: (_, i) {
          if (i >= posts.length) return _buildLoaderTile(loadingMore);
          final p = posts[i];
          return PostCard(
            post: p,
            onTap: () => _openDetails(p),
            onComment: () => _openDetails(p),
            onReactionChanged: () => _refreshPost(p.id),
          );
        },
      ),
    );
  }

  Widget _buildLoaderTile(bool loadingMore) {
    if (!loadingMore) {
      return const SizedBox(height: 40);
    }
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

  // ============================================================
  // Skeletons
  // ============================================================
  Widget _buildSkeletons() {
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 112),
      itemCount: 4,
      itemBuilder: (_, i) => PostSkeleton(withMedia: i.isEven),
    );
  }

  // ============================================================
  // Empty States
  // ============================================================
  Widget _buildEmpty(_FeedTab tab) {
    String message;
    IconData icon;

    switch (tab.key) {
      case 'following':
        message = AppStrings.t(
          'لا توجد منشورات من متابَعيك\nابدأ بمتابعة أشخاص لترى منشوراتهم هنا',
          'No posts from people you follow\nStart following to see their posts',
          'Aucune publication des comptes suivis\nCommencez à suivre pour voir leurs publications',
        );
        icon = Icons.people_outline_rounded;
        break;
      case 'trending':
        message = AppStrings.t(
          'لا توجد منشورات رائجة بعد\nتفاعل مع المنشورات لتظهر هنا',
          'No trending posts yet\nInteract with posts to see them here',
          'Aucune publication tendance\nInteragissez pour les voir ici',
        );
        icon = Icons.trending_up_rounded;
        break;
      case 'bookmarks':
        message = AppStrings.t(
          'لم تحفظ أي منشور بعد\nاضغط على أيقونة الحفظ في أي منشور',
          'You haven\'t saved any post yet\nTap the save icon on any post',
          'Vous n\'avez pas encore enregistré de publication',
        );
        icon = Icons.bookmark_border_rounded;
        break;
      default:
        message = AppStrings.t(
          'لا توجد منشورات بعد\nكن أول من ينشر!',
          'No posts yet\nBe the first to post!',
          'Aucune publication pour le moment\nSoyez le premier !',
        );
        icon = Icons.article_outlined;
    }

    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      children: [
        const SizedBox(height: 80),
        AppEmpty(message: message, icon: icon),
      ],
    );
  }
}

// ═══════════════════════════════════════════════════════════════
// Tab Model
// ═══════════════════════════════════════════════════════════════
class _FeedTab {
  final String key;
  final String label;
  final IconData icon;

  const _FeedTab({required this.key, required this.label, required this.icon});
}
