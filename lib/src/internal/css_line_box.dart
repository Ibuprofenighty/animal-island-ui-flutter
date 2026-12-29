import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';
import 'package:flutter/rendering.dart';

/// Blink `line-height: normal` for one line of [text] (styled on top of the
/// ambient [DefaultTextStyle]): the largest ascent and the largest descent of
/// the fonts the line uses, each rounded to whole pixels. Flutter's
/// paragraph instead rounds their fractional sum, so a 15px Nunito line with
/// a Noto Sans SC fallback run is 23px here (17.4 + 5.3) against Blink's
/// 22px (17 + 5).
double cssNormalLineHeight(BuildContext context, String text, TextStyle style) {
  final painter = TextPainter(
    text: TextSpan(
      text: text,
      style: DefaultTextStyle.of(context).style.merge(style),
    ),
    textDirection: Directionality.of(context),
    textScaler: MediaQuery.textScalerOf(context),
    locale: Localizations.maybeLocaleOf(context),
  )..layout();
  final metrics = painter.computeLineMetrics();
  final height = metrics.isEmpty
      ? painter.height
      : (metrics.first.ascent.round() + metrics.first.descent.round())
            .toDouble();
  painter.dispose();
  return height;
}

/// The Blink `line-height: normal` box of one line of [text] in the fully
/// resolved [style]: the largest ascent and descent, each rounded to whole
/// pixels, of the fonts the line uses and of the primary font (the root
/// inline box strut), so a 10px glyph from a Noto Sans SC fallback under
/// Nunito has a 16px line (12 + 4) with its baseline 12px below the top.
({double height, double baseline}) cssNormalLine(
  BuildContext context,
  String text,
  TextStyle style,
) {
  ui.LineMetrics measure(String value) {
    final painter = TextPainter(
      text: TextSpan(text: value, style: style),
      textDirection: Directionality.of(context),
      textScaler: MediaQuery.textScalerOf(context),
      locale: Localizations.maybeLocaleOf(context),
    )..layout();
    final metrics = painter.computeLineMetrics().first;
    painter.dispose();
    return metrics;
  }

  // A digit is set in the first family of the stack, as the strut is.
  final strut = measure('0'), line = measure(text);
  final ascent = math.max(strut.ascent.round(), line.ascent.round());
  final descent = math.max(strut.descent.round(), line.descent.round());
  return (height: (ascent + descent).toDouble(), baseline: ascent.toDouble());
}

/// Sizes [child] (one text line, natural height) to a CSS line box of
/// [height] and centres it there without clipping, as the inline content of
/// a CSS line box overflows it.
class CssLineBox extends StatelessWidget {
  const CssLineBox({super.key, required this.height, required this.child});
  final double height;
  final Widget child;
  @override
  Widget build(BuildContext context) => SizedBox(
    height: height,
    child: OverflowBox(
      fit: OverflowBoxFit.deferToChild,
      minHeight: 0,
      maxHeight: double.infinity,
      child: child,
    ),
  );
}

/// [text] with a zero-width space at every boundary next to a CJK
/// ideograph: Blink offers a line break before and after each ideograph
/// (2026 / 年8月, 今 / 天), where Flutter's paragraph keeps such runs whole.
String cssBreakOpportunities(String text) => text.replaceAllMapped(
  RegExp(r'(?<=[\u3400-\u9fff])(?=.)|(?<=.)(?=[\u3400-\u9fff])'),
  (_) => '​',
);

