import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:animal_island_ui/animal_island_ui.dart';

import 'palette.dart';
import 'static_paint.dart';
import 'theme.dart';
import 'reference_source_link.dart';

class StoryPanel extends StatelessWidget {
  const StoryPanel({
    super.key,
    required this.title,
    this.tags = const [],
    this.heading,
    this.dashed = false,
    required this.children,
  });
  final String title;
  final List<String> tags;
  final Widget? heading;

  /// Reference `Section dashed`: the same 1px `#e8e2d6` border, dashed.
  final bool dashed;
  final List<Widget> children;
  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.only(bottom: 36),
    decoration: BoxDecoration(
      color: GalleryPalette.demoSurface,
      border: dashed ? null : Border.all(color: GalleryPalette.rule),
      borderRadius: BorderRadius.circular(12),
    ),
    child: _DashedOutline(
      painter: dashed
          ? const IslandDashedBorderPainter(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.all(Radius.circular(12)),
              ),
              color: GalleryPalette.rule,
              dash: 3,
              gap: 3,
            )
          : null,
      child: Padding(
        // The solid Border inset its 1px; the dashed stroke keeps that box.
        padding: EdgeInsets.all(dashed ? 25 : 24),
        child: _panelBody(),
      ),
    ),
  );

  Widget _panelBody() => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      if (heading != null)
        heading!
      else
        Builder(
          builder: (context) {
            final headingChildren = [
              Text(
                title,
                strutStyle: galleryTextLine(title, 18),
                style: const TextStyle(
                  fontSize: 18,
                  height: 1.333333,
                  letterSpacing: 0,
                  fontWeight: FontWeight.w600,
                  color: GalleryPalette.storyInk,
                ),
              ),
              for (final label in tags)
                IslandTag(
                  size: IslandSize.small,
                  variant: IslandTagVariant.soft,
                  child: Text(label),
                ),
            ];
            return storyRow(
              headingChildren,
              align: WrapCrossAlignment.center,
              spacing: 8,
              runSpacing: 8,
            );
          },
        ),
      ..._collapseMargins(children),
    ],
  );

  /// CSS margin collapsing between adjacent blocks of the panel body: a code
  /// block's trailing 16px margin and the next block's leading margin give
  /// the larger of the two, not their sum (24 before an API table, 16 before
  /// a section title without a margin, 16 inside the panel padding when the
  /// code block is last).
  static List<Widget> _collapseMargins(List<Widget> blocks) => [
    for (final (index, block) in blocks.indexed)
      if (block is StoryCode && index + 1 < blocks.length)
        switch (blocks[index + 1]) {
          StoryApi() => block._withSpaceAfter(StoryApi.spaceBefore),
          StoryLabel(:final spaceBefore) ||
          StoryCode(:final spaceBefore) => block._withSpaceAfter(spaceBefore),
          _ => block,
        }
      else
        block,
  ];
}

/// `galleryNormalLine(14)` as a constant: a 21px line with its baseline 16px
/// below the top (Nunito 1.011 / .353, rounded CJK ascent 16 and Nunito
/// descent 5).
const storyCaptionStrut = StrutStyle(
  fontFamily: 'Nunito',
  fontSize: _captionStrutSize,
  height: 21 / _captionStrutSize,
  leadingDistribution: TextLeadingDistribution.even,
  forceStrutHeight: true,
);
const _captionStrutSize = 2 * (16 - 21 / 2) / (1.011 - .353);

class StoryLabel extends StatelessWidget {
  const StoryLabel(
    this.text, {
    super.key,
    this.spaceBefore = 20,
    this.spaceAfter = 20,
    this.lineHeight,
    this.strutStyle,
    this.links = const {},
    this.code = const {},
  });
  final double spaceBefore, spaceAfter;
  final double? lineHeight;
  final StrutStyle? strutStyle;
  final String text;

  /// Reference `<a>` runs inside the label: each key is the first occurrence
  /// of its link text in [text], each value the URL it opens.
  final Map<String, String> links;

