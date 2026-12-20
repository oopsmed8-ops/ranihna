import 'package:flutter/material.dart';

/// بديل مباشر (Drop-in) لـ [Row] يمنع ظهور الشريط الأصفر/الأسود
/// "RIGHT OVERFLOWED BY xx PIXELS" عندما تكون النصوص أطول من المتاح
/// (ترجمات طويلة مثل الفرنسية، أسماء مستخدمين، إيموجي، خط كبير...).
///
/// آلية العمل (بدون LayoutBuilder حتى يعمل داخل AlertDialog و IntrinsicHeight):
///  - كل [Text] مباشر في الصف يُلفّ بـ [Flexible] (loose) داخل Row بحجم min،
///    وهذا آمن دائماً في Flutter حتى لو كان العرض غير محدود.
///  - الـ Row الأصلي ذو الحجم max يُحاكى بـ [Align] (يملأ العرض المتاح عند
///    وجوده ويتقلص عند عدمه) فلا يتغير الشكل.
///  - إذا كان في الصف عناصر مرنة أصلاً (Expanded/Flexible/Spacer) أو كانت
///    المحاذاة spaceBetween/spaceAround/spaceEvenly يتصرف كـ [Row] تماماً.
///  - عند وجود أكثر من نص يُوزَّع المتاح بنسبة طول كل نص حتى لا يُقتطع نص
///    قصير بلا داعٍ. وإذا كان النص يتسع فلا يتغير شيء في الشكل.
class SafeRow extends StatelessWidget {
  const SafeRow({
    super.key,
    this.mainAxisAlignment = MainAxisAlignment.start,
    this.mainAxisSize = MainAxisSize.max,
    this.crossAxisAlignment = CrossAxisAlignment.center,
    this.textDirection,
    this.verticalDirection = VerticalDirection.down,
    this.textBaseline,
    this.children = const <Widget>[],
  });

  final MainAxisAlignment mainAxisAlignment;
  final MainAxisSize mainAxisSize;
  final CrossAxisAlignment crossAxisAlignment;
  final TextDirection? textDirection;
  final VerticalDirection verticalDirection;
  final TextBaseline? textBaseline;
  final List<Widget> children;

  static bool _isFlex(Widget w) =>
      w is Expanded || w is Flexible || w is Spacer;

  Row _row(List<Widget> kids, {MainAxisSize? size, MainAxisAlignment? align}) =>
      Row(
        mainAxisAlignment: align ?? mainAxisAlignment,
        mainAxisSize: size ?? mainAxisSize,
        crossAxisAlignment: crossAxisAlignment,
        textDirection: textDirection,
        verticalDirection: verticalDirection,
        textBaseline: textBaseline,
        children: kids,
      );

  /// نسخة من [Text] بسطر واحد + نقاط إذا لم يحدد المطوّر ذلك بنفسه.
  static Widget _flexText(Text t, int flex) {
    final bool keepAsIs = t.maxLines != null || t.overflow != null;
    final Text safe = keepAsIs
        ? t
        : (t.textSpan != null
              ? Text.rich(
                  t.textSpan!,
                  key: t.key,
                  style: t.style,
                  strutStyle: t.strutStyle,
                  textAlign: t.textAlign,
                  textDirection: t.textDirection,
                  locale: t.locale,
                  softWrap: t.softWrap,
                  overflow: TextOverflow.ellipsis,
                  textScaler: t.textScaler,
                  maxLines: 1,
                  semanticsLabel: t.semanticsLabel,
                  textWidthBasis: t.textWidthBasis,
                  textHeightBehavior: t.textHeightBehavior,
                  selectionColor: t.selectionColor,
                )
              : Text(
                  t.data ?? '',
                  key: t.key,
                  style: t.style,
                  strutStyle: t.strutStyle,
                  textAlign: t.textAlign,
                  textDirection: t.textDirection,
                  locale: t.locale,
                  softWrap: t.softWrap,
                  overflow: TextOverflow.ellipsis,
                  textScaler: t.textScaler,
                  maxLines: 1,
                  semanticsLabel: t.semanticsLabel,
                  textWidthBasis: t.textWidthBasis,
                  textHeightBehavior: t.textHeightBehavior,
                  selectionColor: t.selectionColor,
                ));
    return Flexible(flex: flex, child: safe);
  }