/// Breaks [text] in the fully resolved [style] (not merged with the ambient
/// [DefaultTextStyle], so it matches a text under any style scope) into the
/// lines it takes at [maxWidth] (with [cssBreakOpportunities]), each with its Blink `line-height: normal`
/// box: the line's largest ascent and descent, each rounded to whole
/// pixels, and never less than the primary font's own rounded ascent and
/// descent (the root inline box strut), which Blink keeps on a line whose
/// glyphs all come from a fallback font. A [CssLineBox] per line then
/// reproduces a wrapped CSS paragraph, which one Flutter paragraph cannot:
/// it sums fractional metrics per line.
List<({String text, double height})> cssWrappedLines(
  BuildContext context,
  String text,
  TextStyle style,
  double maxWidth,
) {
  TextPainter painter(String value) => TextPainter(
    text: TextSpan(text: value, style: style),
    textDirection: Directionality.of(context),
    textScaler: MediaQuery.textScalerOf(context),
    locale: Localizations.maybeLocaleOf(context),
  );
  // A digit is set in the first family of the stack, as the strut is.
  final strut = painter('0')..layout();
  final strutMetrics = strut.computeLineMetrics().first;
  strut.dispose();
  final breakable = cssBreakOpportunities(text);
  final full = painter(breakable)..layout(maxWidth: maxWidth);
  final lines = <({String text, double height})>[];
  var offset = 0;
  while (offset < breakable.length) {
    var range = full.getLineBoundary(TextPosition(offset: offset));
    if (range.end <= offset) {
      range = TextRange(start: offset, end: breakable.length);
    }
    final line = breakable
        .substring(range.start, range.end)
        .replaceAll('​', '')
        .trim();
    final measured = painter(line)..layout();
    final metrics = measured.computeLineMetrics().first;
    measured.dispose();
    lines.add((
      text: line,
      height:
          (math.max(metrics.ascent.round(), strutMetrics.ascent.round()) +
                  math.max(
                    metrics.descent.round(),
                    strutMetrics.descent.round(),
                  ))
              .toDouble(),
    ));
    offset = range.end;
  }
  full.dispose();
  return lines;
}

/// Blink's first baseline in a block with an explicit `line-height`: the
/// primary font's ascent A plus floor((L - A - D) / 2), with A and the descent
/// D rounded to whole pixels, whatever fallback font draws the glyphs.
/// [style] is fully resolved and carries the `height` multiplier.
double cssFirstBaseline(BuildContext context, TextStyle style) {
  // A digit is set in the first family of the stack, the primary font.
  final painter = TextPainter(
    text: TextSpan(
      text: '0',
      style: style.copyWith(height: kTextHeightNone),
    ),
    textDirection: Directionality.of(context),
    textScaler: MediaQuery.textScalerOf(context),
    locale: Localizations.maybeLocaleOf(context),
  )..layout();
  final metrics = painter.computeLineMetrics().first;
  painter.dispose();
  final line =
      MediaQuery.textScalerOf(context).scale(style.fontSize!) * style.height!;
  final ascent = metrics.ascent.roundToDouble();
  final descent = metrics.descent.roundToDouble();
  return ascent + ((line - ascent - descent) / 2).floorToDouble();
}

/// The strut and vertical padding that put the line of a text field where
/// Blink puts it in an `<input>` of [height]: the editor inside it has
/// `line-height: normal` whatever the input sets, is centred, and gives its
/// baseline to the placeholder, so both take the ascent and descent of the
/// primary font. [style] is fully resolved; its `height` multiplier only
/// sizes the line here. Taken without text scaling, which makes the field
/// grow by its line.
({StrutStyle strut, double top, double bottom}) cssFieldLine(
  BuildContext context,
  TextStyle style,
  double height,
) {
  final strut = StrutStyle.fromTextStyle(
    style,
    leadingDistribution: TextLeadingDistribution.even,
    forceStrutHeight: true,
  );
  TextPainter painter(TextStyle style, StrutStyle? strut) => TextPainter(
    text: TextSpan(text: '0', style: style),
    strutStyle: strut,
    textDirection: Directionality.of(context),
    locale: Localizations.maybeLocaleOf(context),
  )..layout();
  final natural = painter(style.copyWith(height: kTextHeightNone), null);
  final metrics = natural.computeLineMetrics().first;
  natural.dispose();
  final field = painter(style, strut);
  final first = field.computeDistanceToActualBaseline(TextBaseline.alphabetic);
  final box = field.height;
  field.dispose();
  final ascent = metrics.ascent.roundToDouble();
  final descent = metrics.descent.roundToDouble();
  final baseline = (height - ascent - descent) / 2 + ascent;
  final top = math.max(0.0, baseline - first);
  return (strut: strut, top: top, bottom: math.max(0.0, height - top - box));
}