  /// Reference inline `<code>` runs inside the label: the first occurrence of
  /// each entry in [text] uses the library code font in the label's colour.
  final Set<String> code;
  @override
  Widget build(BuildContext context) {
    final style = TextStyle(
      fontSize: 14,
      fontWeight: FontWeight.w500,
      height: lineHeight ?? kTextHeightNone,
      color: IslandTokens.light.muted,
    );
    // The browser's line for the caption: the given `line-height`, or
    // `normal` with or without a glyph from the CJK fallback font.
    final strut =
        strutStyle ??
        galleryTextLine(text, 14, lineHeight == null ? null : 14 * lineHeight!);
    return Padding(
      padding: EdgeInsets.only(top: spaceBefore, bottom: spaceAfter),
      child: links.isEmpty && code.isEmpty
          ? Text(text, strutStyle: strut, style: style)
          : Text.rich(
              TextSpan(children: _inlineSpans(context, style)),
              strutStyle: strut,
              style: style,
            ),
    );
  }

  List<InlineSpan> _inlineSpans(BuildContext context, TextStyle style) {
    final runs = <(int, String, String?)>[
      for (final link in links.entries)
        if (text.indexOf(link.key) case final start when start >= 0)
          (start, link.key, link.value),
      for (final run in code)
        if (text.indexOf(run) case final start when start >= 0)
          (start, run, null),
    ]..sort((a, b) => a.$1.compareTo(b.$1));
    // Browser `<code>` inherits the label size through the UA monospace
    // default, which Chromium scales by 13/16.
    final codeStyle = TextStyle(
      fontSize: style.fontSize! * 13 / 16,
      fontFamily: IslandTheme.codeFontFamily,
      // The span names the weight it would inherit: skwasm draws a variable
      // face from its default weight when a child span only inherits one.
      fontWeight: style.fontWeight,
      fontFamilyFallback: DefaultTextStyle.of(context).style.fontFamilyFallback,
    );
    final spans = <InlineSpan>[];
    var offset = 0;
    for (final (start, label, url) in runs) {
      if (start < offset) continue;
      if (start > offset)
        spans.add(TextSpan(text: text.substring(offset, start)));
      spans.add(
        url == null
            ? TextSpan(text: label, style: codeStyle)
            : WidgetSpan(
                alignment: PlaceholderAlignment.baseline,
                baseline: TextBaseline.alphabetic,
                child: _StoryLink(label, url, style),
              ),
      );
      offset = start + label.length;
    }
    if (offset < text.length) spans.add(TextSpan(text: text.substring(offset)));
    return spans;
  }
}

/// Reference demo anchor: `#725d42`, underlined, opens in a new tab.
class _StoryLink extends StatefulWidget {
  const _StoryLink(this.text, this.url, this.style);
  final String text, url;
  final TextStyle style;
  @override
  State<_StoryLink> createState() => _StoryLinkState();
}

class _StoryLinkState extends State<_StoryLink> {
  bool focused = false;
  void open() => openExternalUrl(widget.url);
  @override
  Widget build(BuildContext context) => FocusableActionDetector(
    mouseCursor: SystemMouseCursors.click,
    onShowFocusHighlight: (value) => setState(() => focused = value),
    actions: {
      ActivateIntent: CallbackAction<ActivateIntent>(
        onInvoke: (_) {
          open();
          return null;
        },
      ),
    },
    child: Semantics(
      link: true,
      linkUrl: Uri.tryParse(widget.url),
      child: GestureDetector(
        onTap: open,
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(4),
            border: Border.all(
              color: focused ? IslandTokens.light.focus : Colors.transparent,
              width: 2,
            ),
          ),
          child: Text(
            widget.text,
            style: widget.style.copyWith(
              color: GalleryPalette.storyInk,
              decoration: TextDecoration.underline,
              decorationColor: GalleryPalette.storyInk,
            ),
          ),
        ),
      ),
    ),
  );
}

/// Explicit plain-text leaf for reference content in CSS line boxes: the
/// `line-height` its style carries, or `normal` when it carries none.
/// Typography stays with the enclosing component; no opaque child is inspected.
class StoryText extends StatelessWidget {
  const StoryText(
    this.text, {
    super.key,
    this.style,
    this.strutStyle,
    this.semanticLabel,
    this.inlinePadding = 0,
    this.maxLines,
    this.textAlign,
    this.underline,
  });
  final String text;

  /// What the text sets on top of the ambient style.
  final TextStyle? style;

  /// The `line-height: normal` line of a text whose fonts are not the
  /// Gallery's own ([galleryNormalLine] with the metrics of its font).
  final StrutStyle? strutStyle;

