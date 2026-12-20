import 'dart:async';
import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../../services/chat_service.dart';
import '../../services/social_service.dart';
import '../../core/app_strings.dart';
import '../../core/app_locale.dart';
import '../../theme/app_radius.dart';
import '../../screens/hashtag_posts_screen.dart';
import '../../screens/chat_screen.dart';
import '../../screens/user_profile_view_screen.dart';

import 'package:test_flutter/widgets/common/safe_row.dart';
class SocialSearchSheet extends StatefulWidget {
  const SocialSearchSheet({super.key});

  static Future<void> show(BuildContext context) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const SocialSearchSheet(),
    );
  }

  @override
  State<SocialSearchSheet> createState() => _SocialSearchSheetState();
}

class _SocialSearchSheetState extends State<SocialSearchSheet>
    with SingleTickerProviderStateMixin {
  late TabController _tabCtrl;
  final _ctrl = TextEditingController();
  Timer? _debounce;

  List<Map<String, dynamic>> _trending = [];
  List<Map<String, dynamic>> _users = [];

  bool _loadingTrending = true;
  bool _searchingUsers = false;

  @override
  void initState() {
    super.initState();
    _tabCtrl = TabController(length: 2, vsync: this);
    _loadTrending();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _tabCtrl.dispose();
    _ctrl.dispose();
    super.dispose();
  }

  ColorScheme get _cs => Theme.of(context).colorScheme;
  bool get _isDark => Theme.of(context).brightness == Brightness.dark;

  Future<void> _loadTrending() async {
    final tags = await SocialService.fetchTrendingHashtags(limit: 30);
    if (!mounted) return;
    setState(() {
      _trending = tags;
      _loadingTrending = false;
    });
  }

  void _onChanged(String q) {
    _debounce?.cancel();
    if (q.trim().length < 2) {
      setState(() => _users = []);
      return;
    }
    _debounce = Timer(
      const Duration(milliseconds: 350),
      () => _searchUsers(q.trim()),
    );
  }

  Future<void> _searchUsers(String q) async {
    setState(() => _searchingUsers = true);
    final res = await ChatService.fetchUserSuggestions(q);
    if (!mounted) return;
    setState(() {
      _users = res;
      _searchingUsers = false;
    });
  }

  // ============================================================
  @override
  Widget build(BuildContext context) {
    final cs = _cs;

    return Container(
      padding: EdgeInsets.only(
        top: 12,
        bottom: MediaQuery.of(context).viewInsets.bottom + 12,
      ),
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.85,
      ),
      decoration: BoxDecoration(
        color: cs.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 44,
            height: 4,
            decoration: BoxDecoration(
              color: cs.outlineVariant,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(height: 16),

          // ═══ Search Field ═══
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Container(
              decoration: BoxDecoration(
                color: cs.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(AppRadius.md),
                border: Border.all(color: cs.outlineVariant),
              ),
              child: TextField(
                controller: _ctrl,
                autofocus: true,
                textDirection: AppLocaleController.instance.direction,
                onChanged: _onChanged,
                style: TextStyle(color: cs.onSurface),
                decoration: InputDecoration(
                  hintText: AppStrings.t(
                    'ابحث عن هاشتاق أو مستخدم...',
                    'Search for a hashtag or user...',
                    'Rechercher un hashtag ou un utilisateur...',
                  ),
                  hintStyle: TextStyle(
                    color: cs.onSurfaceVariant.withValues(alpha: .7),
                  ),
                  prefixIcon: Icon(
                    Icons.search_rounded,
                    size: 20,
                    color: cs.onSurfaceVariant,
                  ),
                  suffixIcon: _ctrl.text.isNotEmpty
                      ? IconButton(
                          icon: const Icon(Icons.close_rounded, size: 18),
                          onPressed: () {
                            _ctrl.clear();
                            _onChanged('');
                          },
                        )
                      : null,
                  border: InputBorder.none,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 14,
                  ),
                ),
              ),
            ),
          ),

          const SizedBox(height: 12),

          // ═══ Tabs ═══
          Container(
            margin: const EdgeInsets.symmetric(horizontal: 16),
            decoration: BoxDecoration(
              color: cs.surfaceContainerHighest,
              borderRadius: BorderRadius.circular(999),
            ),
            child: TabBar(
              controller: _tabCtrl,
              labelColor: cs.primary,
              unselectedLabelColor: cs.onSurfaceVariant,
              indicator: BoxDecoration(
                color: cs.surface,
                borderRadius: BorderRadius.circular(999),
              ),
              indicatorSize: TabBarIndicatorSize.tab,
              indicatorPadding: const EdgeInsets.all(3),
              dividerColor: Colors.transparent,
              labelStyle: const TextStyle(
                fontWeight: FontWeight.w800,
                fontSize: 13,
              ),
              tabs: [
                Tab(
                  child: SafeRow(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.tag_rounded, size: 16),
                      const SizedBox(width: 6),
                      Text(AppStrings.t('هاشتاقات', 'Hashtags', 'Hashtags')),
                    ],
                  ),
                ),
                Tab(
                  child: SafeRow(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.person_rounded, size: 16),
                      const SizedBox(width: 6),
                      Text(AppStrings.t('مستخدمون', 'Users', 'Utilisateurs')),
                    ],
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 12),

          Expanded(
            child: TabBarView(
              controller: _tabCtrl,
              children: [_buildTrendingTab(), _buildUsersTab()],
            ),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // Trending Tab
  // ============================================================
  Widget _buildTrendingTab() {
    final cs = _cs;

    if (_loadingTrending) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_trending.isEmpty) {
      return _emptyState(
        icon: Icons.tag_rounded,
        text: AppStrings.t(
          'لا توجد هاشتاقات شائعة',
          'No trending hashtags',
          'Aucun hashtag tendance',
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      itemCount: _trending.length,
      itemBuilder: (_, i) => _trendingTile(_trending[i]),
    );
  }

  Widget _trendingTile(Map<String, dynamic> t) {
    final cs = _cs;
    final tag = t['tag']?.toString() ?? '';
    final count = _toInt(t['post_count']);

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: cs.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: () {
            Navigator.pop(context);
            Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => HashtagPostsScreen(tag: tag)),
            );
          },
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            child: Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: cs.primary.withValues(alpha: .12),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(Icons.tag_rounded, color: cs.primary, size: 20),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        tag,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                          color: cs.onSurface,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        AppStrings.t(
                          '$count منشور',
                          '$count posts',
                          '$count publications',
                        ),
                        style: TextStyle(
                          fontSize: 11.5,
                          color: cs.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                Icon(
                  Icons.arrow_forward_ios_rounded,
                  size: 13,
                  color: cs.onSurfaceVariant.withValues(alpha: .6),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ============================================================
  // Users Tab
  // ============================================================
  Widget _buildUsersTab() {
    final cs = _cs;

    if (_ctrl.text.trim().isEmpty) {
      return _emptyState(
        icon: Icons.person_search_rounded,
        text: AppStrings.t(
          'اكتب حرفين على الأقل للبحث',
          'Type at least 2 characters',
          'Tapez au moins 2 caractères',
        ),
      );
    }

    if (_searchingUsers) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_users.isEmpty) {
      return _emptyState(
        icon: Icons.person_off_rounded,
        text: AppStrings.t('لا توجد نتائج', 'No results', 'Aucun résultat'),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.symmetric(horizontal: 8),
      itemCount: _users.length,
      itemBuilder: (_, i) => _userTile(_users[i]),
    );
  }

  Widget _userTile(Map<String, dynamic> u) {
    final cs = _cs;
    final id = _toInt(u['id']);
    final name = u['name']?.toString() ?? '';
    final avatar = u['avatar_url']?.toString() ?? '';
    final isVerified = u['is_verified'] == true || u['is_verified'] == 1;

    final displayName = name.isEmpty
        ? AppStrings.t('مستخدم', 'User', 'Utilisateur')
        : name;

    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Material(
        color: cs.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: () {
            Navigator.pop(context);
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => UserProfileViewScreen(userId: id),
              ),
            );
          },
          child: Padding(
            padding: const EdgeInsets.all(10),
            child: Row(
              children: [
                // Avatar
                Container(
                  width: 46,
                  height: 46,
                  decoration: BoxDecoration(
                    color: cs.primary.withValues(alpha: .15),
                    shape: BoxShape.circle,
                    image: avatar.isNotEmpty
                        ? DecorationImage(
                            image: CachedNetworkImageProvider(avatar),
                            fit: BoxFit.cover,
                            onError: (_, __) {},
                          )
                        : null,
                  ),
                  alignment: Alignment.center,
                  child: avatar.isEmpty
                      ? Text(
                          displayName[0].toUpperCase(),
                          style: TextStyle(
                            color: cs.primary,
                            fontWeight: FontWeight.w900,
                            fontSize: 18,
                          ),
                        )
                      : null,
                ),
                const SizedBox(width: 12),

                // Name + Verified
                Expanded(
                  child: Row(
                    children: [
                      Flexible(
                        child: Text(
                          displayName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w800,
                            color: cs.onSurface,
                          ),
                        ),
                      ),
                      if (isVerified) ...[
                        const SizedBox(width: 4),
                        Icon(
                          Icons.verified_rounded,
                          color: cs.primary,
                          size: 14,
                        ),
                      ],
                    ],
                  ),
                ),

                // Chat button
                Material(
                  color: cs.primary.withValues(alpha: .12),
                  borderRadius: BorderRadius.circular(10),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(10),
                    onTap: () async {
                      final convId = await ChatService.startConversation(id);
                      if (!mounted) return;
                      if (convId != null) {
                        Navigator.pop(context);
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => ChatScreen(conversationId: convId),
                          ),
                        );
                      }
                    },
                    child: Container(
                      width: 36,
                      height: 36,
                      alignment: Alignment.center,
                      child: Icon(
                        Icons.chat_bubble_outline_rounded,
                        color: cs.primary,
                        size: 18,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ============================================================
  Widget _emptyState({required IconData icon, required String text}) {
    final cs = _cs;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 52,
              color: cs.onSurfaceVariant.withValues(alpha: .45),
            ),
            const SizedBox(height: 12),
            Text(
              text,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: cs.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }

  static int _toInt(dynamic v) {
    if (v is int) return v;
    if (v is num) return v.toInt();
    return int.tryParse(v?.toString() ?? '') ?? 0;
  }
}
