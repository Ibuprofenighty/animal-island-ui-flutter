part of 'chart.dart';

/// One end of a trend line, in data terms so that it follows the axes.
typedef _Anchorage = ({int index, String label, double price});
typedef _TrendLine = (_Anchorage, _Anchorage);

/// Converts trend line ends to plot positions (reference `position`).
class _PriceScale {
  const _PriceScale(this.plot, this.labels);
  final _CandlePlot plot;

  /// Candle names by index.
  final List<String> labels;

  _Anchorage clamped(int index, double price) {
    final slot = index.clamp(0, plot.count - 1);
    return (
      index: slot,
      label: labels[slot],
      price: price.clamp(plot.min, plot.max),
    );
  }

  _Anchorage anchorAt(Offset local) => clamped(
    (local.dx / plot.area.width * plot.count).floor(),
    plot.max - local.dy / plot.area.height * (plot.max - plot.min),
  );

  /// Null when the candle is gone, or moved and its name is not unique.
  Offset? positionOf(_Anchorage anchor) {
    var index = anchor.index;
    if (index >= labels.length || labels[index] != anchor.label) {
      index = labels.indexOf(anchor.label);
      if (index < 0 || labels.lastIndexOf(anchor.label) != index) return null;
    }
    final area = plot.area;
    return Offset(
      area.left + (index + 0.5) / plot.count * area.width,
      area.bottom -
          (anchor.price - plot.min) / (plot.max - plot.min) * area.height,
    );
  }
}

/// Names of [count] candles: the category, a candle's own name, the number.
List<String> _candleNames(
  int count,
  List<String> categories,
  List<_Series> series,
) => [
  for (var i = 0; i < count; i++)
    i < categories.length
        ? categories[i]
        : [
                for (final s in series)
                  if (i < s.data.length)
                    (s.data[i] as IslandChartCandle?)?.name,
              ].nonNulls.firstOrNull ??
              '${i + 1}',
];

/// The finished trend lines whose ends can be placed.
class _TrendLines extends StatelessWidget {
  const _TrendLines({
    required this.lines,
    required this.scale,
    required this.format,
    required this.colors,
  });
  final List<_TrendLine> lines;
  final _PriceScale scale;
  final String Function(double) format;
  final ChartColors colors;

  @override
  Widget build(BuildContext context) {
    final strings = IslandLocalizations.of(context);
    final area = scale.plot.area;
    final placed = [
      for (final line in lines)
        if ((scale.positionOf(line.$1), scale.positionOf(line.$2)) case (
          final from?,
          final to?,
        ))
          (line, from, to),
    ];
    return IgnorePointer(
      child: Stack(
        children: [
          Positioned.fill(
            child: CustomPaint(
              painter: _DrawingPainter(
                area: area,
                lines: [for (final (_, from, to) in placed) (from, to)],
                colors: colors,
              ),
            ),
          ),
          for (final (line, from, to) in placed)
            Positioned.fromRect(
              // An explicit axis may leave part of a line out of the plot.
              rect: Rect.fromPoints(
                _within(area, from),
                _within(area, to),
              ).inflate(1),
              child: Semantics(
                container: true,
                image: true,
                label: strings.chartTrendLine(
                  line.$1.label,
                  format(line.$1.price),
                  line.$2.label,
                  format(line.$2.price),
                ),
              ),
            ),
        ],
      ),
    );
  }

  static Offset _within(Rect area, Offset at) => Offset(
    at.dx.clamp(area.left, area.right),
    at.dy.clamp(area.top, area.bottom),
  );
}

/// Chooses the two ends of a trend line over the prices, by pointer or with
/// the arrow keys (reference `DrawingEditor.tsx`). Takes focus when mounted.
class _DrawingEditor extends StatefulWidget {
  const _DrawingEditor({
    required this.scale,
    required this.format,
    required this.colors,
    required this.onFinish,
  });
  final _PriceScale scale;
  final String Function(double) format;
  final ChartColors colors;

  /// Receives the line, or null when drawing was cancelled.
  final ValueChanged<_TrendLine?> onFinish;

  @override
  State<_DrawingEditor> createState() => _DrawingEditorState();
}

class _DrawingEditorState extends State<_DrawingEditor> {
  final _focus = FocusNode(debugLabel: 'trend line');
  _Anchorage? _start;
  late ({int index, double price}) _at = (
    index: _plot.count ~/ 2,
    price: (_plot.max + _plot.min) / 2,
  );
  _CandlePlot get _plot => widget.scale.plot;
  _Anchorage get _cursor => widget.scale.clamped(_at.index, _at.price);