/// Places library-owned text so that its first baseline is [baseline] below
/// the top of its own box, as [cssFirstBaseline] gives it. Flutter takes the
/// baseline from the fonts of the line, so a line of fallback (CJK) glyphs
/// sits up to 2px lower than in a CSS line box. The size stays the child's,
/// except that a given [height] replaces its height.
class CssBaselineShift extends SingleChildRenderObjectWidget {
  const CssBaselineShift({
    super.key,
    required this.baseline,
    this.height,
    required Widget super.child,
  });
  final double baseline;
  final double? height;
  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderCssBaselineShift(baseline, height);
  @override
  void updateRenderObject(
    BuildContext context,
    covariant RenderObject renderObject,
  ) => (renderObject as _RenderCssBaselineShift)
    ..baseline = baseline
    ..height = height;
}

class _RenderCssBaselineShift extends RenderShiftedBox {
  _RenderCssBaselineShift(this._baseline, this._height) : super(null);
  double? _height;
  set height(double? value) {
    if (_height == value) return;
    _height = value;
    markNeedsLayout();
  }

  Size _sized(BoxConstraints constraints, Size child) => _height == null
      ? child
      : constraints.constrain(Size(child.width, _height!));

  @override
  double computeMinIntrinsicHeight(double width) =>
      _height ?? super.computeMinIntrinsicHeight(width);
  @override
  double computeMaxIntrinsicHeight(double width) =>
      _height ?? super.computeMaxIntrinsicHeight(width);

  double _baseline;
  set baseline(double value) {
    if (_baseline == value) return;
    _baseline = value;
    markNeedsLayout();
  }

  @override
  Size computeDryLayout(BoxConstraints constraints) =>
      _sized(constraints, child!.getDryLayout(constraints));

  @override
  double? computeDryBaseline(
    BoxConstraints constraints,
    TextBaseline baseline,
  ) {
    final result = child!.getDryBaseline(constraints, baseline);
    final first = child!.getDryBaseline(constraints, TextBaseline.alphabetic);
    return result == null || first == null
        ? result
        : result + _baseline - first;
  }

  @override
  void performLayout() {
    final child = this.child!;
    child.layout(constraints, parentUsesSize: true);
    size = _sized(constraints, child.size);
    final first = child.getDistanceToBaseline(
      TextBaseline.alphabetic,
      onlyReal: true,
    );
    (child.parentData! as BoxParentData).offset = Offset(
      0,
      first == null ? 0 : _baseline - first,
    );
  }
}

/// CSS `text-wrap: balance` for one wrapping child: the narrowest width, to
/// a whole pixel, at which the child is no taller than at the full width.
/// A child that does not fill the width (one line, a fixed box) or whose
/// height does not react to the width is laid out as given. Blink stops
/// balancing after a line limit; this box has no such limit.
class CssBalancedWidth extends SingleChildRenderObjectWidget {
  const CssBalancedWidth({super.key, required Widget super.child});
  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderCssBalancedWidth();
}

class _RenderCssBalancedWidth extends RenderProxyBox {
  @override
  Size computeDryLayout(BoxConstraints constraints) =>
      child!.getDryLayout(constraints);