  /// Colour of an underline with the reference `text-underline-offset: 4px`,
  /// which a Flutter text decoration cannot place.
  final Color? underline;
  final String? semanticLabel;
  final double inlinePadding;
  final int? maxLines;
  final TextAlign? textAlign;

  @override
  Widget build(BuildContext context) {
    final style = DefaultTextStyle.of(context).style.merge(this.style);
    final explicit = style.height != null && style.height != kTextHeightNone;
    final strut = explicit
        ? StrutStyle.fromTextStyle(style, forceStrutHeight: true)
        : strutStyle ?? galleryTextLine(text, style.fontSize!);
    final span = TextSpan(
      style: style,
      text: inlinePadding == 0 ? text : null,
      children: inlinePadding == 0
          ? null
          : [
              WidgetSpan(child: SizedBox(width: inlinePadding)),
              TextSpan(text: text),
              WidgetSpan(child: SizedBox(width: inlinePadding)),
            ],
    );
    return _StoryLineBox(
      metrics: (
        span: span,
        underline: underline,
        maxLines: maxLines,
        style: style,
        strut: strut,
        scaler: MediaQuery.textScalerOf(context),
        pixelRatio: MediaQuery.devicePixelRatioOf(context),
        direction: Directionality.of(context),
        locale: Localizations.maybeLocaleOf(context),
        placeholders: inlinePadding == 0
            ? const []
            : [
                for (var i = 0; i < 2; i++)
                  PlaceholderDimensions(
                    size: Size(inlinePadding, 0),
                    alignment: PlaceholderAlignment.bottom,
                  ),
              ],
      ),
      child: Text.rich(
        span,
        style: style,
        semanticsLabel: semanticLabel,
        strutStyle: strut,
        maxLines: maxLines,
        textAlign: textAlign,
        overflow: maxLines == null ? TextOverflow.clip : TextOverflow.ellipsis,
      ),
    );
  }
}

typedef _StoryMetrics = ({
  InlineSpan span,
  Color? underline,
  int? maxLines,
  List<PlaceholderDimensions> placeholders,
  TextStyle style,
  StrutStyle strut,
  TextScaler scaler,
  double pixelRatio,
  TextDirection direction,
  Locale? locale,
});

// An explicit plain-text leaf can report intrinsic widths to Table while keeping
// Chromium's fractional line boxes. It never examines caller-owned widgets.
//
// Blink sets a block with an explicit `line-height` L as lines of exactly L
// (in 1/64px) and puts each baseline at the primary font's ascent A plus
// floor((L - A - D) / 2), with A and descent D rounded to whole pixels: only
// the ascent half of the leading is floored (CalculateLeadingSpace in
// Blink's inline layout). Flutter's paragraph rounds every line to whole
// pixels (a 13px / 1.8 line is 23, not 23.4) and splits the leading over the
// fractional metrics, so its first baseline sits up to 1px lower and each
// further line drifts by L - round(L). This box puts the first baseline where
// Blink does and paints every further line at its own CSS offset. Blink also
// paints each line with its baseline on a whole device pixel, wherever the
// fractional boxes above have pushed the block; so does this box.
class _StoryLineBox extends SingleChildRenderObjectWidget {
  const _StoryLineBox({required this.metrics, required super.child});
  final _StoryMetrics metrics;
  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderStoryLineBox(metrics);
  @override
  void updateRenderObject(BuildContext context, _RenderStoryLineBox object) {
    object.metrics = metrics;
  }
}

class _RenderStoryLineBox extends RenderShiftedBox {
  _RenderStoryLineBox(this._metrics) : super(null);
  _StoryMetrics _metrics;
  set metrics(_StoryMetrics value) {
    if (_metrics == value) return;
    _metrics = value;
    _baseline = null;
    markNeedsLayout();
  }

  void _fontsChanged() => _baseline = null;

  @override
  void attach(PipelineOwner owner) {
    super.attach(owner);
    PaintingBinding.instance.systemFonts.addListener(_fontsChanged);
  }

  @override
  void detach() {
    PaintingBinding.instance.systemFonts.removeListener(_fontsChanged);
    super.detach();
  }

  int _lines = 1;
  List<(double, double)> _spans = const [];
  final _clips = <LayerHandle<ClipRectLayer>>[];

  bool get _normal {
    final height = _metrics.style.height;
    return height == null || height == kTextHeightNone;
  }

