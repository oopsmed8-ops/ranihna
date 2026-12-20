import 'dart:async';
import 'package:flutter/material.dart';
import '../../core/api_client.dart';
import '../../core/constants.dart';
import '../../core/app_strings.dart';
import '../../theme/app_radius.dart';

import 'package:test_flutter/widgets/common/safe_row.dart';
/// حقل بحث المنتجات مع اقتراحات فورية (debounce 400ms)
class ProductAutocompleteField extends StatefulWidget {
  final String endpoint;
  final String hint;
  final TextEditingController? controller;
  final ValueChanged<Map<String, dynamic>?> onSelected;

  const ProductAutocompleteField({
    super.key,
    required this.endpoint,
    required this.hint,
    this.controller,
    required this.onSelected,
  });

  @override
  State<ProductAutocompleteField> createState() =>
      _ProductAutocompleteFieldState();
}

class _ProductAutocompleteFieldState extends State<ProductAutocompleteField> {
  final _focusNode = FocusNode();
  final _layerLink = LayerLink();
  OverlayEntry? _overlay;

  Timer? _debounce;
  List<Map<String, dynamic>> _suggestions = [];
  bool _loading = false;
  bool _showOverlay = false;
  String _lastQuery = '';

  static final Map<String, List<Map<String, dynamic>>> _cache = {};
  static final Map<String, DateTime> _cacheTime = {};

  @override
  void initState() {
    super.initState();
    _focusNode.addListener(_onFocusChange);
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _removeOverlay();
    _focusNode.dispose();
    super.dispose();
  }

  void _onFocusChange() {
    if (!_focusNode.hasFocus) {
      Future.delayed(const Duration(milliseconds: 200), () {
        if (mounted) _hideOverlay();
      });
    } else if (_suggestions.isNotEmpty) {
      _showOverlayAbove();
    }
  }

  // ============================================================
  void _onChanged(String q) {
    _debounce?.cancel();

    if (q.trim().length < 2) {
      setState(() {
        _suggestions = [];
        _loading = false;
      });
      _hideOverlay();
      return;
    }

    _debounce = Timer(const Duration(milliseconds: 400), () => _search(q));
  }

