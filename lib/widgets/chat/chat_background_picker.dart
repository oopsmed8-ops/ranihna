// lib/widgets/chat/chat_background_picker.dart

import 'package:flutter/material.dart';
import '../../core/app_strings.dart';
import '../../core/app_locale.dart';
import '../../services/chat_service.dart';
import '../../theme/app_radius.dart';
import 'chat_background.dart';
import 'package:test_flutter/widgets/common/safe_row.dart';

class ChatBackgroundPicker extends StatefulWidget {
  final int? conversationId;
  final String conversationName;

  const ChatBackgroundPicker({
    super.key,
    this.conversationId,
    this.conversationName = '',
  });

  static Future<bool> show(
    BuildContext context, {
    int? conversationId,
    String conversationName = '',
  }) async {
    final res = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => ChatBackgroundPicker(
        conversationId: conversationId,
        conversationName: conversationName,
      ),
    );
    return res == true;
  }

  @override
  State<ChatBackgroundPicker> createState() => _ChatBackgroundPickerState();
}

class _ChatBackgroundPickerState extends State<ChatBackgroundPicker>
    with SingleTickerProviderStateMixin {
  late TabController _tabCtrl;

  // State
  String _type = 'solid';
  Color _color1 = const Color(0xFFFFE0B2);
  Color _color2 = const Color(0xFFB2DFDB);
  String _direction = 'tl-br';
  double _opacity = 1.0;
  String? _patternUrl;

  // Apply scope
  bool _applyToAll = true;

  bool _loading = true;
  bool _saving = false;

  static const List<Map<String, String>> _patterns = [
    {
      'name': 'نجوم',
      'nameEn': 'Stars',
      'nameFr': 'Étoiles',
      'url':
          'https://raw.githubusercontent.com/Med0112/www/main/patterns/stars.png',
    },
    {
      'name': 'زخرفة',
      'nameEn': 'Arabesque',
      'nameFr': 'Arabesque',
      'url':
          'https://raw.githubusercontent.com/Med0112/www/main/patterns/arabesque.png',
    },
    {
      'name': 'نقاط',
      'nameEn': 'Dots',
      'nameFr': 'Points',
      'url':
          'https://raw.githubusercontent.com/Med0112/www/main/patterns/dots.png',
    },
    {
      'name': 'موجات',
      'nameEn': 'Waves',
      'nameFr': 'Vagues',
      'url':
          'https://raw.githubusercontent.com/Med0112/www/main/patterns/waves.png',
    },
  ];

  @override
  void initState() {
    super.initState();
    _tabCtrl = TabController(length: 3, vsync: this);
    _loadCurrent();
  }

  @override
  void dispose() {
    _tabCtrl.dispose();
    super.dispose();
  }

  // ============================================================
  ColorScheme get _cs => Theme.of(context).colorScheme;
  bool get _isDark => Theme.of(context).brightness == Brightness.dark;

  // ============================================================
  Future<void> _loadCurrent() async {
    final pref = await ChatService.fetchChatPreference(
      conversationId: widget.conversationId,
    );

    if (!mounted) return;

    if (pref != null && pref['background_config'] is Map) {
      final cfg = Map<String, dynamic>.from(pref['background_config'] as Map);
      _type = cfg['type']?.toString() ?? 'solid';
      _direction = cfg['direction']?.toString() ?? 'tl-br';
      _opacity = _toDouble(cfg['opacity'], 1.0);

      final colors = (cfg['colors'] as List?) ?? [];
      if (colors.length >= 1) {
        _color1 = _hexToColor(colors[0].toString());
      }
      if (colors.length >= 2) {
        _color2 = _hexToColor(colors[1].toString());
      }

      _patternUrl = cfg['pattern_url']?.toString();

      final idx = _type == 'gradient'
          ? 1
          : _type == 'pattern'
          ? 2
          : 0;
      _tabCtrl.index = idx;
    }

    setState(() => _loading = false);
  }

  Map<String, dynamic> _buildConfig() {
    return {
      'type': _type,
      'colors': [
        _colorToHex(_color1),
        if (_type == 'gradient') _colorToHex(_color2),
      ],
      if (_type == 'gradient') 'direction': _direction,
      if (_type == 'pattern' && _patternUrl != null) 'pattern_url': _patternUrl,
      'opacity': _opacity,
    };
  }

  Future<void> _save() async {
    setState(() => _saving = true);

    final cfg = _buildConfig();
    final convId = _applyToAll ? null : widget.conversationId;

    final res = await ChatService.setChatPreference(
      conversationId: convId,
      config: cfg,
    );

    if (!mounted) return;
    setState(() => _saving = false);

    if (res['success'] == true) {
      _snack(
        _applyToAll
            ? AppStrings.t(
                'تم تطبيق الخلفية على كل المحادثات',
                'Background applied to all chats',
                'Arrière-plan appliqué à toutes les discussions',
              )
            : AppStrings.t(
                'تم تطبيق الخلفية على هذه المحادثة',
                'Background applied to this chat',
                'Arrière-plan appliqué à cette discussion',
              ),
      );
      Navigator.pop(context, true);
    } else {
      _snack(
        res['message']?.toString() ??
            AppStrings.t('فشل الحفظ', 'Save failed', 'Échec'),
      );
    }
  }

  Future<void> _reset() async {
    setState(() => _saving = true);

    final convId = _applyToAll ? null : widget.conversationId;
    final res = await ChatService.resetChatPreference(conversationId: convId);

    if (!mounted) return;
    setState(() => _saving = false);

    if (res['success'] == true) {
      setState(() {
        _type = 'solid';
        _color1 = const Color(0xFFFFE0B2);
        _color2 = const Color(0xFFB2DFDB);
        _direction = 'tl-br';
        _opacity = 1.0;
        _patternUrl = null;
      });
      _snack(
        AppStrings.t(
          'تم إعادة التعيين',
          'Reset complete',
          'Réinitialisation terminée',
        ),
      );
      Navigator.pop(context, true);
    }
  }

  void _snack(String msg) {
    if (!mounted || msg.isEmpty) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg), behavior: SnackBarBehavior.floating),
    );
  }

  // ============================================================
  // Build
  // ============================================================
  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return Directionality(
      textDirection: AppLocaleController.instance.direction,
      child: Container(
        padding: EdgeInsets.only(bottom: bottomInset),
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.9,
        ),
        decoration: BoxDecoration(
          color: _cs.surface,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        ),
        child: SafeArea(
          top: false,
          child: _loading
              ? const Padding(
                  padding: EdgeInsets.all(60),
                  child: Center(child: CircularProgressIndicator()),
                )
              : Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Handle
                    Container(
                      width: 44,
                      height: 4,
                      margin: const EdgeInsets.only(top: 12, bottom: 16),
                      decoration: BoxDecoration(
                        color: _cs.outlineVariant,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),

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
                              color: _cs.primary.withValues(alpha: .12),
                              borderRadius: BorderRadius.circular(AppRadius.md),
                            ),
                            child: Icon(
                              Icons.palette_rounded,
                              color: _cs.primary,
                              size: 22,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              AppStrings.t(
                                'خلفية الدردشة',
                                'Chat background',
                                'Arrière-plan',
                              ),
                              style: TextStyle(
                                fontSize: 17,
                                fontWeight: FontWeight.w900,
                                color: _cs.onSurface,
                              ),
                            ),
                          ),
                          IconButton(
                            icon: const Icon(Icons.close_rounded),
                            onPressed: () => Navigator.pop(context),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 12),

                    // Preview
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      child: _buildPreview(),
                    ),

                    const SizedBox(height: 12),

                    // Tabs
                    Container(
                      margin: const EdgeInsets.symmetric(horizontal: 20),
                      decoration: BoxDecoration(
                        color: _cs.surfaceContainerHighest,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: TabBar(
                        controller: _tabCtrl,
                        onTap: (i) {
                          setState(() {
                            _type = i == 1
                                ? 'gradient'
                                : i == 2
                                ? 'pattern'
                                : 'solid';
                          });
                        },
                        labelColor: _cs.primary,
                        unselectedLabelColor: _cs.onSurfaceVariant,
                        indicator: BoxDecoration(
                          color: _cs.surface,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        indicatorSize: TabBarIndicatorSize.tab,
                        indicatorPadding: const EdgeInsets.all(3),
                        dividerColor: Colors.transparent,
                        labelStyle: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 13,
                        ),
                        tabs: [
                          Tab(
                            child: Text(
                              AppStrings.t('لون', 'Color', 'Couleur'),
                            ),
                          ),
                          Tab(
                            child: Text(
                              AppStrings.t('تدرج', 'Gradient', 'Dégradé'),
                            ),
                          ),
                          Tab(
                            child: Text(
                              AppStrings.t('نقش', 'Pattern', 'Motif'),
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 12),

                    Flexible(
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.symmetric(horizontal: 20),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            if (_type == 'solid') _buildSolidTab(),
                            if (_type == 'gradient') _buildGradientTab(),
                            if (_type == 'pattern') _buildPatternTab(),

                            const SizedBox(height: 20),
                            Divider(
                              height: 1,
                              color: _cs.outlineVariant.withValues(alpha: .5),
                            ),
                            const SizedBox(height: 12),

                            // Opacity
                            SafeRow(
                              children: [
                                Icon(
                                  Icons.opacity_rounded,
                                  size: 18,
                                  color: _cs.onSurfaceVariant,
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  AppStrings.t(
                                    'الشفافية',
                                    'Opacity',
                                    'Opacité',
                                  ),
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
                                    color: _cs.onSurface,
                                  ),
                                ),
                                const Spacer(),
                                Text(
                                  '${(_opacity * 100).round()}%',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    color: _cs.primary,
                                  ),
                                ),
                              ],
                            ),
                            Slider(
                              value: _opacity,
                              min: 0.2,
                              max: 1.0,
                              divisions: 8,
                              activeColor: _cs.primary,
                              onChanged: (v) => setState(() => _opacity = v),
                            ),

                            const SizedBox(height: 8),

                            // Apply scope
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: _cs.surfaceContainerHighest,
                                borderRadius: BorderRadius.circular(
                                  AppRadius.md,
                                ),
                                border: Border.all(color: _cs.outlineVariant),
                              ),
                              child: Column(
                                children: [
                                  RadioListTile<bool>(
                                    value: true,
                                    groupValue: _applyToAll,
                                    onChanged: (v) =>
                                        setState(() => _applyToAll = v ?? true),
                                    dense: true,
                                    contentPadding: EdgeInsets.zero,
                                    activeColor: _cs.primary,
                                    title: Text(
                                      AppStrings.t(
                                        'تطبيق على كل المحادثات',
                                        'Apply to all chats',
                                        'Appliquer à toutes',
                                      ),
                                      style: const TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                  RadioListTile<bool>(
                                    value: false,
                                    groupValue: _applyToAll,
                                    onChanged: (v) => setState(
                                      () => _applyToAll = v ?? false,
                                    ),
                                    dense: true,
                                    contentPadding: EdgeInsets.zero,
                                    activeColor: _cs.primary,
                                    title: Text(
                                      widget.conversationName.isNotEmpty
                                          ? AppStrings.t(
                                              'تطبيق على "${widget.conversationName}" فقط',
                                              'Apply to "${widget.conversationName}" only',
                                              'Appliquer à "${widget.conversationName}" uniquement',
                                            )
                                          : AppStrings.t(
                                              'تطبيق على هذه المحادثة فقط',
                                              'Apply to this chat only',
                                              'Appliquer à cette discussion uniquement',
                                            ),
                                      style: const TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),

                            const SizedBox(height: 20),
                          ],
                        ),
                      ),
                    ),

                    // Bottom actions
                    Divider(
                      height: 1,
                      color: _cs.outlineVariant.withValues(alpha: .5),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
                      child: Row(
                        children: [
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: _saving ? null : _reset,
                              icon: const Icon(Icons.refresh_rounded, size: 18),
                              label: Text(
                                AppStrings.t(
                                  'إعادة تعيين',
                                  'Reset',
                                  'Réinitialiser',
                                ),
                              ),
                              style: OutlinedButton.styleFrom(
                                foregroundColor: _cs.onSurfaceVariant,
                                side: BorderSide(color: _cs.outlineVariant),
                                minimumSize: const Size.fromHeight(48),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(
                                    AppRadius.md,
                                  ),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            flex: 2,
                            child: ElevatedButton.icon(
                              onPressed: _saving ? null : _save,
                              icon: _saving
                                  ? const SizedBox(
                                      width: 16,
                                      height: 16,
                                      child: CircularProgressIndicator(
                                        color: Colors.white,
                                        strokeWidth: 2,
                                      ),
                                    )
                                  : const Icon(Icons.check_rounded, size: 18),
                              label: Text(
                                _saving
                                    ? AppStrings.t(
                                        'جاري الحفظ...',
                                        'Saving...',
                                        'Enregistrement...',
                                      )
                                    : AppStrings.t(
                                        'حفظ',
                                        'Save',
                                        'Enregistrer',
                                      ),
                              ),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: _cs.primary,
                                foregroundColor: _cs.onPrimary,
                                minimumSize: const Size.fromHeight(48),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(
                                    AppRadius.md,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
        ),
      ),
    );
  }

  // ============================================================
  // Preview
  // ============================================================
  Widget _buildPreview() {
    final previewConfig = _buildConfig();
    return Container(
      height: 100,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: _cs.outlineVariant),
      ),
      clipBehavior: Clip.antiAlias,
      child: ChatBackground(
        config: previewConfig,
        child: Padding(
          padding: const EdgeInsets.all(8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _previewBubble(
                false,
                AppStrings.t('مرحباً!', 'Hello!', 'Salut !'),
              ),
              const SizedBox(height: 4),
              Align(
                alignment: Alignment.centerLeft,
                child: _previewBubble(
                  true,
                  AppStrings.t('كيف حالك؟', 'How are you?', 'Comment vas-tu ?'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _previewBubble(bool isMine, String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: isMine ? _cs.primary : _cs.surface,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        text,
        style: TextStyle(
          color: isMine ? _cs.onPrimary : _cs.onSurface,
          fontSize: 11,
        ),
      ),
    );
  }

  // ============================================================
  // Solid
  // ============================================================
  Widget _buildSolidTab() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          AppStrings.t('اختر اللون', 'Choose color', 'Choisir la couleur'),
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w700,
            color: _cs.onSurface,
          ),
        ),
        const SizedBox(height: 12),
        _hueSlider(),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: Container(
                height: 56,
                decoration: BoxDecoration(
                  color: _color1,
                  borderRadius: BorderRadius.circular(AppRadius.md),
                  border: Border.all(color: _cs.outlineVariant),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Text(
              _colorToHex(_color1),
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: _cs.onSurface,
                fontFamily: 'monospace',
              ),
            ),
          ],
        ),
      ],
    );
  }

  // ============================================================
  // Gradient
  // ============================================================
  Widget _buildGradientTab() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          AppStrings.t('اللون الأول', 'First color', 'Première couleur'),
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w700,
            color: _cs.onSurface,
          ),
        ),
        const SizedBox(height: 8),
        _hueSlider(
          color: _color1,
          onChanged: (c) => setState(() => _color1 = c),
        ),
        const SizedBox(height: 16),
        Text(
          AppStrings.t('اللون الثاني', 'Second color', 'Deuxième couleur'),
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w700,
            color: _cs.onSurface,
          ),
        ),
        const SizedBox(height: 8),
        _hueSlider(
          color: _color2,
          onChanged: (c) => setState(() => _color2 = c),
        ),
        const SizedBox(height: 16),
        Text(
          AppStrings.t('الاتجاه', 'Direction', 'Direction'),
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w700,
            color: _cs.onSurface,
          ),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            _dirBtn('tl-br', '↘', AppStrings.t('قطري', 'Diagonal', 'Diagonal')),
            _dirBtn(
              'top-bottom',
              '↓',
              AppStrings.t('عمودي', 'Vertical', 'Vertical'),
            ),
            _dirBtn(
              'left-right',
              '→',
              AppStrings.t('أفقي', 'Horizontal', 'Horizontal'),
            ),
            _dirBtn('tr-bl', '↙', AppStrings.t('عكسي', 'Reverse', 'Inverse')),
          ],
        ),
      ],
    );
  }

  Widget _dirBtn(String value, String icon, String label) {
    final selected = _direction == value;
    return Expanded(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 2),
        child: GestureDetector(
          onTap: () => setState(() => _direction = value),
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 10),
            decoration: BoxDecoration(
              color: selected
                  ? _cs.primary.withValues(alpha: .12)
                  : _cs.surfaceContainerHighest,
              borderRadius: BorderRadius.circular(AppRadius.md),
              border: Border.all(
                color: selected ? _cs.primary : _cs.outlineVariant,
                width: selected ? 1.8 : 1,
              ),
            ),
            child: Column(
              children: [
                Text(
                  icon,
                  style: TextStyle(
                    fontSize: 20,
                    color: selected ? _cs.primary : _cs.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    color: selected ? _cs.primary : _cs.onSurfaceVariant,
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
  // Pattern
  // ============================================================
  Widget _buildPatternTab() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          AppStrings.t('اختر نقشاً', 'Choose a pattern', 'Choisir un motif'),
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w700,
            color: _cs.onSurface,
          ),
        ),
        const SizedBox(height: 12),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: _patterns.length,
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            crossAxisSpacing: 8,
            mainAxisSpacing: 8,
            childAspectRatio: 1.6,
          ),
          itemBuilder: (_, i) {
            final p = _patterns[i];
            final selected = _patternUrl == p['url'];
            return GestureDetector(
              onTap: () => setState(() => _patternUrl = p['url']),
              child: Container(
                decoration: BoxDecoration(
                  color: _color1,
                  borderRadius: BorderRadius.circular(AppRadius.md),
                  border: Border.all(
                    color: selected ? _cs.primary : _cs.outlineVariant,
                    width: selected ? 2 : 1,
                  ),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(AppRadius.md - 1),
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      Image.network(
                        p['url']!,
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => Container(
                          color: _cs.surfaceContainerHighest,
                          alignment: Alignment.center,
                          child: Text(
                            _patternName(p),
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: _cs.onSurface,
                            ),
                          ),
                        ),
                      ),
                      if (selected)
                        Container(
                          color: _cs.primary.withValues(alpha: 0.3),
                          child: Icon(
                            Icons.check_circle_rounded,
                            color: _cs.onPrimary,
                            size: 28,
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ],
    );
  }

  String _patternName(Map<String, String> p) {
    final code = AppLocaleController.instance.languageCode;
    if (code == 'en') return p['nameEn'] ?? p['name'] ?? '';
    if (code == 'fr') return p['nameFr'] ?? p['name'] ?? '';
    return p['name'] ?? '';
  }

  // ============================================================
  // Hue slider
  // ============================================================
  Widget _hueSlider({Color? color, ValueChanged<Color>? onChanged}) {
    final current = color ?? _color1;
    final setter = onChanged ?? (c) => setState(() => _color1 = c);

    final hsl = HSLColor.fromColor(current);
    final hue = hsl.hue;

    return Container(
      height: 40,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        gradient: LinearGradient(
          colors: List.generate(
            13,
            (i) =>
                HSLColor.fromAHSL(1.0, (i * 30.0) % 360, 0.75, 0.55).toColor(),
          ),
        ),
        border: Border.all(color: _cs.outlineVariant),
      ),
      child: SliderTheme(
        data: SliderTheme.of(context).copyWith(
          trackHeight: 40,
          activeTrackColor: Colors.transparent,
          inactiveTrackColor: Colors.transparent,
          thumbColor: current,
          thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 14),
          overlayColor: Colors.transparent,
          overlayShape: const RoundSliderOverlayShape(overlayRadius: 0),
        ),
        child: Slider(
          value: hue,
          min: 0,
          max: 360,
          onChanged: (v) {
            final newColor = HSLColor.fromAHSL(
              hsl.alpha,
              v,
              hsl.saturation,
              hsl.lightness,
            ).toColor();
            setter(newColor);
          },
        ),
      ),
    );
  }

  // ============================================================
  // Helpers
  // ============================================================
  static String _colorToHex(Color c) {
    final r = (c.r * 255).round();
    final g = (c.g * 255).round();
    final b = (c.b * 255).round();
    return '#${r.toRadixString(16).padLeft(2, '0')}'
        '${g.toRadixString(16).padLeft(2, '0')}'
        '${b.toRadixString(16).padLeft(2, '0')}';
  }

  static Color _hexToColor(String hex) {
    var h = hex.replaceAll('#', '').trim();
    if (h.length == 6) h = 'FF$h';
    final v = int.tryParse(h, radix: 16) ?? 0xFFFFFFFF;
    return Color(v);
  }

  static double _toDouble(dynamic v, double fallback) {
    if (v == null) return fallback;
    if (v is num) return v.toDouble();
    return double.tryParse(v.toString()) ?? fallback;
  }
}