  double get line {
    final m = _metrics;
    // `line-height: normal` is the whole-pixel line of the strut.
    if (_normal) {
      return (m.scaler.scale(m.strut.fontSize!) * m.strut.height!)
          .roundToDouble();
    }
    return (m.scaler.scale(m.style.fontSize!) * m.style.height! * 64).floor() /
        64;
  }

  int lineCount(double width) => lineSpans(width).length;

  /// Left edge and width of every line.
  List<(double, double)> lineSpans(double width) {
    final m = _metrics;
    final painter =
        TextPainter(
            text: m.span,
            maxLines: m.maxLines,
            ellipsis: m.maxLines == null ? null : '…',
            textDirection: m.direction,
            textScaler: m.scaler,
            strutStyle: m.strut,
            locale: m.locale,
          )
          ..setPlaceholderDimensions(m.placeholders)
          ..layout(maxWidth: width);
    final spans = [
      for (final line in painter.computeLineMetrics()) (line.left, line.width),
    ];
    painter.dispose();
    return spans;
  }

  double lineHeight(double width) => line * lineCount(width);

  /// Blink's first baseline below the top of the box. Measured once for the
  /// metrics and the loaded fonts: every paint and every line asks for it.
  double get baseline => _baseline ??= _measureBaseline();
  double? _baseline;

  double _measureBaseline() {
    final m = _metrics;
    // A digit is set in the first family of the stack, the primary font.
    final painter = TextPainter(
      text: TextSpan(
        text: '0',
        style: m.style.copyWith(height: kTextHeightNone),
      ),
      strutStyle: _normal ? m.strut : null,
      textDirection: m.direction,
      textScaler: m.scaler,
      locale: m.locale,
    )..layout();
    final metrics = painter.computeLineMetrics().first;
    painter.dispose();
    if (_normal) return metrics.baseline.roundToDouble();
    final ascent = metrics.ascent.roundToDouble();
    final descent = metrics.descent.roundToDouble();
    return ascent + ((line - ascent - descent) / 2).floorToDouble();
  }

  BoxConstraints textConstraints(BoxConstraints value) =>
      value.copyWith(minHeight: 0, maxHeight: double.infinity);
  @override
  double computeMinIntrinsicHeight(double width) => lineHeight(width);
  @override
  double computeMaxIntrinsicHeight(double width) => lineHeight(width);
  @override
  Size computeDryLayout(BoxConstraints constraints) {
    final actual = child!.getDryLayout(textConstraints(constraints));
    return constraints.constrain(Size(actual.width, lineHeight(actual.width)));
  }

  @override
  double? computeDryBaseline(
    BoxConstraints constraints,
    TextBaseline baseline,
  ) {
    final textBox = textConstraints(constraints);
    final result = child!.getDryBaseline(textBox, baseline);
    final alphabetic = child!.getDryBaseline(textBox, TextBaseline.alphabetic);
    return result == null || alphabetic == null
        ? null
        : result + this.baseline - alphabetic;
  }

  /// To 1/1024px, so that equal targets get equal offsets whatever
  /// floating-point path led to them, and a half pixel is one.
  static double _settle(double value) => (value * 1024).roundToDouble() / 1024;

