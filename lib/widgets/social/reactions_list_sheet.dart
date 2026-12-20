import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../../core/api_client.dart';
import '../../core/constants.dart';
import '../../core/app_strings.dart';
import '../../theme/app_radius.dart';
import 'reaction_picker.dart';

class ReactionsListSheet extends StatefulWidget {
  final int postId;

  const ReactionsListSheet({super.key, required this.postId});

  static Future<void> show(BuildContext context, int postId) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => ReactionsListSheet(postId: postId),
    );
  }

  @override
  State<ReactionsListSheet> createState() => _ReactionsListSheetState();
}

class _ReactionsListSheetState extends State<ReactionsListSheet> {
  List<Map<String, dynamic>> _users = [];
  Map<String, int> _summary = {};
  String? _filter; // null = الكل
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  // ============================================================
  ColorScheme get _cs => Theme.of(context).colorScheme;
  bool get _isDark => Theme.of(context).brightness == Brightness.dark;

  // ============================================================
  Future<void> _load() async {
    setState(() => _loading = true);

    final res = await ApiClient.get(
      AppConstants.full('/api/posts/${widget.postId}/reactors'),
    );
    final res2 = await ApiClient.get(
      AppConstants.full('/api/posts/${widget.postId}/reactions'),
    );

    if (!mounted) return;
    setState(() {
      _users = ((res['users'] as List?) ?? [])
          .map((e) => Map<String, dynamic>.from(e as Map))
          .toList();
      _summary = Map<String, int>.from(
        (res2['summary'] as Map?)?.map(
              (k, v) => MapEntry(k.toString(), (v is num) ? v.toInt() : 0),
            ) ??
            {},
      );
      _loading = false;
    });
  }

  List<Map<String, dynamic>> get _filtered {
    if (_filter == null) return _users;
    return _users.where((u) => u['reaction_type'] == _filter).toList();
  }

  // ============================================================
  @override
  Widget build(BuildContext context) {
    final cs = _cs;

    return Container(
      height: MediaQuery.of(context).size.height * 0.72,
      decoration: BoxDecoration(
        color: cs.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: Column(
        children: [
          // ─── Handle ───
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Container(
              width: 44,
              height: 4,
              decoration: BoxDecoration(
                color: cs.outlineVariant,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),

          // ─── Header ───
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: cs.primary.withValues(alpha: .12),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    Icons.favorite_rounded,
                    color: cs.primary,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        AppStrings.t('التفاعلات', 'Reactions', 'Réactions'),
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w900,
                          color: cs.onSurface,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        AppStrings.t(
                          '${_users.length} شخص تفاعل',
                          '${_users.length} people reacted',
                          '${_users.length} personnes ont réagi',
                        ),
                        style: TextStyle(
                          fontSize: 11.5,
                          color: cs.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.pop(context),
                  icon: Icon(Icons.close_rounded, color: cs.onSurfaceVariant),
                ),
              ],
            ),
          ),

          const SizedBox(height: 14),

          // ─── Filters ───
          if (_summary.isNotEmpty)
            SizedBox(
              height: 44,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                children: [
                  _filterChip(
                    key: null,
                    icon: Icons.apps_rounded,
                    label: AppStrings.t('الكل', 'All', 'Tous'),
                    count: _users.length,
                    color: cs.primary,
                  ),
                  ..._summary.entries.map(
                    (e) => _filterChip(
                      key: e.key,
                      emoji: ReactionPicker.emojiFor(e.key),
                      label: ReactionPicker.labelFor(e.key),
                      count: e.value,
                      color: ReactionPicker.colorFor(e.key, isDark: _isDark),
                    ),
                  ),
                ],
              ),
            ),

          const SizedBox(height: 12),

          // ─── Divider ───
          Container(height: 1, color: cs.outlineVariant.withValues(alpha: .5)),

          // ─── List ───
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : _filtered.isEmpty
                ? _emptyState()
                : ListView.separated(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 12,
                    ),
                    itemCount: _filtered.length,
                    separatorBuilder: (_, __) => Divider(
                      height: 1,
                      color: cs.outlineVariant.withValues(alpha: .3),
                    ),
                    itemBuilder: (_, i) => _userTile(_filtered[i]),
                  ),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // Filter Chip
  // ============================================================
  Widget _filterChip({
    required String? key,
    required String label,
    required int count,
    required Color color,
    IconData? icon,
    String? emoji,
  }) {
    final selected = _filter == key;
    final cs = _cs;

    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: Material(
        color: selected
            ? color.withValues(alpha: .15)
            : cs.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(999),
        child: InkWell(
          borderRadius: BorderRadius.circular(999),
          onTap: () => setState(() => _filter = key),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(999),
              border: Border.all(
                color: selected
                    ? color.withValues(alpha: .5)
                    : cs.outlineVariant,
                width: selected ? 1.5 : 1,
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Icon or Emoji
                if (emoji != null)
                  Text(emoji, style: const TextStyle(fontSize: 16, height: 1.0))
                else if (icon != null)
                  Icon(icon, size: 15, color: color),
                const SizedBox(width: 6),

                // Label
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: selected ? color : cs.onSurface,
                  ),
                ),

                const SizedBox(width: 6),

                // Count
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 1,
                  ),
                  decoration: BoxDecoration(
                    color: selected ? color.withValues(alpha: .20) : cs.surface,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    '$count',
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                      color: selected ? color : cs.onSurfaceVariant,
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
  // User Tile
  // ============================================================
  Widget _userTile(Map<String, dynamic> u) {
    final cs = _cs;
    final name = u['user_name']?.toString() ?? '';
    final avatar = u['user_avatar']?.toString() ?? '';
    final reaction = u['reaction_type']?.toString() ?? 'like';
    final reactionColor = ReactionPicker.colorFor(reaction, isDark: _isDark);
    final displayName = name.isEmpty
        ? AppStrings.t('مستخدم', 'User', 'Utilisateur')
        : name;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: () {},
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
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

                // Name + Label
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        displayName,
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
                        ReactionPicker.labelFor(reaction),
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                          color: reactionColor,
                        ),
                      ),
                    ],
                  ),
                ),

                // Reaction Badge
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: reactionColor.withValues(alpha: .12),
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(
                      color: reactionColor.withValues(alpha: .30),
                    ),
                  ),
                  child: Text(
                    ReactionPicker.emojiFor(reaction),
                    style: const TextStyle(fontSize: 20, height: 1.0),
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
  // Empty State
  // ============================================================
  Widget _emptyState() {
    final cs = _cs;
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.favorite_border_rounded,
            size: 56,
            color: cs.onSurfaceVariant.withValues(alpha: .4),
          ),
          const SizedBox(height: 12),
          Text(
            AppStrings.t(
              'لا توجد تفاعلات',
              'No reactions yet',
              'Aucune réaction',
            ),
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: cs.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}
