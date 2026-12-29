part of 'chart.dart';

/// Per-mark emphasis read while painting.
abstract interface class _Emphasis {
  double markOpacity(String identity);
  double markShadow(String identity);
  double layerOpacity(int seriesIndex);
}

Path _dashed(Path path, List<double> dash) {
  final dashed = Path();
  for (final metric in path.computeMetrics()) {
    var distance = 0.0;
    var i = 0;
    while (distance < metric.length) {
      final length = dash[i % dash.length];
      if (i.isEven) {
        dashed.addPath(
          metric.extractPath(distance, distance + length),
          Offset.zero,
        );
      }
      distance += length;
      i++;
    }
  }
  return dashed;
}

/// Paints one scene: background, series layers, crosshair, marks,
/// indicators and the keyboard focus outline, in reference SVG order.
class _ChartPainter extends CustomPainter {
  _ChartPainter({
    required this.scene,
    required this.colors,
    required this.textStyle,
    required this.showBackground,
    required this.emphasis,
    required this.motion,
    required this.crosshair,
    required this.indicators,
    required this.focused,
    required this.pixelRatio,
    required Listenable repaint,
  }) : super(repaint: repaint);

  final _Scene scene;
  final ChartColors colors;
  final TextStyle textStyle;
  final bool showBackground;
  final _Emphasis emphasis;
  final _Motion motion;

  /// Guide lines (start, end), already in plot coordinates.
  final List<(Offset, Offset)> crosshair;

  /// Active reading indicators.
  final List<_Mark> indicators;

  /// Mark showing a keyboard focus outline.
  final _Mark? focused;

  /// Device pixels per logical pixel, the grid of the text baselines.
  final double pixelRatio;

  Color _ink(_Ink ink) => switch (ink) {
    _Ink.grid => colors.grid,
    _Ink.zero => colors.zero,
    _Ink.axisText => colors.secondaryInk,
    _Ink.valueText => colors.ink,
    _Ink.centerText => colors.secondaryInk,
    _Ink.surface => colors.surface,
    _Ink.separator => ChartColors.separator,
    _Ink.track => ChartColors.track,
    _Ink.gaugeTick => ChartColors.gaugeTick,
    _Ink.needle => colors.needle,
    _Ink.candleRise => colors.candleRise,
    _Ink.candleFall => colors.candleFall,
    _Ink.movingAverage => colors.movingAverage,
  };

  Color _tone(_Tone tone) => tone.color ?? _ink(tone.ink!);

  static final Expando<Path> _dashedCache = Expando<Path>('chartDashedPath');

  @override
  void paint(Canvas canvas, Size size) {
    // Bounded so the dimming layers stay small, with room for a mark's 2px
    // drop shadow, its blur and a stroke that reaches past the canvas edge.
    final bounds = (Offset.zero & size).inflate(16);
    if (showBackground) {
      for (final shape in scene.background) {
        _shape(canvas, shape);
      }
    }
    final entry = motion.entry;
    final uncovered = _uncovered(size, entry);
    if (uncovered != null) {
      canvas
        ..save()
        ..clipPath(uncovered);
    }
    void layers() {
      for (final layer in scene.layers) {
        _group(
          canvas,
          bounds,
          emphasis.layerOpacity(layer.seriesIndex),
          () => layer.shapes.forEach((s) => _shape(canvas, s, entry)),
        );
      }
    }

    // A moving average crosses the candles; lines and fills lie under theirs.
    final averages = scene.candlePlot != null;
    if (!averages) layers();
    for (final (a, b) in crosshair) {
      _stroke(
        canvas,
        Path()
          ..moveTo(a.dx, a.dy)
          ..lineTo(b.dx, b.dy),
        Paint()
          ..color = colors.crosshair.withValues(alpha: 0.55)
          ..strokeWidth = 1
          ..style = PaintingStyle.stroke,
        const [4, 5],
      );
    }
    for (final mark in scene.marks) {
      final shadow = emphasis.markShadow(mark.identity);
      final shapes = motion.shapesOf(mark);
      _group(canvas, bounds, emphasis.markOpacity(mark.identity), () {
        if (shadow > 0) _shadow(canvas, shapes, shadow, entry);
        for (final s in shapes) {
          _shape(canvas, s, entry);
        }
      });
    }
    if (averages) layers();
    for (final mark in indicators) {
      final circle = Rect.fromCircle(center: Offset(mark.x, mark.y), radius: 7);
      canvas
        ..drawOval(circle, Paint()..color = colors.surface)
        ..drawOval(
          circle,
          Paint()
            ..color = mark.point.color
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.5,
        );
    }
    if (uncovered != null) canvas.restore();
    if (focused case final mark?) {
      canvas.drawRect(
        mark.bounds.inflate(5),
        Paint()
          ..color = colors.focus
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2,
      );
    }
  }

