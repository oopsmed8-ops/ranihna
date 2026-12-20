import 'package:flutter/material.dart';
import '../../services/social_service.dart';
import '../../core/app_strings.dart';

class TrendingHashtagsBar extends StatefulWidget {
  final ValueChanged<String> onTap;
  final int limit;

  const TrendingHashtagsBar({super.key, required this.onTap, this.limit = 15});

  @override
  State<TrendingHashtagsBar> createState() => _TrendingHashtagsBarState();
}

class _TrendingHashtagsBarState extends State<TrendingHashtagsBar> {
  List<Map<String, dynamic>> _tags = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  ColorScheme get _cs => Theme.of(context).colorScheme;

  Future<void> _load() async {
    final tags = await SocialService.fetchTrendingHashtags(limit: widget.limit);
    if (!mounted) return;
    setState(() {
      _tags = tags;
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final cs = _cs;

    if (_loading) {
      return Container(
        height: 54,
        color: cs.surface,
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: ListView.builder(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          itemCount: 5,
          itemBuilder: (_, __) => Container(
            width: 100,
            margin: const EdgeInsets.only(left: 8),
            decoration: BoxDecoration(
              color: cs.surfaceContainerHighest,
              borderRadius: BorderRadius.circular(999),
            ),
          ),
        ),
      );
    }

    if (_tags.isEmpty) return const SizedBox.shrink();

    return Container(
      height: 54,
      color: cs.surface,
      child: Column(
        children: [
          Expanded(
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              itemCount: _tags.length,
              separatorBuilder: (_, __) => const SizedBox(width: 8),
              itemBuilder: (_, i) => _tagChip(_tags[i]),
            ),
          ),
          Container(height: 1, color: cs.outlineVariant.withValues(alpha: .5)),
        ],
      ),
    );
  }

  Widget _tagChip(Map<String, dynamic> t) {
    final cs = _cs;
    final tag = t['tag']?.toString() ?? '';
    final count = _toInt(t['post_count']);

    return Material(
      color: cs.primary.withValues(alpha: .08),
      borderRadius: BorderRadius.circular(999),
      child: InkWell(
        borderRadius: BorderRadius.circular(999),
        onTap: () => widget.onTap(tag),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: cs.primary.withValues(alpha: .25)),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.tag_rounded, color: cs.primary, size: 14),
              const SizedBox(width: 4),
              Flexible(child: Text(
                tag, maxLines: 1, overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: cs.primary,
                ),
              )),
              const SizedBox(width: 6),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                decoration: BoxDecoration(
                  color: cs.primary.withValues(alpha: .15),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  '$count',
                  style: TextStyle(
                    fontSize: 9.5,
                    fontWeight: FontWeight.w800,
                    color: cs.primary,
                  ),
                ),
              ),
            ],
          ),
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
