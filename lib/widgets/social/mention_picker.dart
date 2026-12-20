import 'dart:async';
import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../../core/api_client.dart';
import '../../core/constants.dart';
import '../../core/app_strings.dart';
import '../../theme/app_radius.dart';

class MentionPicker extends StatefulWidget {
  const MentionPicker({super.key});

  static Future<String?> show(BuildContext context) {
    return showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const MentionPicker(),
    );
  }

  @override
  State<MentionPicker> createState() => _MentionPickerState();
}

class _MentionPickerState extends State<MentionPicker> {
  final _ctrl = TextEditingController();
  Timer? _debounce;

  List<Map<String, dynamic>> _results = [];
  bool _loading = false;
  bool _hasSearched = false;

  @override
  void dispose() {
    _debounce?.cancel();
    _ctrl.dispose();
    super.dispose();
  }

  ColorScheme get _cs => Theme.of(context).colorScheme;

  void _onChanged(String q) {
    _debounce?.cancel();

    if (q.trim().length < 2) {
      setState(() {
        _results = [];
        _hasSearched = false;
      });
      return;
    }

    _debounce = Timer(
      const Duration(milliseconds: 350),
      () => _search(q.trim()),
    );
  }

  Future<void> _search(String q) async {
    setState(() => _loading = true);

    try {
      final res = await ApiClient.get(
        AppConstants.full(
          '/api/users/search?q=${Uri.encodeComponent(q)}&limit=20',
        ),
      );

      if (!mounted) return;

      if (res['success'] == true) {
        final raw = (res['users'] as List?) ?? [];
        setState(() {
          _results = raw
              .map((e) => Map<String, dynamic>.from(e as Map))
              .toList();
          _loading = false;
          _hasSearched = true;
        });
      } else {
        setState(() {
          _results = [];
          _loading = false;
          _hasSearched = true;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _results = [];
          _loading = false;
          _hasSearched = true;
        });
      }
    }
  }

  void _pick(String name) {
    final clean = name.trim();
    if (clean.isEmpty) return;
    final safe = clean.replaceAll(' ', '_');
    Navigator.pop(context, safe);
  }

  @override
  Widget build(BuildContext context) {
    final cs = _cs;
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

          // Header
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
                  child: Icon(
                    Icons.alternate_email_rounded,
                    color: cs.primary,
                    size: 22,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        AppStrings.t(
                          'إشارة لمستخدم',
                          'Mention user',
                          'Mentionner',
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
                          'اكتب @ واسم المستخدم',
                          'Type @ and username',
                          'Tapez @ et le nom',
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

          const SizedBox(height: 12),

          // Search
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
                onChanged: _onChanged,
                style: TextStyle(color: cs.onSurface),
                decoration: InputDecoration(
                  hintText: AppStrings.t(
                    'ابحث بالاسم...',
                    'Search by name...',
                    'Rechercher par nom...',
                  ),
                  hintStyle: TextStyle(
                    color: cs.onSurfaceVariant.withValues(alpha: .7),
                  ),
                  prefixIcon: Icon(
                    Icons.search_rounded,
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

          const SizedBox(height: 12),

          // Results
          Flexible(
            child: _loading
                ? Padding(
                    padding: const EdgeInsets.all(32),
                    child: Center(
                      child: CircularProgressIndicator(color: cs.primary),
                    ),
                  )
                : !_hasSearched
                ? _emptyState(
                    AppStrings.t(
                      'اكتب حرفين على الأقل للبحث',
                      'Type at least 2 letters',
                      'Tapez au moins 2 lettres',
                    ),
                  )
                : _results.isEmpty
                ? _emptyState(
                    AppStrings.t(
                      'لا يوجد مستخدمون بهذا الاسم',
                      'No users with this name',
                      'Aucun utilisateur',
                    ),
                  )
                : ListView.builder(
                    shrinkWrap: true,
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    itemCount: _results.length,
                    itemBuilder: (_, i) => _userTile(_results[i]),
                  ),
          ),

          const SizedBox(height: 8),
        ],
      ),
    );
  }

  Widget _emptyState(String text) {
    final cs = _cs;
    return Padding(
      padding: const EdgeInsets.all(32),
      child: Column(
        children: [
          Icon(
            Icons.person_search_rounded,
            size: 48,
            color: cs.onSurfaceVariant.withValues(alpha: .5),
          ),
          const SizedBox(height: 12),
          Text(
            text,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 12.5,
              color: cs.onSurfaceVariant,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  Widget _userTile(Map<String, dynamic> u) {
    final cs = _cs;
    final name = u['name']?.toString() ?? '';
    final avatar = u['avatar_url']?.toString() ?? '';
    final isVerified = u['is_verified'] == true || u['is_verified'] == 1;

    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Material(
        color: cs.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(AppRadius.md),
        child: InkWell(
          borderRadius: BorderRadius.circular(AppRadius.md),
          onTap: () => _pick(name),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 20,
                  backgroundColor: cs.primary.withValues(alpha: .15),
                  backgroundImage: avatar.isNotEmpty
                      ? CachedNetworkImageProvider(avatar)
                      : null,
                  child: avatar.isEmpty
                      ? Text(
                          name.isNotEmpty ? name[0].toUpperCase() : '?',
                          style: TextStyle(
                            color: cs.primary,
                            fontWeight: FontWeight.w900,
                          ),
                        )
                      : null,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Row(
                    children: [
                      Flexible(
                        child: Text(
                          name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: cs.onSurface,
                          ),
                        ),
                      ),
                      if (isVerified) ...[
                        const SizedBox(width: 4),
                        Icon(
                          Icons.verified_rounded,
                          color: cs.primary,
                          size: 13,
                        ),
                      ],
                    ],
                  ),
                ),
                Icon(
                  Icons.alternate_email_rounded,
                  size: 18,
                  color: cs.primary,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