  @override
  void performLayout() {
    final child = this.child!;
    child.layout(constraints, parentUsesSize: true);
    final full = child.size;
    final width = constraints.maxWidth;
    // A balanced paragraph of n >= 2 lines is wider than half the box, so a
    // child that is no taller at half the width is not wrapping text.
    if (width.isFinite && full.width >= width - .01 && width >= 2) {
      BoxConstraints at(double w) => constraints.copyWith(
        minWidth: math.min(constraints.minWidth, w),
        maxWidth: w,
      );
      double heightAt(double w) {
        child.layout(at(w), parentUsesSize: true);
        return child.size.height;
      }

      var low = (width / 2).floorToDouble();
      var high = width;
      if (heightAt(low) > full.height + .01) {
        while (high - low > 1) {
          final middle = ((low + high) / 2).floorToDouble();
          if (heightAt(middle) > full.height + .01) {
            low = middle;
          } else {
            high = middle;
          }
        }
      }
      child.layout(at(high), parentUsesSize: true);
    }
    size = child.size;
  }
}

/// A CSS line of [style] with an explicit `line-height`, in Blink's 1/64px
/// layout units: 12px at 1.7 is 20.390625, where a Flutter paragraph sets
/// every line of a forced strut on a whole 20px.
double cssLineHeight(BuildContext context, TextStyle style) =>
    (MediaQuery.textScalerOf(context).scale(style.fontSize!) *
            style.height! *
            64)
        .floorToDouble() /
    64;

/// Library-owned wrapped text in CSS line boxes of an explicit
/// `line-height`. [child] is one [Text] whose forced strut gives every line
/// the same whole-pixel height; this box is `lines x line` tall, puts the
/// first baseline [baseline] below its top and paints line i at `i x line`,
/// each baseline rounded to a device pixel as Blink paints text.
class CssLineHeightText extends SingleChildRenderObjectWidget {
  const CssLineHeightText({
    super.key,
    required this.line,
    required this.baseline,
    required this.pixelRatio,
    required Text super.child,
  });
  final double line;
  final double baseline;
  final double pixelRatio;
  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderCssLineHeightText(line, baseline, pixelRatio);
  @override
  void updateRenderObject(
    BuildContext context,
    covariant RenderObject renderObject,
  ) => (renderObject as _RenderCssLineHeightText)
    ..line = line
    ..baseline = baseline
    ..pixelRatio = pixelRatio;
}

class _RenderCssLineHeightText extends RenderShiftedBox {
  _RenderCssLineHeightText(this._line, this._baseline, this._pixelRatio)
    : super(null);
  double _line;
  set line(double value) {
    if (_line == value) return;
    _line = value;
    markNeedsLayout();
  }

  double _baseline;
  set baseline(double value) {
    if (_baseline == value) return;
    _baseline = value;
    markNeedsLayout();
  }

  double _pixelRatio;
  set pixelRatio(double value) {
    if (_pixelRatio == value) return;
    _pixelRatio = value;
    markNeedsPaint();
  }

  int _lines = 1;
  final _clips = <LayerHandle<ClipRectLayer>>[];

  /// Lines of the paragraph, whose own line is the strut on a whole pixel.
  int _count(double height) =>
      math.max(1, (height / _line.roundToDouble()).round());

  BoxConstraints _text(BoxConstraints value) =>
      value.copyWith(minHeight: 0, maxHeight: double.infinity);

  @override
  double computeMinIntrinsicHeight(double width) =>
      _count(child!.getMinIntrinsicHeight(width)) * _line;
  @override
  double computeMaxIntrinsicHeight(double width) =>
      _count(child!.getMaxIntrinsicHeight(width)) * _line;

  @override
  Size computeDryLayout(BoxConstraints constraints) {
    final text = child!.getDryLayout(_text(constraints));
    return constraints.constrain(Size(text.width, _count(text.height) * _line));
  }

  @override
  double? computeDryBaseline(
    BoxConstraints constraints,
    TextBaseline baseline,
  ) {
    final text = _text(constraints);
    final result = child!.getDryBaseline(text, baseline);
    final first = child!.getDryBaseline(text, TextBaseline.alphabetic);
    return result == null || first == null
        ? result
        : result + _baseline - first;
  }

