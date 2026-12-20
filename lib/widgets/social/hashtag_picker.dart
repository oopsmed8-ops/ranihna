import 'package:flutter/material.dart';
import '../../services/social_service.dart';
import '../../core/app_strings.dart';
import '../../theme/app_radius.dart';

import 'package:test_flutter/widgets/common/safe_row.dart';
/// Bottom Sheet لاختيار hashtag (من الشائعة أو إدخال مخصص)
class HashtagPicker extends StatefulWidget {
  const HashtagPicker({super.key});

  static Future<String?> show(BuildContext context) {
    return showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const HashtagPicker(),
    );
  }

  @override
  State<HashtagPicker> createState() => _HashtagPickerState();
}

class _HashtagPickerState extends State<HashtagPicker> {
  final _ctrl = TextEditingController();
  List<Map<String, dynamic>> _trending = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  // ============================================================
  ColorScheme get _cs => Theme.of(context).colorScheme;
  bool get _isDark => Theme.of(context).brightness == Brightness.dark;

  // ============================================================
  Future<void> _load() async {
    final list = await SocialService.fetchTrendingHashtags(limit: 25);
    if (!mounted) return;
    setState(() {
      _trending = list;
      _loading = false;
    });
  }

  void _pick(String tag) {
    final clean = tag.trim().replaceAll('#', '').replaceAll(' ', '');
    if (clean.isEmpty) return;
    Navigator.pop(context, clean);
  }

  // ============================================================
  @override
  Widget build(BuildContext context) {
    final cs = _cs;
    final isDark = _isDark;
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return Container(
      padding: EdgeInsets.only(bottom: bottomInset + 16),
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.78,
      ),
      decoration: BoxDecoration(
        color: cs.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // ─── Handle ───
          const SizedBox(height: 12),
          Container(
            width: 44,
            height: 4,
            decoration: BoxDecoration(
              color: cs.outlineVariant,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(height: 16),

          // ─── Header ───
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Row(
              children: [
                Container(
                  width: 42,
                  height: 42,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: cs.primary.withValues(alpha: .12),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(Icons.tag_rounded, color: cs.primary, size: 22),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        AppStrings.t(
                          'إضافة هاشتاق',
                          'Add hashtag',
                          'Ajouter un hashtag',
                        ),
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w900,
                          color: cs.onSurface,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        AppStrings.t(
                          'اختر من الشائعة أو اكتب خاصاً بك',
                          'Pick trending or write your own',
                          'Choisissez ou écrivez le vôtre',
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

          const SizedBox(height: 16),

          // ─── Custom Input ───
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                Expanded(
                  child: Container(
                    decoration: BoxDecoration(
                      color: cs.surfaceContainerHighest,
                      borderRadius: BorderRadius.circular(AppRadius.md),
                      border: Border.all(color: cs.outlineVariant),
                    ),
                    child: TextField(
                      controller: _ctrl,
                      autofocus: true,
                      textInputAction: TextInputAction.done,
                      onSubmitted: _pick,
                      style: TextStyle(color: cs.onSurface),
                      decoration: InputDecoration(
                        hintText: AppStrings.t(
                          'اكتب هاشتاقاً مخصصاً...',
                          'Write a custom hashtag...',
                          'Écrivez un hashtag...',
                        ),
                        hintStyle: TextStyle(
                          color: cs.onSurfaceVariant.withValues(alpha: .7),
                        ),
                        prefixIcon: Icon(
                          Icons.tag_rounded,
                          size: 20,
                          color: cs.onSurfaceVariant,
                        ),
                        border: InputBorder.none,
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 14,
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Material(
                  color: cs.primary,
                  borderRadius: BorderRadius.circular(AppRadius.md),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(AppRadius.md),
                    onTap: () => _pick(_ctrl.text),
                    child: SizedBox(
                      width: 48,
                      height: 48,
                      child: Icon(
                        Icons.add_rounded,
                        color: cs.onPrimary,
                        size: 22,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 22),

          // ─── Trending Section Header ───
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: SafeRow(
              children: [
                Icon(Icons.trending_up_rounded, color: cs.primary, size: 18),
                const SizedBox(width: 6),
                Text(
                  AppStrings.t('الأكثر تداولاً', 'Trending', 'Tendances'),
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    color: cs.onSurface,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),

          // ─── Trending List ───
          Flexible(
            child: _loading
                ? Padding(
                    padding: const EdgeInsets.all(32),
                    child: Center(
                      child: CircularProgressIndicator(color: cs.primary),
                    ),
                  )
                : _trending.isEmpty
                ? _emptyState()
                : ListView.builder(
                    shrinkWrap: true,
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    itemCount: _trending.length,
                    itemBuilder: (_, i) {
                      final t = _trending[i];
                      final tag = t['tag']?.toString() ?? '';
                      final count = _toInt(t['post_count']);
                      return _trendingTile(tag, count);
                    },
                  ),
          ),

          const SizedBox(height: 8),
        ],
      ),
    );
  }

  // ============================================================
  Widget _emptyState() {
    final cs = _cs;
    return Padding(
      padding: const EdgeInsets.all(28),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.tag_rounded,
            size: 40,
            color: cs.onSurfaceVariant.withValues(alpha: .5),
          ),
          const SizedBox(height: 10),
          Text(
            AppStrings.t(
              'لا توجد هاشتاقات شائعة بعد',
              'No trending hashtags yet',
              'Aucun hashtag tendance pour le moment',
            ),
            style: TextStyle(
              fontSize: 12.5,
              color: cs.onSurfaceVariant,
              fontWeight: FontWeight.w600,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  // ============================================================
  Widget _trendingTile(String tag, int count) {
    final cs = _cs;
    final isDark = _isDark;

    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Material(
        color: cs.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(AppRadius.md),
        child: InkWell(
          borderRadius: BorderRadius.circular(AppRadius.md),
          onTap: () => _pick(tag),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            child: Row(
              children: [
                // # icon
                Container(
                  width: 34,
                  height: 34,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: cs.primary.withValues(alpha: .12),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(Icons.tag_rounded, color: cs.primary, size: 18),
                ),
                const SizedBox(width: 12),

                // Tag name
                Expanded(
                  child: Text(
                    tag,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: cs.onSurface,
                    ),
                  ),
                ),

                // Count chip
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: cs.primary.withValues(alpha: .12),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    '$count',
                    style: TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w800,
                      color: cs.primary,
                    ),
                  ),
                ),

                const SizedBox(width: 8),
                Icon(
                  Icons.add_circle_outline_rounded,
                  size: 20,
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
  int _toInt(dynamic v) {
    if (v is int) return v;
    if (v is num) return v.toInt();
    return int.tryParse(v?.toString() ?? '') ?? 0;
  }
}