  /// The part of the plot the first drawing has uncovered; null for all.
  Path? _uncovered(Size size, double entry) {
    if (entry == 1) return null;
    final shown = _ease.transform(entry);
    final centre = size.center(Offset.zero);
    return switch (scene.reveal) {
      _Reveal.none => null,
      _Reveal.wipe =>
        Path()..addRect(Rect.fromLTWH(0, 0, size.width * shown, size.height)),
      _Reveal.sweep => _sector(
        centre.dx,
        centre.dy,
        centre.distance,
        0,
        0,
        math.pi * 2 * shown,
      ),
    };
  }

  /// Runs [draw] in the scale [shape] has at [entry].
  void _grown(Canvas canvas, _Shape shape, double entry, VoidCallback draw) {
    final grow = shape.entry;
    if (grow is! _Grow || entry == 1) return draw();
    final shown = grow.at(entry);
    final x = grow.x + (1 - grow.x) * shown, y = grow.y + (1 - grow.y) * shown;
    if (x == 0 || y == 0) return;
    canvas
      ..save()
      ..translate(grow.origin.dx, grow.origin.dy)
      ..scale(x, y)
      ..translate(-grow.origin.dx, -grow.origin.dy);
    draw();
    canvas.restore();
  }

  void _group(Canvas canvas, Rect bounds, double opacity, VoidCallback draw) {
    if (opacity >= 1) {
      draw();
      return;
    }
    canvas.saveLayer(
      bounds,
      Paint()..color = colors.surface.withValues(alpha: opacity),
    );
    draw();
    canvas.restore();
  }