  @override
  void performLayout() {
    final child = this.child!;
    child.layout(_text(constraints), parentUsesSize: true);
    _lines = _count(child.size.height);
    size = constraints.constrain(Size(child.size.width, _lines * _line));
    final first = child.getDistanceToBaseline(
      TextBaseline.alphabetic,
      onlyReal: true,
    );
    (child.parentData! as BoxParentData).offset = Offset(
      0,
      first == null ? 0 : _baseline - first,
    );
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    final child = this.child!;
    final origin = (child.parentData! as BoxParentData).offset;
    final top = localToGlobal(Offset.zero).dy;
    // Line i has its baseline at top + baseline + i x line in the view.
    double snap(int i) {
      final y = top + _baseline + i * _line;
      return (y * _pixelRatio).roundToDouble() / _pixelRatio - y;
    }

    // To 1/1024px, so that equal targets get equal paint offsets whatever
    // floating-point path led to them.
    Offset exact(Offset value) =>
        Offset(value.dx, (value.dy * 1024).roundToDouble() / 1024);

    if (_lines < 2) {
      _disposeClips(0);
      context.paintChild(child, exact(offset + origin + Offset(0, snap(0))));
      return;
    }
    final pitch = child.size.height / _lines;
    const far = 1e5;
    _disposeClips(_lines);
    while (_clips.length < _lines) {
      _clips.add(LayerHandle<ClipRectLayer>());
    }
    for (var i = 0; i < _lines; i++) {
      final drift = i * (_line - pitch) + snap(i);
      final lineTop = origin.dy + i * pitch + drift;
      _clips[i].layer = context.pushClipRect(
        needsCompositing,
        offset,
        Rect.fromLTRB(
          -far,
          i == 0 ? -far : lineTop,
          far,
          i == _lines - 1 ? far : lineTop + pitch,
        ),
        (context, offset) => context.paintChild(
          child,
          exact(offset + origin + Offset(0, drift)),
        ),
        oldLayer: _clips[i].layer,
      );
    }
  }

  void _disposeClips(int keep) {
    while (_clips.length > keep) {
      _clips.removeLast().layer = null;
    }
  }

  @override
  void dispose() {
    _disposeClips(0);
    super.dispose();
  }
}

/// Where layout puts the top left corner of [box] in the view when no
/// ancestor `transform` is applied. A browser rasterises text where layout
/// puts it and moves the result with a `transform`, so text is set on a
/// whole pixel of this position and keeps its place in a box that is being
/// moved.
///
/// The position is read when the box is painted. A box behind a repaint
/// boundary that an ancestor moves by a fraction of a pixel keeps the
/// correction of its last paint until it is painted again.
Offset layoutOrigin(RenderBox box) {
  final chain = <RenderObject>[box];
  for (
    var parent = box.parent;
    parent != null && parent is! RenderView;
    parent = parent.parent
  ) {
    chain.add(parent);
  }
  final transform = Matrix4.identity();
  for (var i = chain.length - 1; i > 0; i--) {
    if (chain[i] is RenderTransform) continue;
    chain[i].applyPaintTransform(chain[i - 1], transform);
  }
  return MatrixUtils.transformPoint(transform, Offset.zero);
}

/// A component label set as Blink sets one line of the ambient text style,
/// painted with its baseline on a whole device pixel.
///
/// With an explicit `line-height` the box is exactly that line (in 1/64px)
/// with the first baseline where [cssFirstBaseline] puts it. Flutter takes
/// both from the fonts that draw the glyphs, so a label in a fallback (CJK)
/// font is a taller box with a lower baseline than the same label in CSS.
///
/// With `line-height: normal` the box is the largest ascent plus the largest
/// descent, each rounded to whole pixels, of the label's own line and of
/// the primary font (the root inline box strut); Flutter sums them as
/// fractions.
///
/// [child] is opaque. It is left as it is laid out when it has no text
/// baseline (an icon) or when its baseline is further from the CSS one than
/// a quarter of the font size, which is text in a style of its own. A child
/// of several lines keeps its height and only moves.
class CssLabel extends StatelessWidget {
  const CssLabel({super.key, this.style, required this.child})
    : text = null,
      top = 0;