  Future<void> _search(String q) async {
    final query = q.trim();
    if (query == _lastQuery) return;
    _lastQuery = query;

    if (_cache.containsKey(query) && _cacheTime.containsKey(query)) {
      final age = DateTime.now().difference(_cacheTime[query]!);
      if (age.inMinutes < 1) {
        setState(() {
          _suggestions = _cache[query]!;
          _loading = false;
        });
        _showOverlayAbove();
        return;
      }
    }

    setState(() => _loading = true);

    try {
      final url = AppConstants.full(
        '${widget.endpoint}${Uri.encodeComponent(query)}&limit=10',
      );
      final res = await ApiClient.get(url);

      if (!mounted) return;

      if (res['success'] == true) {
        final list = (res['products'] as List?) ?? [];
        final parsed = list
            .map((e) => Map<String, dynamic>.from(e as Map))
            .toList();

        _cache[query] = parsed;
        _cacheTime[query] = DateTime.now();

        setState(() {
          _suggestions = parsed;
          _loading = false;
        });

        if (parsed.isNotEmpty) {
          _showOverlayAbove();
        } else {
          _hideOverlay();
        }
      } else {
        setState(() {
          _suggestions = [];
          _loading = false;
        });
        _hideOverlay();
      }
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _suggestions = [];
        _loading = false;
      });
    }
  }

  // ============================================================
  void _showOverlayAbove() {
    if (!mounted) return;
    _removeOverlay();
    if (_suggestions.isEmpty) return;

    final overlay = Overlay.of(context);
    final cs = Theme.of(context).colorScheme;

    _overlay = OverlayEntry(
      builder: (_) => Positioned(
        width: MediaQuery.of(context).size.width - 32,
        child: CompositedTransformFollower(
          link: _layerLink,
          showWhenUnlinked: false,
          offset: const Offset(0, 56),
          child: Material(
            elevation: 8,
            borderRadius: BorderRadius.circular(AppRadius.md),
            color: cs.surface,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 280),
              child: ListView.separated(
                shrinkWrap: true,
                padding: const EdgeInsets.symmetric(vertical: 4),
                itemCount: _suggestions.length,
                separatorBuilder: (_, __) => Divider(
                  height: 1,
                  color: cs.outlineVariant.withValues(alpha: .5),
                ),
                itemBuilder: (_, i) => _suggestionTile(_suggestions[i]),
              ),
            ),
          ),
        ),
      ),
    );
    overlay.insert(_overlay!);
    setState(() => _showOverlay = true);
  }

  void _hideOverlay() {
    _removeOverlay();
    if (mounted) setState(() => _showOverlay = false);
  }

  void _removeOverlay() {
    _overlay?.remove();
    _overlay = null;
  }

  // ============================================================
  Widget _suggestionTile(Map<String, dynamic> p) {
    final cs = Theme.of(context).colorScheme;
    final name = p['name']?.toString() ?? '';
    final price = (p['price'] is num) ? (p['price'] as num).toDouble() : 0.0;
    final stock = (p['stock'] is num) ? (p['stock'] as num).toInt() : 0;
    final imageUrl = p['image_url']?.toString() ?? '';

    return InkWell(
      onTap: () => _onPick(p),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: cs.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(8),
              ),
              clipBehavior: Clip.antiAlias,
              child: imageUrl.isEmpty
                  ? Icon(
                      Icons.image_outlined,
                      size: 18,
                      color: cs.onSurfaceVariant,
                    )
                  : Image.network(
                      imageUrl,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => Icon(
                        Icons.broken_image_outlined,
                        size: 18,
                        color: cs.onSurfaceVariant,
                      ),
                    ),
            ),
            const SizedBox(width: 10),

            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                      color: cs.onSurface,
                    ),
                  ),
                  const SizedBox(height: 2),
                  SafeRow(
                    children: [
                      Text(
                        '${price.toStringAsFixed(0)} DA',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                          color: cs.primary,
                        ),
                      ),
                      const SizedBox(width: 8),
                      if (stock <= 0)
                        Text(
                          AppStrings.t('نفذ', 'Out of stock', 'Rupture'),
                          style: TextStyle(
                            fontSize: 10,
                            color: cs.error,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),

            Icon(
              Icons.arrow_forward_ios_rounded,
              size: 12,
              color: cs.onSurfaceVariant,
            ),
          ],
        ),
      ),
    );
  }

  void _onPick(Map<String, dynamic> product) {
    if (widget.controller != null) {
      widget.controller!.text = product['name']?.toString() ?? '';
    }
    widget.onSelected(product);
    _hideOverlay();
    _focusNode.unfocus();
  }

  // ============================================================
  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return CompositedTransformTarget(
      link: _layerLink,
      child: Container(
        decoration: BoxDecoration(
          color: cs.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(AppRadius.md),
          border: Border.all(
            color: _focusNode.hasFocus ? cs.primary : cs.outlineVariant,
            width: _focusNode.hasFocus ? 1.5 : 1,
          ),
        ),
        child: Row(
          children: [
            Padding(
              padding: const EdgeInsets.only(left: 12),
              child: Icon(
                Icons.search_rounded,
                size: 20,
                color: cs.onSurfaceVariant,
              ),
            ),
            Expanded(
              child: TextField(
                controller: widget.controller,
                focusNode: _focusNode,
                onChanged: _onChanged,
                style: TextStyle(color: cs.onSurface),
                decoration: InputDecoration(
                  hintText: widget.hint,
                  hintStyle: TextStyle(color: cs.onSurfaceVariant),
                  border: InputBorder.none,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 14,
                  ),
                ),
              ),
            ),
            if (_loading)
              Padding(
                padding: const EdgeInsets.only(right: 12),
                child: SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: cs.primary,
                  ),
                ),
              )
            else if (_showOverlay)
              IconButton(
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(),
                icon: Icon(
                  Icons.close_rounded,
                  size: 18,
                  color: cs.onSurfaceVariant,
                ),
                onPressed: () {
                  _hideOverlay();
                  if (widget.controller != null) {
                    widget.controller!.clear();
                  }
                },
              )
            else
              const SizedBox(width: 12),
          ],
        ),
      ),
    );
  }
}
