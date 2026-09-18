import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../../core/api_client.dart';
import '../../core/constants.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_radius.dart';
import '../../theme/app_text_styles.dart';
import 'reaction_picker.dart';

class ReactionsListSheet extends StatefulWidget {
  final int postId;

  const ReactionsListSheet({super.key, required this.postId});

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

  @override
  Widget build(BuildContext context) {
    return Container(
      height: MediaQuery.of(context).size.height * 0.7,
      decoration: const BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: Column(
        children: [
          // Handle
          Padding(
            padding: const EdgeInsets.all(12),
            child: Container(
              width: 44, height: 4,
              decoration: BoxDecoration(
                color: AppColors.border,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),

          // Title
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                const Icon(Icons.emoji_emotions_rounded,
                    color: AppColors.primary),
                const SizedBox(width: 8),
                Text('التفاعلات', style: AppTextStyles.h3),
                const Spacer(),
                Text('${_users.length}',
                    style: AppTextStyles.caption.copyWith(fontSize: 14)),
              ],
            ),
          ),
          const SizedBox(height: 12),

          // Filters
          if (_summary.isNotEmpty)
            SizedBox(
              height: 40,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 12),
                children: [
                  _filterChip(null, 'الكل', _users.length),
                  ..._summary.entries.map((e) => _filterChip(
                        e.key,
                        ReactionPicker.emojiFor(e.key),
                        e.value,
                      )),
                ],
              ),
            ),

          const Divider(height: 20),

          // Users list
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : _filtered.isEmpty
                    ? Center(
                        child: Text('لا توجد تفاعلات',
                            style: AppTextStyles.bodyMuted),
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.all(8),
                        itemCount: _filtered.length,
                        itemBuilder: (_, i) => _userTile(_filtered[i]),
                      ),
          ),
        ],
      ),
    );
  }

  Widget _filterChip(String? key, String label, int count) {
    final selected = _filter == key;
    return Padding(
      padding: const EdgeInsets.only(left: 6),
      child: FilterChip(
        selected: selected,
        label: Text('$label $count'),
        onSelected: (_) => setState(() => _filter = key),
        selectedColor: AppColors.primary.withValues(alpha: 0.15),
        checkmarkColor: AppColors.primary,
        labelStyle: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: selected ? AppColors.primary : AppColors.textPrimary,
        ),
      ),
    );
  }

  Widget _userTile(Map<String, dynamic> u) {
    final name = u['user_name']?.toString() ?? 'مستخدم';
    final avatar = u['user_avatar']?.toString() ?? '';
    final reaction = u['reaction_type']?.toString() ?? 'like';

    return ListTile(
      leading: CircleAvatar(
        radius: 22,
        backgroundColor: AppColors.primary.withValues(alpha: 0.15),
        backgroundImage:
            avatar.isNotEmpty ? CachedNetworkImageProvider(avatar) : null,
        child: avatar.isEmpty
            ? Text(
                name.isNotEmpty ? name[0].toUpperCase() : '?',
                style: const TextStyle(
                  color: AppColors.primary,
                  fontWeight: FontWeight.bold,
                ),
              )
            : null,
      ),
      title: Text(name, style: AppTextStyles.title.copyWith(fontSize: 14)),
      trailing: Text(ReactionPicker.emojiFor(reaction),
          style: const TextStyle(fontSize: 22)),
    );
  }
}