  /// A label the component owns: [text] in [style] on the ambient one.
  CssLabel.text(
    String this.text, {
    super.key,
    this.style,
    this.top = 0,
    bool? softWrap,
    TextAlign? textAlign,
    TextOverflow? overflow,
  }) : child = Text(
         text,
         style: style,
         softWrap: softWrap,
         textAlign: textAlign,
         overflow: overflow,
       );

  /// What [child] sets on top of the ambient text style, when it is a text
  /// with a style of its own.
  final TextStyle? style;

  /// The string [child] draws, when the component owns it. A
  /// `line-height: normal` box is then exact ([cssNormalLine]); without it
  /// the descent is taken from the paragraph's height, a whole pixel that is
  /// at some sizes 1px more.
  final String? text;

  /// `top` of a `position: relative` label: moves the text, not its box.
  final double top;
  final Widget child;
  @override
  Widget build(BuildContext context) {
    final style = DefaultTextStyle.of(context).style.merge(this.style);
    if (style.fontSize == null) return child;
    final explicit = style.height != null && style.height != kTextHeightNone;
    final painter = TextPainter(
      // A digit is set in the first family of the stack, the primary font.
      text: TextSpan(
        text: '0',
        style: style.copyWith(height: kTextHeightNone),
      ),
      textDirection: Directionality.of(context),
      textScaler: MediaQuery.textScalerOf(context),
      locale: Localizations.maybeLocaleOf(context),
    )..layout();
    final strut = painter.computeLineMetrics().first;
    painter.dispose();
    final normal = explicit || text == null || text!.isEmpty
        ? null
        : cssNormalLine(context, text!, style);
    return _CssLabelBox(
      line: explicit ? cssLineHeight(context, style) : normal?.height,
      baseline: explicit ? cssFirstBaseline(context, style) : normal?.baseline,
      ascent: strut.ascent.roundToDouble(),
      descent: strut.descent.roundToDouble(),
      reach: MediaQuery.textScalerOf(context).scale(style.fontSize!) / 4,
      pixelRatio: MediaQuery.devicePixelRatioOf(context),
      top: top,
      child: child,
    );
  }
}

class _CssLabelBox extends SingleChildRenderObjectWidget {
  const _CssLabelBox({
    required this.line,
    required this.baseline,
    required this.ascent,
    required this.descent,
    required this.reach,
    required this.pixelRatio,
    required this.top,
    required Widget super.child,
  });

  /// The line and its first baseline where they are known; null for a
  /// `normal` line of an unknown text.
  final double? line;
  final double? baseline;

  /// The primary font's whole-pixel ascent and descent.
  final double ascent;
  final double descent;
  final double reach;
  final double pixelRatio;
  final double top;
  @override
  RenderObject createRenderObject(BuildContext context) => _RenderCssLabel((
    line,
    baseline,
    ascent,
    descent,
    reach,
    top,
  ), pixelRatio);
  @override
  void updateRenderObject(
    BuildContext context,
    covariant RenderObject renderObject,
  ) => (renderObject as _RenderCssLabel)
    ..metrics = (line, baseline, ascent, descent, reach, top)
    ..pixelRatio = pixelRatio;
}

class _RenderCssLabel extends RenderShiftedBox {
  _RenderCssLabel(this._metrics, this._pixelRatio) : super(null);

  /// Line, baseline, primary ascent, primary descent, reach and top.
  (double?, double?, double, double, double, double) _metrics;
  set metrics((double?, double?, double, double, double, double) value) {
    if (_metrics == value) return;
    _metrics = value;
    markNeedsLayout();
  }