  @override
  void initState() {
    super.initState();
    _focus.requestFocus();
  }

  @override
  void dispose() {
    _focus.dispose();
    super.dispose();
  }

  void _move(int index, double price) =>
      setState(() => _at = (index: index, price: price));

  void _pointer(PointerEvent event) {
    final anchor = widget.scale.anchorAt(event.localPosition);
    _move(anchor.index, anchor.price);
  }

  void _pick() {
    final cursor = _cursor;
    final start = _start;
    final from = start == null ? null : widget.scale.positionOf(start);
    if (start == null || from == null) {
      setState(() => _start = cursor);
    } else if (from != widget.scale.positionOf(cursor)) {
      widget.onFinish((start, cursor));
    }
  }

  KeyEventResult _key(KeyEvent event) {
    if (event is KeyUpEvent) return KeyEventResult.ignored;
    final (:index, label: _, :price) = _cursor;
    final step = (_plot.max - _plot.min) / 100;
    switch (event.logicalKey) {
      case LogicalKeyboardKey.arrowLeft:
        _move(index - 1, price);
      case LogicalKeyboardKey.arrowRight:
        _move(index + 1, price);
      case LogicalKeyboardKey.arrowUp:
        _move(index, price + step);
      case LogicalKeyboardKey.arrowDown:
        _move(index, price - step);
      case LogicalKeyboardKey.escape:
        widget.onFinish(null);
      default:
        return KeyEventResult.ignored;
    }
    return KeyEventResult.handled;
  }

  @override
  Widget build(BuildContext context) {
    final area = _plot.area;
    final cursor = _cursor;
    final start = _start;
    final from = start == null ? null : widget.scale.positionOf(start);
    return Stack(
      children: [
        Positioned.fill(
          child: IgnorePointer(
            child: CustomPaint(
              painter: _DrawingPainter(
                area: area,
                start: from,
                cursor: widget.scale.positionOf(cursor),
                colors: widget.colors,
              ),
            ),
          ),
        ),
        Positioned.fromRect(
          rect: area,
          child: Focus(
            canRequestFocus: false,
            skipTraversal: true,
            includeSemantics: false,
            onKeyEvent: (_, event) => _key(event),
            child: ActionSurface(
              focusNode: _focus,
              mouseCursor: SystemMouseCursors.precise,
              label: IslandLocalizations.of(context).chartPickPoint(
                cursor.label,
                widget.format(cursor.price),
                end: from != null,
              ),
              onActivate: _pick,
              builder: (context, states) => Listener(
                onPointerHover: _pointer,
                onPointerDown: _pointer,
                onPointerMove: _pointer,
                child: DecoratedBox(
                  decoration: FocusOutline(
                    const RoundedRectangleBorder(),
                    states.contains(WidgetState.focused)
                        ? widget.colors.focus
                        : Colors.transparent,
                    width: 2,
                    offset: -2,
                  ),
                  child: const SizedBox.expand(),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Finished [lines], or the line being drawn from [start] to [cursor].
class _DrawingPainter extends CustomPainter {
  const _DrawingPainter({
    required this.area,
    required this.colors,
    this.lines = const [],
    this.start,
    this.cursor,
  });
  final Rect area;
  final ChartColors colors;
  final List<(Offset, Offset)> lines;
  final Offset? start, cursor;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.clipRect(area);
    final stroke = Paint()
      ..color = colors.ink
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round;
    for (final (from, to) in lines) {
      canvas.drawLine(from, to, stroke);
    }
    void dot(Offset at, double radius) => canvas
      ..drawCircle(at, radius, Paint()..color = colors.surface)
      ..drawCircle(at, radius, stroke);
    final start = this.start, cursor = this.cursor;
    if (cursor == null) return;
    if (start != null) {
      canvas.drawPath(
        _dashed(_linePath([start, cursor], false), const [4, 4]),
        stroke,
      );
      dot(start, 3.5);
    }
    dot(cursor, 4);
  }

  /// The [area] never changes without a position or the size.
  @override
  bool shouldRepaint(_DrawingPainter old) =>
      old.colors != colors ||
      old.start != start ||
      old.cursor != cursor ||
      !listEquals(old.lines, lines);
}
