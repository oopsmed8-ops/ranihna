// lib/widgets/chat/search_in_chat_sheet.dart

import 'dart:async';
import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../../core/app_strings.dart';
import '../../models/message_model.dart';
import '../../services/chat_service.dart';
import '../../theme/app_radius.dart';

class SearchInChatSheet extends StatefulWidget {
  final int conversationId;

  const SearchInChatSheet({super.key, required this.conversationId});

  @override
  State<SearchInChatSheet> createState() => _SearchInChatSheetState();
}

class _SearchInChatSheetState extends State<SearchInChatSheet> {
  final _ctrl = TextEditingController();
  Timer? _debounce;

  List<MessageModel> _results = [];
  bool _loading = false;
  bool _hasSearched = false;
  String _lastQuery = '';

  ColorScheme get _cs => Theme.of(context).colorScheme;
  bool get _isDark => Theme.of(context).brightness == Brightness.dark;

  @override
  void dispose() {
    _debounce?.cancel();
    _ctrl.dispose();
    super.dispose();
  }

  // ============================================================
  void _onChanged(String q) {
    _debounce?.cancel();
    final query = q.trim();
    if (query.isEmpty) {
      setState(() {
        _results = [];
        _hasSearched = false;
        _lastQuery = '';
      });
      return;
    }
    _debounce = Timer(const Duration(milliseconds: 350), () => _search(query));
  }

  Future<void> _search(String q) async {
    setState(() {
      _loading = true;
      _lastQuery = q;
    });

    final res = await ChatService.searchInConversation(
      widget.conversationId,
      q,
    );

    if (!mounted) return;
    setState(() {
      _results = res;
      _loading = false;
      _hasSearched = true;
    });
  }