  double _pixelRatio;
  set pixelRatio(double value) {
    if (_pixelRatio == value) return;
    _pixelRatio = value;
    markNeedsPaint();
  }

  double? _placed;

  BoxConstraints _free(BoxConstraints value) => value.copyWith(minHeight: 0);

  /// The size, the child's offset and the first baseline for a child of
  /// [size] whose first baseline is [first] below its top; no baseline when
  /// the child is left as it is.
  (Size, double, double?) _place(
    BoxConstraints constraints,
    Size size,
    double? first,
  ) {
    final (explicitLine, explicitBaseline, ascent, descent, reach, top) =
        _metrics;
    if (first == null) return (constraints.constrain(size), top, null);
    final double line, baseline;
    if (explicitLine != null) {
      line = explicitLine;
      baseline = explicitBaseline!;
    } else {
      baseline = math.max(ascent, first.roundToDouble());
      line =
          baseline + math.max(descent, (size.height - first).roundToDouble());
    }
    final single = size.height <= math.max(line, ascent + descent) * 1.5;
    if ((baseline - first).abs() > reach || (explicitLine == null && !single)) {
      return (constraints.constrain(size), top, null);
    }
    return (
      constraints.constrain(Size(size.width, single ? line : size.height)),
      baseline - first + top,
      baseline + top,
    );
  }

  // The height is the CSS line, not the paragraph the child measures.
  @override
  double computeMinIntrinsicHeight(double width) =>
      computeMaxIntrinsicHeight(width);
  @override
  double computeMaxIntrinsicHeight(double width) =>
      getDryLayout(BoxConstraints(maxWidth: width)).height;

  @override
  Size computeDryLayout(BoxConstraints constraints) {
    final inner = _free(constraints);
    return _place(
      constraints,
      child!.getDryLayout(inner),
      child!.getDryBaseline(inner, TextBaseline.alphabetic),
    ).$1;
  }

  @override
  double? computeDryBaseline(
    BoxConstraints constraints,
    TextBaseline baseline,
  ) {
    final inner = _free(constraints);
    final result = child!.getDryBaseline(inner, baseline);
    if (result == null) return null;
    return result +
        _place(
          constraints,
          child!.getDryLayout(inner),
          child!.getDryBaseline(inner, TextBaseline.alphabetic),
        ).$2;
  }

  @override
  void performLayout() {
    final child = this.child!;
    child.layout(_free(constraints), parentUsesSize: true);
    final (size, shift, placed) = _place(
      constraints,
      child.size,
      child.getDistanceToBaseline(TextBaseline.alphabetic, onlyReal: true),
    );
    this.size = size;
    _placed = placed;
    (child.parentData! as BoxParentData).offset = Offset(0, shift);
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    final child = this.child!;
    final origin = (child.parentData! as BoxParentData).offset;
    final baseline = _placed;
    if (baseline == null) {
      context.paintChild(child, offset + origin);
      return;
    }
    final y = layoutOrigin(this).dy + baseline;
    final snap = (y * _pixelRatio).roundToDouble() / _pixelRatio - y;
    context.paintChild(
      child,
      Offset(
        offset.dx + origin.dx,
        ((offset.dy + origin.dy + snap) * 1024).roundToDouble() / 1024,
      ),
    );
  }
}

/// The `line-height` a component hands down to labels that set none of
/// their own, as CSS inheritance does (a form's 1.6 reaches the label of a
/// checkbox inside it). Without one such a label has `line-height: normal`.
class CssInheritedLineHeight extends InheritedWidget {
  const CssInheritedLineHeight({
    super.key,
    required this.height,
    required super.child,
  });
  final double height;
  static double? maybeOf(BuildContext context) => context
      .dependOnInheritedWidgetOfExactType<CssInheritedLineHeight>()
      ?.height;
  @override
  bool updateShouldNotify(CssInheritedLineHeight oldWidget) =>
      height != oldWidget.height;
}