  @override
  void performLayout() {
    final child = this.child!;
    child.layout(textConstraints(constraints), parentUsesSize: true);
    _spans = lineSpans(child.size.width);
    _lines = _spans.length;
    size = constraints.constrain(Size(child.size.width, line * _lines));
    final first = child.getDistanceToBaseline(
      TextBaseline.alphabetic,
      onlyReal: true,
    );
    (child.parentData! as BoxParentData).offset = Offset(
      0,
      first == null
          ? (size.height - child.size.height) / 2
          // A whole-pixel line keeps whole-pixel edges.
          : _normal
          ? _settle(baseline - first)
          : baseline - first,
    );
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    final child = this.child!;
    final origin = (child.parentData! as BoxParentData).offset;
    // The box's own top in the view; line i has its baseline at
    // top + baseline + i * line, which Blink rounds to a device pixel.
    final top = localToGlobal(Offset.zero).dy;
    final ratio = _metrics.pixelRatio;
    Offset exact(Offset value) => Offset(value.dx, _settle(value.dy));
    double snap(int i) {
      final y = top + baseline + i * line;
      return _settle(y * ratio).roundToDouble() / ratio - y;
    }

    // Reference `text-underline-offset: 4px`: the line starts 4px under the
    // baseline and is a tenth of the font size thick, in whole pixels.
    if (_metrics.underline case final color?) {
      final thickness = math.max(
        1.0,
        (_metrics.scaler.scale(_metrics.style.fontSize!) / 10).roundToDouble(),
      );
      for (final (i, (left, width)) in _spans.indexed) {
        context.canvas.drawRect(
          exact(offset + Offset(left, baseline + i * line + snap(i) + 4)) &
              Size(width, thickness),
          Paint()..color = color,
        );
      }
    }
    if (_lines < 2) {
      _disposeClips(0);
      context.paintChild(child, exact(offset + origin + Offset(0, snap(0))));
      return;
    }
    // Flutter's whole-pixel line, as every line of a forced strut is equal.
    final pitch = child.size.height / _lines;
    const far = 1e5;
    _disposeClips(_lines);
    while (_clips.length < _lines) {
      _clips.add(LayerHandle<ClipRectLayer>());
    }
    for (var i = 0; i < _lines; i++) {
      final drift = i * (line - pitch) + snap(i);
      final top = origin.dy + i * pitch + drift;
      _clips[i].layer = context.pushClipRect(
        needsCompositing,
        offset,
        Rect.fromLTRB(
          -far,
          i == 0 ? -far : top,
          far,
          i == _lines - 1 ? far : top + pitch,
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

/// Caller-owned leaf metrics, derived from the component's inherited style.
StrutStyle storyTextStrut(BuildContext context) => StrutStyle.fromTextStyle(
  DefaultTextStyle.of(context).style,
  forceStrutHeight: true,
);

/// A single wrapping subtree keeps control state/focus when available width changes.
/// Space-between fills a fitting run; spacing remains its minimum gap.
Widget storyRow(
  List<Widget> children, {
  WrapCrossAlignment align = WrapCrossAlignment.start,
  WrapAlignment alignment = WrapAlignment.start,
  double spacing = 16,
  double runSpacing = 16,
}) => SizedBox(
  width: alignment == WrapAlignment.spaceBetween ? double.infinity : null,
  child: Wrap(
    spacing: spacing,
    runSpacing: runSpacing,
    alignment: alignment,
    crossAxisAlignment: align,
    children: children,
  ),
);

class StoryCode extends StatelessWidget {
  const StoryCode(
    this.code, {
    super.key,
    this.label = '使用示例',
    this.spaceBefore = 36,
    this.spaceAfter = 16,
  });
  final double spaceBefore;

  /// Reference CodeBlock `.wrapper` bottom margin (`1em`). Inside one
  /// [StoryPanel] it collapses with the next block's leading margin; pass 0
  /// where the reference margin collapses through a parent into a following
  /// API table.
  final double spaceAfter;
  final String code, label;

  StoryCode _withSpaceAfter(double following) => StoryCode(
    code,
    key: key,
    label: label,
    spaceBefore: spaceBefore,
    spaceAfter: math.max(0, spaceAfter - following),
  );

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.only(top: spaceBefore, bottom: spaceAfter),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _codeLabel(label),
        IslandCodeBlock(
          code: code,
          margin: EdgeInsets.zero,
          borderRadius: const BorderRadius.only(
            topRight: Radius.circular(20),
            bottomLeft: Radius.circular(20),
            bottomRight: Radius.circular(20),
          ),
        ),
      ],
    ),
  );
}

/// API projection uses Flutter declarations, preserving the reference table layout.
///
/// Reference `ApiTable`: an HTML auto-layout table (columns sized from their
/// content, cells vertically centred) under an optional [title] label. Below
/// the table's min-content width the region scrolls horizontally instead of
/// clipping (narrow-layout usability difference, docs/DESIGN.md).
class StoryApi extends StatelessWidget {
  const StoryApi({super.key, required this.rows, this.title = 'API'});
  final List<(String, String, String, String)> rows;

  /// Code-tab label above the table, e.g. `Form API`.
  final String title;

  /// Reference `ApiTable` `marginTop`.
  static const double spaceBefore = 24;
  static const _headings = ['属性', '说明', '类型', '默认值'];
  static final _minContentToken = RegExp(
    r'[\u2E80-\u9FFF\uF900-\uFAFF\uFF00-\uFFEF]'
    r'|[^\s\u2E80-\u9FFF\uF900-\uFAFF\uFF00-\uFFEF]+',
  );

  /// Readable floor of the 说明 column: four CJK characters per line, as the
  /// reference shows at phone width. Below the summed floors the table
  /// scrolls horizontally instead of collapsing the description to one
  /// character per line.
  static const _descriptionFloor = '说明文字';

  /// Browser min-content of one column: its widest unbreakable run, with the
  /// 说明 column held at [_descriptionFloor].
  List<double> _minWidths(BuildContext context) {
    final base = DefaultTextStyle.of(context).style;
    final scaler = MediaQuery.textScalerOf(context);
    final direction = Directionality.of(context);
    double measure(String run, bool bold) {
      final painter = TextPainter(
        text: TextSpan(text: run, style: base.merge(_cellStyle(bold))),
        textScaler: scaler,
        textDirection: direction,
      )..layout();
      final width = painter.width;
      painter.dispose();
      return width;
    }

    double widest(String text, bool bold) {
      var result = 0.0;
      for (final token in _minContentToken.allMatches(text)) {
        result = math.max(result, measure(token[0]!, bold));
      }
      return result + 32;
    }

    return [
      for (var column = 0; column < 4; column++)
        [
          widest(_headings[column], true),
          if (column == 1)
            measure(_descriptionFloor, false).ceilToDouble() + 32,
          for (final row in rows)
            widest([row.$1, row.$2, row.$3, row.$4][column], false),
        ].reduce(math.max),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final mins = _minWidths(context);
    return Padding(
      padding: const EdgeInsets.only(top: spaceBefore),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _codeLabel(title),
          ClipRRect(
            borderRadius: const BorderRadius.only(
              topRight: Radius.circular(20),
              bottomLeft: Radius.circular(20),
              bottomRight: Radius.circular(20),
            ),
            child: ColoredBox(
              color: GalleryPalette.apiTableBackground,
              child: LayoutBuilder(
                builder: (_, constraints) => SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: SizedBox(
                    width: math.max(
                      constraints.maxWidth,
                      mins.reduce((a, b) => a + b),
                    ),
                    child: Table(
                      columnWidths: {
                        for (var i = 0; i < 4; i++)
                          i: _ContentColumnWidth(mins[i]),
                      },
                      defaultVerticalAlignment:
                          TableCellVerticalAlignment.middle,
                      children: [
                        TableRow(
                          decoration: const BoxDecoration(
                            color: GalleryPalette.apiTableHeader,
                          ),
                          children: [
                            for (final heading in _headings)
                              _cell(
                                heading,
                                color: GalleryPalette.apiTableHeading,
                                bold: true,
                              ),
                          ],
                        ),
                        for (final row in rows)
                          // Reference `tr` `borderTop: 1px`: the rule is
                          // 1px of the row, above the cells' padding.
                          TableRow(
                            decoration: const BoxDecoration(
                              border: Border(
                                top: BorderSide(
                                  color: GalleryPalette.apiTableRule,
                                ),
                              ),
                            ),
                            children: [
                              _propCell(row.$1),
                              _cell(row.$2, rule: 1),
                              _cell(
                                row.$3,
                                color: GalleryPalette.apiTableType,
                                rule: 1,
                              ),
                              _cell(
                                row.$4,
                                color: GalleryPalette.apiTableDefault,
                                rule: 1,
                              ),
                            ],
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// The reference table sets no line-height: each line is
  /// `line-height: normal` of its own text ([galleryTextLine]).
  static TextStyle _cellStyle(bool bold) => TextStyle(
    fontSize: 13,
    height: kTextHeightNone,
    fontWeight: bold ? FontWeight.w600 : FontWeight.w400,
  );

  /// Reference prop cell: the name in its colour, then each required mark
  /// as a separate `*` in [GalleryPalette.apiTableRequired], 4px after it.
  Widget _propCell(String prop) {
    final parts = prop.split(' *');
    if (parts.length == 1) {
      return _cell(prop, color: GalleryPalette.apiTableName, rule: 1);
    }
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 11, 16, 10),
      child: Text.rich(
        TextSpan(
          children: [
            for (final (index, part) in parts.indexed) ...[
              if (index > 0) ...[
                const WidgetSpan(child: SizedBox(width: 4)),
                const TextSpan(
                  text: '*',
                  style: TextStyle(color: GalleryPalette.apiTableRequired),
                ),
              ],
              if (part.isNotEmpty) TextSpan(text: part),
            ],
          ],
        ),
        strutStyle: galleryTextLine(prop, 13),
        style: _cellStyle(false).copyWith(color: GalleryPalette.apiTableName),
      ),
    );
  }

  Widget _cell(
    String text, {
    bool bold = false,
    Color color = GalleryPalette.apiTableCell,
    double rule = 0,
  }) => Padding(
    padding: EdgeInsets.fromLTRB(16, 10 + rule, 16, 10),
    child: Text(
      text,
      strutStyle: galleryTextLine(text, 13),
      style: _cellStyle(bold).copyWith(color: color),
    ),
  );
}

/// HTML auto table layout for a fitting table: every column starts at its
/// max-content width and shares the remaining width in proportion to it.
/// When the table is too narrow, Flutter shrinks columns towards their
/// min-content width, as the browser does.
///
/// [minWidth] is the browser min-content width (longest Latin word or one
/// CJK character, plus cell padding), measured by StoryApi because the
/// paragraph min intrinsic width does not break between CJK characters.
class _ContentColumnWidth extends TableColumnWidth {
  const _ContentColumnWidth(this.minWidth);
  final double minWidth;
  @override
  double minIntrinsicWidth(Iterable<RenderBox> cells, double containerWidth) =>
      math.min(minWidth, maxIntrinsicWidth(cells, containerWidth));
  @override
  double maxIntrinsicWidth(Iterable<RenderBox> cells, double containerWidth) =>
      cells.fold(
        0.0,
        (width, cell) =>
            math.max(width, cell.getMaxIntrinsicWidth(double.infinity)),
      );
  @override
  double? flex(Iterable<RenderBox> cells) =>
      math.max(1.0, maxIntrinsicWidth(cells, double.infinity));
}

Widget _codeLabel(String label) => Container(
  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
  decoration: const BoxDecoration(
    color: GalleryPalette.codeLabelFill,
    borderRadius: BorderRadius.vertical(top: Radius.circular(10)),
  ),
  child: Text(
    label,
    strutStyle: galleryTextLine(label, 14),
    style: const TextStyle(
      fontSize: 14,
      fontWeight: FontWeight.w600,
      color: GalleryPalette.codeLabelText,
    ),
  ),
);

Widget primary(
  String label, {
  VoidCallback? action,
  IslandSize size = IslandSize.middle,
}) => IslandButton(
  variant: IslandButtonVariant.primary,
  size: size,
  onPressed: action ?? () {},
  child: Text(label),
);

/// Gallery demonstration frame; distinct from the product's Card component.
class StoryDemoBox extends StatelessWidget {
  const StoryDemoBox({
    super.key,
    required this.child,
    this.dashed = false,
    this.margin = EdgeInsets.zero,
    this.padding = const EdgeInsets.all(16),
  });
  final Widget child;
  final bool dashed;
  final EdgeInsetsGeometry margin;
  final EdgeInsetsGeometry padding;
  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    margin: margin,
    decoration: BoxDecoration(
      color: dashed ? GalleryPalette.demoPanelDashed : GalleryPalette.demoPanel,
      borderRadius: BorderRadius.circular(dashed ? 18 : 12),
      border: dashed ? null : Border.all(color: GalleryPalette.rule),
    ),
    child: _DashedOutline(
      painter: dashed
          ? const IslandDashedBorderPainter(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.all(Radius.circular(18)),
              ),
              color: GalleryPalette.demoPanelDashedBorder,
              dash: 3,
              gap: 3,
            )
          : null,
      child: Padding(padding: padding, child: child),
    ),
  );
}

/// Reference demo-box padding. Its trailing CSS margin collapses with the next
/// StoryLabel margin; do not add both as separate Flutter padding.
class StoryInset extends StatelessWidget {
  const StoryInset({super.key, required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) =>
      Padding(padding: const EdgeInsets.all(16), child: child);
}

/// A dashed outline over [child], kept as an image: a panel's outline is a
/// few hundred dashes, drawn again in every frame of anything on the page.
class _DashedOutline extends StatelessWidget {
  const _DashedOutline({required this.painter, required this.child});
  final IslandDashedBorderPainter? painter;
  final Widget child;
  @override
  Widget build(BuildContext context) => painter == null
      ? child
      : Stack(
          fit: StackFit.passthrough,
          children: [
            child,
            Positioned.fill(
              child: IgnorePointer(child: StaticPaint(painter: painter!)),
            ),
          ],
        );
}