  /// يلفّ النصوص المباشرة داخل مجموعة بـ Flexible (انظر _flexText).
  static List<Widget> _wrapTexts(List<Widget> group) {
    final textCount = group.whereType<Text>().length;
    return group.map((w) {
      if (w is! Text) return w;
      if (textCount == 1) return _flexText(w, 1);
      final len = (w.data ?? w.textSpan?.toPlainText() ?? '').length;
      return _flexText(w, len < 1 ? 1 : len);
    }).toList();
  }

  static int _weight(List<Widget> group) {
    var n = 0;
    for (final w in group) {
      if (w is Text) n += (w.data ?? w.textSpan?.toPlainText() ?? '').length;
    }
    return n < 1 ? 1 : n;
  }

  /// صف من الشكل: [مجموعة يسار] Spacer [مجموعة يمين]
  /// يُحوَّل إلى spaceBetween مع مجموعتين؛ المجموعة التي تحتوي نصاً تنكمش
  /// عند الضيق، والتي لا تحتويه (أزرار/أيقونات) تبقى بحجمها.
  Widget _buildSpacerRow(int idx) {
    final left = children.sublist(0, idx);
    final right = children.sublist(idx + 1);
    final leftHasText = left.any((w) => w is Text);
    final rightHasText = right.any((w) => w is Text);

    Widget group(List<Widget> g, bool hasText, int flex) {
      final inner = _row(
        hasText ? _wrapTexts(g) : g,
        size: MainAxisSize.min,
        align: MainAxisAlignment.start,
      );
      return hasText ? Flexible(flex: flex, child: inner) : inner;
    }

    final kids = <Widget>[
      if (left.isNotEmpty) group(left, leftHasText, _weight(left)),
      if (right.isNotEmpty) group(right, rightHasText, _weight(right)),
    ];
    final align = left.isEmpty
        ? MainAxisAlignment.end
        : (right.isEmpty
              ? MainAxisAlignment.start
              : MainAxisAlignment.spaceBetween);
    return _row(kids, align: align);
  }

  @override
  Widget build(BuildContext context) {
    if (children.isEmpty) return _row(children);

    // حالة: Spacer واحد فقط ولا عناصر مرنة أخرى.
    final spacerIdx = children.indexWhere((w) => w is Spacer);
    if (spacerIdx >= 0) {
      final flexCount = children.where(_isFlex).length;
      final hasText = children.any((w) => w is Text);
      if (flexCount == 1 && hasText && mainAxisSize == MainAxisSize.max) {
        return _buildSpacerRow(spacerIdx);
      }
      return _row(children);
    }

    if (children.any(_isFlex)) return _row(children);

    final textCount = children.whereType<Text>().length;
    if (textCount == 0) return _row(children);

    final kids = children.map((w) {
      if (w is! Text) return w;
      if (textCount == 1) return _flexText(w, 1);
      final len = (w.data ?? w.textSpan?.toPlainText() ?? '').length;
      return _flexText(w, len < 1 ? 1 : len);
    }).toList();

    if (mainAxisSize == MainAxisSize.min) return _row(kids);

    // محاكاة Row(max) بـ Align + Row(min): نفس الشكل بالضبط، لكن الآمن للفيض.
    final AlignmentGeometry? alignment = switch (mainAxisAlignment) {
      MainAxisAlignment.start => AlignmentDirectional.centerStart,
      MainAxisAlignment.center => AlignmentDirectional.center,
      MainAxisAlignment.end => AlignmentDirectional.centerEnd,
      _ => null,
    };
    // spaceBetween/Around/Evenly لا يمكن محاكاتها: نتركها Row عادياً.
    if (alignment == null) return _row(children);

    return Align(
      alignment: alignment,
      heightFactor: 1,
      child: _row(kids, size: MainAxisSize.min, align: MainAxisAlignment.start),
    );
  }
}
