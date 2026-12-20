import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../../services/chat_service.dart';
import '../../services/social_service.dart';
import '../../core/app_strings.dart';
import '../../theme/app_radius.dart';
import '../../screens/chat_screen.dart';
import '../../screens/user_profile_view_screen.dart';

class UserListTile extends StatefulWidget {
  final Map<String, dynamic> user;
  final bool showFollowButton;
  final bool showChatButton;
  final VoidCallback? onTap;

  const UserListTile({
    super.key,
    required this.user,
    this.showFollowButton = true,
    this.showChatButton = true,
    this.onTap,
  });

  @override
  State<UserListTile> createState() => _UserListTileState();
}

class _UserListTileState extends State<UserListTile> {
  bool _following = false;
  bool _loadingFollow = false;
  bool _loadingChat = false;

  int get _userId => _toInt(widget.user['id']);
  String get _name => widget.user['name']?.toString() ?? '';
  String get _avatar => widget.user['avatar_url']?.toString() ?? '';
  bool get _verified =>
      widget.user['is_verified'] == true || widget.user['is_verified'] == 1;

  ColorScheme get _cs => Theme.of(context).colorScheme;
  bool get _isDark => Theme.of(context).brightness == Brightness.dark;

  @override
  void initState() {
    super.initState();
    _following = widget.user['is_following'] == true;
  }

  Future<void> _toggleFollow() async {
    if (_loadingFollow) return;
    setState(() => _loadingFollow = true);

    final res = await SocialService.toggleFollow(_userId);
    if (!mounted) return;

    setState(() {
      _loadingFollow = false;
      if (res['success'] == true) {
        _following = res['following'] == true;
      }
    });
  }

  Future<void> _openChat() async {
    if (_loadingChat) return;
    setState(() => _loadingChat = true);

    final convId = await ChatService.startConversation(_userId);
    if (!mounted) return;
    setState(() => _loadingChat = false);

    if (convId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            AppStrings.t(
              'فشل فتح المحادثة',
              'Could not open the chat',
              'Impossible d\'ouvrir la discussion',
            ),
          ),
          behavior: SnackBarBehavior.floating,
          backgroundColor: _cs.error,
        ),
      );
      return;
    }

    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => ChatScreen(conversationId: convId)),
    );
  }

  void _openProfile() {
    if (widget.onTap != null) {
      widget.onTap!();
      return;
    }
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => UserProfileViewScreen(userId: _userId)),
    );
  }

  // ============================================================
  @override
  Widget build(BuildContext context) {
    final cs = _cs;

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: cs.surface,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(
          color: cs.outlineVariant.withValues(alpha: _isDark ? .35 : .55),
        ),
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        child: InkWell(
          borderRadius: BorderRadius.circular(AppRadius.lg),
          onTap: _openProfile,
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                _avatarWidget(),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              _name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w800,
                                color: cs.onSurface,
                              ),
                            ),
                          ),
                          if (_verified) ...[
                            const SizedBox(width: 4),
                            Icon(
                              Icons.verified_rounded,
                              color: cs.primary,
                              size: 14,
                            ),
                          ],
                        ],
                      ),
                      const SizedBox(height: 2),
                      _buildSubtitle(),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                _buildActions(),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ============================================================
  Widget _avatarWidget() {
    final cs = _cs;
    return Container(
      width: 48,
      height: 48,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: cs.primary.withValues(alpha: .15),
        border: Border.all(
          color: cs.primary.withValues(alpha: .25),
          width: 1.5,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: _avatar.isNotEmpty
          ? CachedNetworkImage(
              imageUrl: _avatar,
              fit: BoxFit.cover,
              errorWidget: (_, __, ___) => _avatarFallback(),
            )
          : _avatarFallback(),
    );
  }

  Widget _avatarFallback() {
    final cs = _cs;
    return Center(
      child: Text(
        _name.isNotEmpty ? _name[0].toUpperCase() : '?',
        style: TextStyle(
          color: cs.primary,
          fontWeight: FontWeight.w900,
          fontSize: 18,
        ),
      ),
    );
  }

  Widget _buildSubtitle() {
    final cs = _cs;
    final profession = widget.user['profession']?.toString() ?? '';
    final accountType = widget.user['account_type']?.toString() ?? '';

    if (profession.isNotEmpty) {
      return Text(
        profession,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(fontSize: 11.5, color: cs.onSurfaceVariant),
      );
    }

    if (accountType.isNotEmpty) {
      return Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            _accountTypeIcon(accountType),
            size: 11,
            color: cs.onSurfaceVariant,
          ),
          const SizedBox(width: 4),
          Flexible(child: Text(
            _accountTypeLabel(accountType),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(fontSize: 11.5, color: cs.onSurfaceVariant),
          )),
        ],
      );
    }

    return const SizedBox.shrink();
  }

  IconData _accountTypeIcon(String type) {
    switch (type) {
      case 'employee':
        return Icons.badge_rounded;
      case 'student':
        return Icons.school_rounded;
      case 'freelancer':
        return Icons.laptop_mac_rounded;
      default:
        return Icons.person_rounded;
    }
  }

  String _accountTypeLabel(String type) {
    switch (type) {
      case 'employee':
        return AppStrings.t('موظف', 'Employee', 'Employé');
      case 'student':
        return AppStrings.t('طالب', 'Student', 'Étudiant');
      case 'freelancer':
        return AppStrings.t('عامل حر', 'Freelancer', 'Indépendant');
      default:
        return AppStrings.t('مستخدم', 'User', 'Utilisateur');
    }
  }

  Widget _buildActions() {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (widget.showFollowButton) ...[
          _followButton(),
          if (widget.showChatButton) const SizedBox(width: 6),
        ],
        if (widget.showChatButton) _chatButton(),
      ],
    );
  }

  Widget _followButton() {
    final cs = _cs;
    final isFollowing = _following;

    return Material(
      color: isFollowing
          ? cs.surfaceContainerHighest
          : cs.primary.withValues(alpha: .10),
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: _loadingFollow ? null : _toggleFollow,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: isFollowing
                  ? cs.outlineVariant
                  : cs.primary.withValues(alpha: .4),
              width: 1.2,
            ),
          ),
          child: _loadingFollow
              ? const SizedBox(
                  width: 14,
                  height: 14,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : Text(
                  isFollowing
                      ? AppStrings.t('إلغاء', 'Unfollow', 'Retirer')
                      : AppStrings.t('متابعة', 'Follow', 'Suivre'),
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: isFollowing ? cs.onSurfaceVariant : cs.primary,
                  ),
                ),
        ),
      ),
    );
  }

  Widget _chatButton() {
    final cs = _cs;
    return Material(
      color: cs.tertiary.withValues(alpha: .10),
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: _loadingChat ? null : _openChat,
        child: Container(
          width: 34,
          height: 34,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: cs.tertiary.withValues(alpha: .3)),
          ),
          child: _loadingChat
              ? const SizedBox(
                  width: 14,
                  height: 14,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : Icon(
                  Icons.chat_bubble_outline_rounded,
                  color: cs.tertiary,
                  size: 17,
                ),
        ),
      ),
    );
  }

  // ============================================================
  static int _toInt(dynamic v) {
    if (v is int) return v;
    if (v is num) return v.toInt();
    return int.tryParse(v?.toString() ?? '') ?? 0;
  }
}
