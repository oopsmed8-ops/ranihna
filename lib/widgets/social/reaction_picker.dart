import 'package:flutter/material.dart';
import '../../core/app_strings.dart';

class ReactionPicker extends StatelessWidget {
  final Function(String) onPick;

  const ReactionPicker({super.key, required this.onPick});

  static const List<String> reactionKeys = [
    'like',
    'love',
    'haha',
    'wow',
    'sad',
    'angry',
  ];

  static const Map<String, String> reactions = {
    'like': '👍',
    'love': '❤️',
    'haha': '😂',
    'wow': '😮',
    'sad': '😢',
    'angry': '😡',
  };

  static const Map<String, String> _reactionNamesAr = {
    'like': 'إعجاب',
    'love': 'حب',
    'haha': 'ضحك',
    'wow': 'إعجاب شديد',
    'sad': 'حزن',
    'angry': 'غضب',
  };

  static const Map<String, String> _reactionNamesEn = {
    'like': 'Like',
    'love': 'Love',
    'haha': 'Haha',
    'wow': 'Wow',
    'sad': 'Sad',
    'angry': 'Angry',
  };

  static const Map<String, String> _reactionNamesFr = {
    'like': 'J\'aime',
    'love': 'J\'adore',
    'haha': 'Haha',
    'wow': 'Wouah',
    'sad': 'Triste',
    'angry': 'En colère',
  };

  static String emojiFor(String? type) => reactions[type] ?? '';

  static String labelFor(String? type) {
    if (type == null) return '';
    return AppStrings.t(
      _reactionNamesAr[type] ?? type,
      _reactionNamesEn[type] ?? type,
      _reactionNamesFr[type] ?? type,
    );
  }

  static Color colorFor(String type, {bool isDark = false}) {
    switch (type) {
      case 'like':
        return isDark ? const Color(0xFF64B5F6) : const Color(0xFF1E88E5);
      case 'love':
        return isDark ? const Color(0xFFFF8A8A) : const Color(0xFFE53935);
      case 'haha':
        return isDark ? const Color(0xFFFFD54F) : const Color(0xFFF9A825);
      case 'wow':
        return isDark ? const Color(0xFFBA68C8) : const Color(0xFF8E24AA);
      case 'sad':
        return isDark ? const Color(0xFF90CAF9) : const Color(0xFF1976D2);
      case 'angry':
        return isDark ? const Color(0xFFFF8A65) : const Color(0xFFE64A19);
      default:
        return isDark ? const Color(0xFFB0BEC5) : const Color(0xFF546E7A);
    }
  }

  // ============================================================
  // ✅ v2.0 — تصميم مضغوط لمنع Overflow
  // ============================================================
  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
      decoration: BoxDecoration(
        color: cs.surface,
        borderRadius: BorderRadius.circular(999),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? .35 : .15),
            blurRadius: 18,
            offset: const Offset(0, 6),
          ),
        ],
        border: Border.all(
          color: cs.outlineVariant.withValues(alpha: isDark ? .5 : .8),
          width: 1,
        ),
      ),
      // ✅ FittedBox: يمنع Overflow مهما كان العرض
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: reactionKeys.map((key) {
            return _reactionItem(context, key, cs, isDark);
          }).toList(),
        ),
      ),
    );
  }

  Widget _reactionItem(
    BuildContext context,
    String key,
    ColorScheme cs,
    bool isDark,
  ) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(999),
        onTap: () => onPick(key),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 4),
          child: Text(
            reactions[key] ?? '',
            style: const TextStyle(fontSize: 22, height: 1.0),
          ),
        ),
      ),
    );
  }
}