  // ============================================================
  // Build
  // ============================================================
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.only(
        top: 12,
        bottom: MediaQuery.of(context).viewInsets.bottom + 12,
      ),
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.85,
      ),
      decoration: BoxDecoration(
        color: _cs.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _handle(),
            const SizedBox(height: 14),
            _header(),
            const SizedBox(height: 12),
            _searchField(),
            const SizedBox(height: 12),
            Expanded(child: _buildBody()),
          ],
        ),
      ),
    );
  }

  // ============================================================
  Widget _handle() => Container(
    width: 44,
    height: 4,
    decoration: BoxDecoration(
      color: _cs.outlineVariant,
      borderRadius: BorderRadius.circular(2),
    ),
  );

  // ============================================================
  // Header
  // ============================================================
  Widget _header() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: _cs.primary.withValues(alpha: .12),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(Icons.search_rounded, color: _cs.primary, size: 20),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              AppStrings.t(
                'بحث في المحادثة',
                'Search in chat',
                'Rechercher dans la discussion',
              ),
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w900,
                color: _cs.onSurface,
              ),
            ),
          ),
          IconButton(
            onPressed: () => Navigator.pop(context),
            icon: const Icon(Icons.close_rounded),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // Search Field
  // ============================================================
  Widget _searchField() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Container(
        decoration: BoxDecoration(
          color: _cs.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(AppRadius.md),
          border: Border.all(color: _cs.outlineVariant.withValues(alpha: .5)),
        ),
        child: TextField(
          controller: _ctrl,
          autofocus: true,
          onChanged: (v) {
            setState(() {});
            _onChanged(v);
          },
          textDirection: TextDirection.rtl,
          decoration: InputDecoration(
            hintText: AppStrings.t(
              'اكتب للبحث...',
              'Type to search...',
              'Tapez pour rechercher...',
            ),
            prefixIcon: const Icon(Icons.search_rounded, size: 20),
            suffixIcon: _ctrl.text.isNotEmpty
                ? IconButton(
                    icon: const Icon(Icons.close_rounded, size: 18),
                    onPressed: () {
                      _ctrl.clear();
                      _onChanged('');
                      setState(() {});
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
    );
  }

  // ============================================================
  // Body
  // ============================================================
  Widget _buildBody() {
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (!_hasSearched) return _emptyInitial();

    if (_results.isEmpty) return _emptyNoResults();

    return _resultsList();
  }

  // ============================================================
  // Empty States
  // ============================================================
  Widget _emptyInitial() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(30),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            _roundIcon(Icons.search_rounded, _cs.primary),
            const SizedBox(height: 16),
            Text(
              AppStrings.t(
                'ابحث عن أي رسالة',
                'Search for any message',
                'Recherchez un message',
              ),
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w800,
                color: _cs.onSurface,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              AppStrings.t(
                'ستظهر النتائج فوراً',
                'Results appear instantly',
                'Les résultats apparaissent instantanément',
              ),
              style: TextStyle(fontSize: 12, color: _cs.onSurfaceVariant),
            ),
          ],
        ),
      ),
    );
  }

  Widget _emptyNoResults() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          _roundIcon(Icons.search_off_rounded, _cs.onSurfaceVariant),
          const SizedBox(height: 12),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 40),
            child: Text(
              AppStrings.t(
                'لا توجد نتائج لـ "$_lastQuery"',
                'No results for "$_lastQuery"',
                'Aucun résultat pour "$_lastQuery"',
              ),
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: _cs.onSurfaceVariant,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _roundIcon(IconData icon, Color color) {
    return Container(
      width: 80,
      height: 80,
      decoration: BoxDecoration(
        color: color.withValues(alpha: .08),
        shape: BoxShape.circle,
      ),
      child: Icon(icon, size: 40, color: color),
    );
  }

  // ============================================================
  // Results
  // ============================================================
  Widget _resultsList() {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: _cs.primary.withValues(alpha: .12),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  AppStrings.t(
                    '${_results.length} نتيجة',
                    '${_results.length} results',
                    '${_results.length} résultats',
                  ),
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w800,
                    color: _cs.primary,
                  ),
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            itemCount: _results.length,
            itemBuilder: (_, i) => _resultTile(_results[i]),
          ),
        ),
      ],
    );
  }

  // ============================================================
  // Result Tile
  // ============================================================
  Widget _resultTile(MessageModel m) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: _cs.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: _cs.outlineVariant.withValues(alpha: .5)),
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(AppRadius.md),
        child: InkWell(
          borderRadius: BorderRadius.circular(AppRadius.md),
          onTap: () => Navigator.pop(context, m.id),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // ─── Avatar ───
                CircleAvatar(
                  radius: 18,
                  backgroundColor: _cs.primary.withValues(alpha: .15),
                  backgroundImage: m.senderAvatar.isNotEmpty
                      ? CachedNetworkImageProvider(m.senderAvatar)
                      : null,
                  child: m.senderAvatar.isEmpty
                      ? Text(
                          m.senderName.isNotEmpty
                              ? m.senderName[0].toUpperCase()
                              : '?',
                          style: TextStyle(
                            color: _cs.primary,
                            fontWeight: FontWeight.w900,
                            fontSize: 14,
                          ),
                        )
                      : null,
                ),
                const SizedBox(width: 10),

                // ─── Content ───
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              m.senderName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w800,
                                color: _cs.primary,
                              ),
                            ),
                          ),
                          const Spacer(),
                          Text(
                            m.time,
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w600,
                              color: _cs.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),

                      if (m.isText)
                        _highlighted(m.content, _lastQuery)
                      else
                        _mediaRow(m),
                    ],
                  ),
                ),
                const SizedBox(width: 6),
                Icon(
                  Icons.arrow_back_rounded,
                  size: 16,
                  color: _cs.onSurfaceVariant.withValues(alpha: .6),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ============================================================
  // Media Row
  // ============================================================
  Widget _mediaRow(MessageModel m) {
    IconData icon;
    String label;

    if (m.isImage) {
      icon = Icons.image_rounded;
      label = AppStrings.t('صورة', 'Image', 'Image');
    } else if (m.isVideo) {
      icon = Icons.videocam_rounded;
      label = AppStrings.t('فيديو', 'Video', 'Vidéo');
    } else if (m.isAudio) {
      icon = Icons.audiotrack_rounded;
      label = AppStrings.t('تسجيل صوتي', 'Audio', 'Audio');
    } else {
      icon = Icons.description_rounded;
      label = AppStrings.t('ملف', 'File', 'Fichier');
    }

    final caption = m.caption?.isNotEmpty == true ? m.caption! : label;

    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(5),
          decoration: BoxDecoration(
            color: _cs.tertiary.withValues(alpha: .12),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(icon, size: 14, color: _cs.tertiary),
        ),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            caption,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w500,
              color: _cs.onSurface,
            ),
          ),
        ),
      ],
    );
  }

  // ============================================================
  // Highlight
  // ============================================================
  Widget _highlighted(String text, String q) {
    final baseStyle = TextStyle(
      fontSize: 12.5,
      fontWeight: FontWeight.w500,
      color: _cs.onSurface,
    );

    if (q.isEmpty) return Text(text, style: baseStyle);

    final lower = text.toLowerCase();
    final ql = q.toLowerCase();
    final idx = lower.indexOf(ql);

    if (idx == -1) return Text(text, style: baseStyle);

    final before = text.substring(0, idx);
    final match = text.substring(idx, idx + q.length);
    final after = text.substring(idx + q.length);

    return RichText(
      maxLines: 2,
      overflow: TextOverflow.ellipsis,
      text: TextSpan(
        style: baseStyle,
        children: [
          TextSpan(text: before),
          TextSpan(
            text: match,
            style: TextStyle(
              fontWeight: FontWeight.w900,
              color: _cs.primary,
              backgroundColor: _cs.primary.withValues(alpha: .15),
            ),
          ),
          TextSpan(text: after),
        ],
      ),
    );
  }
}
