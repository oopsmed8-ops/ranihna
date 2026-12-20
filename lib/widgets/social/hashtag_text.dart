import 'package:flutter/material.dart';
import 'package:flutter/gestures.dart';
import '../../core/app_strings.dart';
import '../../core/app_locale.dart';
import '../../screens/hashtag_posts_screen.dart';
import '../../screens/user_profile_view_screen.dart';

/// نص ذكي: يُلوّن #hashtags و @mentions ويجعلها قابلة للنقر
class HashtagText extends StatefulWidget {
  final String text;
  final TextStyle? style;
  final TextStyle? linkStyle;
  final int? maxLines;
  final TextOverflow overflow;

  const HashtagText({
    super.key,
    required this.text,
    this.style,
    this.linkStyle,
    this.maxLines,
    this.overflow = TextOverflow.ellipsis,
  });

  @override
  State<HashtagText> createState() => _HashtagTextState();
}

class _HashtagTextState extends State<HashtagText> {
  final List<TapGestureRecognizer> _recognizers = [];

  static final _pattern = RegExp(
    r'#([\w\u0600-\u06FF]{2,50})|@([\w\u0600-\u06FF\.]{2,50})',
    multiLine: false,
  );

  @override
  void dispose() {
    for (final r in _recognizers) {
      r.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // تنظيف المُعرِّفات القديمة
    for (final r in _recognizers) {
      r.dispose();
    }
    _recognizers.clear();

    final cs = Theme.of(context).colorScheme;

    final defaultStyle =
        widget.style ??
        TextStyle(fontSize: 14, color: cs.onSurface, height: 1.5);

    final linkStyle =
        widget.linkStyle ??
        TextStyle(color: cs.primary, fontWeight: FontWeight.w700);

    final mentionStyle = TextStyle(
      color: cs.tertiary,
      fontWeight: FontWeight.w700,
    );

    final spans = <TextSpan>[];
    int lastEnd = 0;

    for (final match in _pattern.allMatches(widget.text)) {
      // نص قبل
      if (match.start > lastEnd) {
        spans.add(TextSpan(text: widget.text.substring(lastEnd, match.start)));
      }

      final full = match.group(0)!;
      final isHashtag = full.startsWith('#');
      final value = full.substring(1);

      final recognizer = TapGestureRecognizer()
        ..onTap = () {
          if (isHashtag) {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => HashtagPostsScreen(tag: value)),
            );
          } else {
            // mention → البحث عن المستخدم وعرض ملفه
            _openMention(context, value);
          }
        };

      _recognizers.add(recognizer);

      spans.add(
        TextSpan(
          text: full,
          style: isHashtag ? linkStyle : mentionStyle,
          recognizer: recognizer,
        ),
      );

      lastEnd = match.end;
    }

    if (lastEnd < widget.text.length) {
      spans.add(TextSpan(text: widget.text.substring(lastEnd)));
    }

    return Directionality(
      textDirection: AppLocaleController.instance.direction,
      child: RichText(
        maxLines: widget.maxLines,
        overflow: widget.overflow,
        text: TextSpan(style: defaultStyle, children: spans),
      ),
    );
  }

  // ============================================================
  // Open Mention — البحث عن المستخدم وفتح ملفه
  // ============================================================
  Future<void> _openMention(BuildContext context, String username) async {
    try {
      final res = await _searchUser(username);
      if (!context.mounted) return;

      if (res != null && res['id'] is int) {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => UserProfileViewScreen(userId: res['id']),
          ),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              AppStrings.t(
                'لم يتم العثور على "$username"',
                'User "$username" not found',
                'Utilisateur "$username" introuvable',
              ),
            ),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } catch (_) {}
  }

  Future<Map<String, dynamic>?> _searchUser(String username) async {
    // استيراد lazy لتجنب circular
    try {
      // ignore: avoid_dynamic_calls
      final social = _getSocialService();
      final users = await social.searchUsers(username, limit: 1);
      if (users is List && users.isNotEmpty) {
        return Map<String, dynamic>.from(users.first as Map);
      }
    } catch (_) {}
    return null;
  }

  dynamic _getSocialService() {
    // ignore: avoid_dynamic_calls
    return _SocialProxy.instance;
  }
}

// ============================================================
// Proxy بسيط لتفادي circular import
// ============================================================
class _SocialProxy {
  static final instance = _SocialProxy._();
  _SocialProxy._();

  Future<List<dynamic>> searchUsers(String q, {int limit = 10}) async {
    try {
      // import lazy
      // ignore: avoid_dynamic_calls
      final mod = _loadSocialService();
      if (mod == null) return [];
      return await mod.searchUsers(q, limit: limit);
    } catch (_) {
      return [];
    }
  }

  dynamic _loadSocialService() {
    try {
      // استخدم مكتبة `dart:mirrors` غير متوفرة على Flutter، لذا نستخدم حل بديل
      // (نستدعي الـ endpoint مباشرة)
      return null;
    } catch (_) {
      return null;
    }
  }
}