  void _shadow(
    Canvas canvas,
    List<_Shape> shapes,
    double strength,
    double entry,
  ) {
    final paint = Paint()
      ..color = ChartColors.activeShadow.withValues(
        alpha: ChartColors.activeShadow.a * strength,
      )
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 1.5);
    canvas
      ..save()
      ..translate(0, 2);
    for (final s in shapes) {
      if (s is _PathShape) {
        _grown(canvas, s, entry, () {
          if (s.fill != null) canvas.drawPath(s.path, paint);
          if (s.stroke != null) {
            canvas.drawPath(
              s.path,
              Paint()
                ..color = paint.color
                ..maskFilter = paint.maskFilter
                ..style = PaintingStyle.stroke
                ..strokeWidth = s.strokeWidth
                ..strokeCap = s.round ? StrokeCap.round : StrokeCap.butt,
            );
          }
        });
      }
    }
    canvas.restore();
  }

  /// [shape] as it stands at [entry] of the first drawing.
  void _shape(Canvas canvas, _Shape shape, [double entry = 1]) =>
      _grown(canvas, shape, entry, () => _draw(canvas, shape, entry));

  void _draw(Canvas canvas, _Shape shape, double entry) {
    switch (shape) {
      case _PathShape():
        if (shape.fill case final fill?) {
          final path = shape.evenOdd
              ? (Path.from(shape.path)..fillType = PathFillType.evenOdd)
              : shape.path;
          final color = _tone(fill);
          final full = color.withValues(alpha: color.a * shape.fillOpacity);
          canvas.drawPath(
            path,
            Paint()
              ..color = switch (shape.entry) {
                final _Tint tint => Color.lerp(
                  colors.grid,
                  full,
                  tint.at(entry),
                )!,
                _ => full,
              },
          );
        }
        if (shape.stroke case final stroke?) {
          _stroke(
            canvas,
            shape.path,
            Paint()
              ..color = _tone(stroke)
              ..style = PaintingStyle.stroke
              ..strokeWidth = shape.strokeWidth
              ..strokeCap = shape.round ? StrokeCap.round : StrokeCap.butt
              ..strokeJoin = shape.round || shape.roundJoin
                  ? StrokeJoin.round
                  : StrokeJoin.miter,
            shape.dash,
            cacheKey: shape,
          );
        }
      case _TextShape():
        _text(canvas, shape);
    }
  }

  void _stroke(
    Canvas canvas,
    Path path,
    Paint paint,
    List<double>? dash, {
    Object? cacheKey,
  }) {
    if (dash == null) {
      canvas.drawPath(path, paint);
      return;
    }
    Path? dashed = cacheKey != null ? _dashedCache[cacheKey] : null;
    if (dashed == null) {
      dashed = _dashed(path, dash);
      if (cacheKey != null) _dashedCache[cacheKey] = dashed;
    }
    canvas.drawPath(dashed, paint);
  }

  /// Ascent and descent of the primary font, in em.
  late final (double, double) _primary = () {
    // A digit is set in the first family of the stack.
    final painter = TextPainter(
      text: TextSpan(
        text: '0',
        style: textStyle.copyWith(fontSize: 100, height: kTextHeightNone),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    final line = painter.computeLineMetrics().first;
    painter.dispose();
    return (line.ascent / 100, line.descent / 100);
  }();
  double get _ascent => _primary.$1;
  double get _descent => _primary.$2;

  void _text(Canvas canvas, _TextShape shape) {
    final (color, weight) = switch (shape.role) {
      _TextRole.axis => (colors.secondaryInk, FontWeight.w600),
      _TextRole.value => (colors.ink, FontWeight.w700),
      _TextRole.center => (colors.secondaryInk, FontWeight.w600),
      _TextRole.centerValue => (colors.secondaryInk, FontWeight.w900),
      _TextRole.word => (shape.color ?? colors.ink, FontWeight.w800),
    };
    final painter = TextPainter(
      text: TextSpan(
        text: shape.text,
        style: textStyle.copyWith(
          color: color,
          fontSize: shape.size,
          fontWeight: weight,
          height: 1,
          decoration: TextDecoration.none,
          fontFeatures: const [FontFeature.tabularFigures()],
        ),
      ),
      textDirection: TextDirection.ltr,
      maxLines: 1,
    )..layout();
    if (shape.whole && shape.at.dx < painter.width) {
      painter.dispose();
      return;
    }
    final dx = switch (shape.anchor) {
      _Anchor.start => 0.0,
      _Anchor.middle => painter.width / 2,
      _Anchor.end => painter.width,
    };
    // Reference `dominant-baseline: central`: Blink puts the alphabetic
    // baseline (A - D) / 2 under the point, with the ascent A and descent D
    // of the primary font rounded to whole pixels, whatever fallback font
    // draws the glyphs (14px at 44px Nunito, 8px at 24px).
    final baseline = shape.central
        ? ((_ascent * shape.size).round() - (_descent * shape.size).round()) / 2
        : 0;
    // Skia sets the glyphs of an SVG text on the nearest whole device pixel.
    // The canvas itself starts on one ([_PixelSnapped]).
    final y =
        ((shape.at.dy + baseline) * pixelRatio).roundToDouble() / pixelRatio;
    painter
      ..paint(
        canvas,
        Offset(
          shape.at.dx - dx,
          y - painter.computeDistanceToActualBaseline(TextBaseline.alphabetic),
        ),
      )
      ..dispose();
  }

  @override
  bool shouldRepaint(covariant _ChartPainter old) =>
      !identical(old.scene, scene) ||
      old.colors != colors ||
      old.textStyle != textStyle ||
      old.showBackground != showBackground ||
      old.focused != focused ||
      old.pixelRatio != pixelRatio ||
      !listEquals(old.crosshair, crosshair) ||
      !listEquals(old.indicators, indicators);
}

/// Paints [child] with its top left corner on a whole device pixel, as a
/// browser paints the box of a root `<svg>` element.
class _PixelSnapped extends SingleChildRenderObjectWidget {
  const _PixelSnapped({required this.pixelRatio, required Widget super.child});
  final double pixelRatio;
  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderPixelSnapped(pixelRatio);
  @override
  void updateRenderObject(
    BuildContext context,
    covariant RenderObject renderObject,
  ) => (renderObject as _RenderPixelSnapped).pixelRatio = pixelRatio;
}

class _RenderPixelSnapped extends RenderProxyBox {
  _RenderPixelSnapped(this._pixelRatio);
  double _pixelRatio;
  set pixelRatio(double value) {
    if (_pixelRatio == value) return;
    _pixelRatio = value;
    markNeedsPaint();
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    // A browser snaps before any `transform`, so a chart that is being moved
    // is not snapped again.
    final origin = layoutOrigin(this);
    double snap(double value) =>
        (value * _pixelRatio).roundToDouble() / _pixelRatio - value;
    super.paint(context, offset + Offset(snap(origin.dx), snap(origin.dy)));
  }
}
