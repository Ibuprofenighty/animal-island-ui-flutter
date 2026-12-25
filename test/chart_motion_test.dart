import 'dart:math' as math;

import 'package:animal_island_ui/animal_island_ui.dart';
import 'package:animal_island_ui/src/foundation/recipes/chart.dart';
import 'package:animal_island_ui/src/internal/focus_outline.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'chart_test.dart' hide main;

// Durations, curve, start values and stagger are those declared by the
// reference 4.1.1 (`*-entry.module.less`, `chart.module.less`,
// `Specialty.tsx` `entryStyle`), never read back from the implementation.
const _ease = Cubic(0.4, 0, 0.2, 1);
const _half = Duration(milliseconds: 400);

int get _ticking => SchedulerBinding.instance.transientCallbackCount;

/// One instance, so that a rebuild does not animate the theme.
final _theme = IslandTheme.create();

Widget _host(Widget chart, {bool reduced = false, double width = 683}) =>
    MaterialApp(
      locale: const Locale('zh'),
      supportedLocales: IslandLocalizations.supportedLocales,
      localizationsDelegates: IslandLocalizations.delegates,
      theme: _theme,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(disableAnimations: reduced),
        child: child!,
      ),
      home: Scaffold(
        body: Center(
          child: SizedBox(width: width, child: chart),
        ),
      ),
    );

Duration _ms(int value) => Duration(milliseconds: value);

String _exact(Rect r) => [
  r.left,
  r.top,
  r.right,
  r.bottom,
].map((v) => v.toStringAsFixed(5)).join(',');

/// One painted shape in plot coordinates, after canvas transforms and clips.
class _Drawn {
  _Drawn(this.path, this.paint, this.transform, this.clips);
  final Path path;
  final Paint paint;
  final Matrix4 transform;
  final List<Path> clips;

  Rect get bounds => path.transform(transform.storage).getBounds();
  bool filled(Color color) =>
      paint.style == PaintingStyle.fill &&
      paint.color.withValues(alpha: 1).toARGB32() == color.toARGB32();

  @override
  String toString() =>
      '${_exact(bounds)} ${paint.style} ${paint.strokeWidth} '
      '${[paint.color.a, paint.color.r].map((v) => v.toStringAsFixed(7))} '
      '${[for (final c in clips) _exact(c.getBounds())]} '
      '${path.computeMetrics().fold<double>(0, (s, m) => s + m.length)}';
}

class _Label {
  _Label(this.at, this.transform, this.clips);
  final Offset at;
  final Matrix4 transform;
  final List<Path> clips;
  @override
  String toString() => '$at ${transform.storage}';
}

class _Drawing {
  final shapes = <_Drawn>[];
  final labels = <_Label>[];
  final layers = <Paint>[];

  Iterable<_Drawn> filled(Color color) => shapes.where((s) => s.filled(color));
  Iterable<_Drawn> stroked(double width) => shapes.where(
    (s) =>
        s.paint.style == PaintingStyle.stroke &&
        s.paint.maskFilter == null &&
        s.paint.strokeWidth == width,
  );

  @override
  String toString() => '$shapes\n$labels';
}

_Drawing _drawing(WidgetTester t, {int chart = 0}) {
  final result = _Drawing();
  var transform = Matrix4.identity();
  var clips = <Path>[];
  final stack = <(Matrix4, List<Path>)>[];
  final canvas = find
      .descendant(
        of: find.byType(IslandChart).at(chart),
        matching: find.byWidgetPredicate(
          (w) =>
              w is CustomPaint && '${w.painter.runtimeType}' == '_ChartPainter',
        ),
      )
      .first;
  expect(
    t.renderObject(canvas),
    paints..everything((method, args) {
      switch (method) {
        case #save:
          stack.add((transform.clone(), [...clips]));
        case #saveLayer:
          stack.add((transform.clone(), [...clips]));
          result.layers.add(args[1] as Paint);
        case #restore:
          (transform, clips) = stack.removeLast();
        case #translate:
          transform.translateByDouble(
            args[0] as double,
            args[1] as double,
            0,
            1,
          );
        case #scale:
          transform.scaleByDouble(
            args[0] as double,
            (args.length > 1 ? args[1] : args[0]) as double,
            1,
            1,
          );
        case #clipRect:
          clips = [...clips, Path()..addRect(args[0] as Rect)];
        case #clipPath:
          clips = [...clips, args[0] as Path];
        case #drawPath || #drawParagraph
            when clips.any((c) => c.getBounds().isEmpty):
          break;
        case #drawPath:
          result.shapes.add(
            _Drawn(args[0] as Path, args[1] as Paint, transform.clone(), clips),
          );
        case #drawParagraph:
          result.labels.add(
            _Label(args[1] as Offset, transform.clone(), clips),
          );
      }
      return true;
    }),
  );
  return result;
}

const _a = Color(0xff112233), _b = Color(0xff445566), _c = Color(0xff778899);

const _values = IslandChartSeries(
  name: '到访',
  data: [
    IslandChartValue(12, name: '果园', color: _a),
    IslandChartValue(24, name: '海岸', color: _b),
    IslandChartValue(36, name: '广场', color: _c),
  ],
);
const _points = IslandChartPointSeries(
  name: '到访',
  data: [
    IslandChartPoint(x: 1, y: 12, color: _a),
    IslandChartPoint(x: 2, y: 24, color: _b),
    IslandChartPoint(x: 3, y: 36, color: _c),
  ],
);
const _regions = [
  IslandChartRegion(
    name: '果园',
    polygons: [
      [Offset.zero, Offset(1, 0), Offset(0, 1)],
    ],
  ),
  IslandChartRegion(
    name: '海岸',
    polygons: [
      [Offset(2, 0), Offset(3, 0), Offset(3, 1)],
    ],
  ),
];

IslandChartData _data(IslandChartType type) => switch (type) {
  IslandChartType.column => const IslandChartData.column(series: [_values]),
  IslandChartType.bar => const IslandChartData.bar(series: [_values]),
  IslandChartType.line => const IslandChartData.line(series: [_values]),
  IslandChartType.area => const IslandChartData.area(series: [_values]),
  IslandChartType.mount => const IslandChartData.mount(series: [_values]),
  IslandChartType.mix => const IslandChartData.mix(series: [_values]),
  IslandChartType.radar => const IslandChartData.radar(series: [_values]),
  IslandChartType.arcbar => const IslandChartData.arcbar(series: [_values]),
  IslandChartType.gauge => const IslandChartData.gauge(series: [_values]),
  IslandChartType.scatter => const IslandChartData.scatter(series: [_points]),
  IslandChartType.bubble => const IslandChartData.bubble(series: [_points]),
  IslandChartType.time => const IslandChartData.time(series: [_points]),
  IslandChartType.pie => IslandChartData.pie(series: _values),
  IslandChartType.ring => IslandChartData.ring(series: _values),
  IslandChartType.rose => IslandChartData.rose(series: _values),
  IslandChartType.funnel => IslandChartData.funnel(series: _values),
  IslandChartType.word => IslandChartData.word(series: _values),
  IslandChartType.map => IslandChartData.map(
    series: _values,
    regions: _regions,
  ),
  IslandChartType.candle => const IslandChartData.candle(
    series: [
      IslandChartCandleSeries(
        name: '集市',
        data: [IslandChartCandle(open: 12, close: 14, low: 10, high: 16)],
      ),
    ],
  ),
};

/// Mounts [chart] and starts its clock: the first frame is the waiting state,
/// the second the clock's own zero.
Future<void> _start(WidgetTester t, Widget chart, {bool reduced = false}) =>
    _update(t, chart, reduced: reduced).then((_) => t.pump());

Future<void> _update(WidgetTester t, Widget chart, {bool reduced = false}) =>
    t.pumpWidget(_host(chart, reduced: reduced));

/// The chart below a full screen of other content.
Widget _below(Widget chart, ScrollController scroll) => MaterialApp(
  theme: _theme,
  home: Scaffold(
    body: SingleChildScrollView(
      controller: scroll,
      child: Column(
        children: [
          const SizedBox(height: 900),
          SizedBox(width: 683, child: chart),
          const SizedBox(height: 900),
        ],
      ),
    ),
  ),
);

IslandChart _gauge(
  double value, {
  double? min,
  double? max,
  Duration? entry,
  Duration? needle,
  Duration? arc,
  bool animated = true,
}) => IslandChart(
  animated: animated,
  entryDuration: entry,
  gaugeNeedleDuration: needle,
  arcProgressDuration: arc,
  data: IslandChartData.gauge(
    min: min ?? 0,
    max: max ?? 100,
    series: [
      IslandChartSeries(
        name: '转速',
        data: [IslandChartValue(value, color: _a)],
      ),
    ],
  ),
);

IslandChart _arcs(
  List<double> values, {
  Duration? entry,
  Duration? needle,
  Duration? arc,
}) => IslandChart(
  entryDuration: entry,
  gaugeNeedleDuration: needle,
  arcProgressDuration: arc,
  data: IslandChartData.arcbar(
    series: [
      for (final (i, value) in values.indexed)
        IslandChartSeries(
          name: '水位${i + 1}',
          data: [
            IslandChartValue(value, color: const [_a, _b][i]),
          ],
        ),
    ],
  ),
);

/// Share of the 270° track that the arc of [color] covers; 0 without an arc.
double _arc(WidgetTester t, [Color color = _a]) {
  final drawing = _drawing(t);
  bool own(_Drawn s) => s.paint.color.toARGB32() == color.toARGB32();
  final arc = drawing.shapes.where(own).firstOrNull;
  if (arc == null) return 0;
  double length(Path path) =>
      path.computeMetrics().fold(0, (sum, m) => sum + m.length);
  final width = arc.paint.strokeWidth;
  final track = drawing.stroked(width).firstWhere((s) => !own(s));
  return length(arc.path) / length(track.path);
}

/// The needle's place on the scale, 0 at its first tick and 1 at its last.
double _needle(WidgetTester t) {
  final needle = _drawing(t).stroked(4).single.path.computeMetrics().single;
  final d =
      needle.getTangentForOffset(needle.length)!.position -
      needle.getTangentForOffset(0)!.position;
  return (math.atan2(d.dx, -d.dy) + math.pi * .75) / (math.pi * 1.5);
}

/// Counts how often a descendant's place on the screen is worked out.
class _Measured extends SingleChildRenderObjectWidget {
  const _Measured({super.child});
  @override
  _RenderMeasured createRenderObject(BuildContext context) => _RenderMeasured();
}

class _RenderMeasured extends RenderProxyBox {
  int count = 0;
  @override
  void applyPaintTransform(RenderObject child, Matrix4 transform) {
    count++;
    super.applyPaintTransform(child, transform);
  }
}

/// Lays its child out at two widths in one frame, as some parents do to
/// measure it.
class _TwoPass extends SingleChildRenderObjectWidget {
  const _TwoPass({super.child});
  @override
  RenderProxyBox createRenderObject(BuildContext context) => _RenderTwoPass();
}

class _RenderTwoPass extends RenderProxyBox {
  @override
  void performLayout() {
    child!.layout(constraints.loosen());
    child!.layout(
      BoxConstraints.loose(const Size(100, 400)),
      parentUsesSize: true,
    );
    size = constraints.constrain(child!.size);
  }
}

void main() {
  for (final type in IslandChartType.values) {
    testWidgets('${type.name} waits undrawn with its readings in place, draws '
        'for 800ms and stops ticking', (t) async {
      final semantics = t.ensureSemantics();
      await _update(
        t,
        IslandChart(data: _data(type), entryDuration: Duration.zero),
      );
      await t.pumpAndSettle();
      final finished = '${_drawing(t)}';
      await _update(t, const SizedBox());

      await _update(t, IslandChart(data: _data(type)));
      expect(
        find.semantics.byPredicate((n) {
          return n.label.startsWith(RegExp('到访，|集市，'));
        }),
        findsAtLeast(1),
      );
      final waiting = '${_drawing(t)}';
      expect(waiting, isNot(finished));
      await t.pump();
      expect('${_drawing(t)}', waiting);
      await t.pump(_half);
      expect('${_drawing(t)}', isNot(anyOf(waiting, finished)));
      await t.pump(_ms(399));
      expect('${_drawing(t)}', isNot(finished));
      await t.pump(_ms(1));
      expect('${_drawing(t)}', finished);
      await t.pump(_ms(1));
      expect(_ticking, 0);
      semantics.dispose();
    });
  }

  testWidgets('columns grow from the zero baseline, up and down', (t) async {
    const data = IslandChartData.column(
      min: -20,
      max: 20,
      series: const [
        IslandChartSeries(
          name: '甲',
          data: [
            IslandChartValue(20, color: _a),
            IslandChartValue(-10, color: _b),
          ],
        ),
      ],
    );
    await _start(t, const IslandChart(data: data));
    expect(_drawing(t).filled(_a), isEmpty);
    await t.pump(_half);
    final p = _ease.transform(.5);
    // The plot spans y 28..256, zero at 142.
    final up = _drawing(t).filled(_a).single.bounds;
    final down = _drawing(t).filled(_b).single.bounds;
    expect(up.bottom, closeTo(142, .01));
    expect(up.top, closeTo(142 - 114 * p, .01));
    expect(down.top, closeTo(142, .01));
    expect(down.bottom, closeTo(142 + 57 * p, .01));
    await t.pump(_half);
    final full = _drawing(t).filled(_a).single.bounds;
    expect(full.top, closeTo(28, .01));
    expect(full.width, closeTo(up.width, .01));
  });

  testWidgets('bars grow sideways from the baseline', (t) async {
    await _start(t, IslandChart(data: _data(IslandChartType.bar)));
    await t.pump(_half);
    final half = _drawing(t).filled(_c).single.bounds;
    await t.pump(_half);
    final full = _drawing(t).filled(_c).single.bounds;
    expect(half.left, closeTo(90, .01));
    expect(half.width, closeTo(full.width * _ease.transform(.5), .01));
    expect(half.height, closeTo(full.height, .01));
  });

  for (final type in [IslandChartType.mount, IslandChartType.radar]) {
    testWidgets('${type.name} grows from its base', (t) async {
      await _start(t, IslandChart(data: _data(type)));
      await t.pump(_half);
      final p = _ease.transform(.5);
      final half = _drawing(t).filled(_a).first.bounds;
      await t.pump(_half);
      final full = _drawing(t).filled(_a).first.bounds;
      // Radar marks scale about the dial centre, hills about y 256.
      final origin = type == IslandChartType.radar
          ? Offset(plotSize(t).width / 2, 150)
          : const Offset(0, 256);
      expect(half.top, closeTo(origin.dy + (full.top - origin.dy) * p, .01));
      if (type == IslandChartType.radar) {
        expect(
          half.left,
          closeTo(origin.dx + (full.left - origin.dx) * p, .01),
        );
      } else {
        expect(half.left, closeTo(full.left, .01));
      }
    });
  }

  testWidgets('radar areas grow with their points', (t) async {
    await _start(t, IslandChart(data: _data(IslandChartType.radar)));
    await t.pump(_half);
    final half = _drawing(t).stroked(2.5).single.bounds;
    await t.pump(_half);
    final full = _drawing(t).stroked(2.5).single.bounds;
    expect(half.height, closeTo(full.height * _ease.transform(.5), .01));
  });

  for (final type in [IslandChartType.scatter, IslandChartType.bubble]) {
    testWidgets('${type.name} points grow from their own centre', (t) async {
      await _start(t, IslandChart(data: _data(type)));
      await t.pump(_half);
      final half = _drawing(t).filled(_b).first.bounds;
      await t.pump(_half);
      final full = _drawing(t).filled(_b).first.bounds;
      expect(half.center.dx, closeTo(full.center.dx, .01));
      expect(half.center.dy, closeTo(full.center.dy, .01));
      expect(half.width, closeTo(full.width * _ease.transform(.5), .01));
      expect(half.height, closeTo(full.height * _ease.transform(.5), .01));
    });
  }

  testWidgets('lines are uncovered from the left, the axes stay', (t) async {
    await _start(t, IslandChart(data: _data(IslandChartType.line)));
    final axes = _drawing(t).labels.length;
    expect(axes, greaterThan(0));
    expect(_drawing(t).stroked(3), isEmpty);
    await t.pump(_half);
    final line = _drawing(t).stroked(3).single;
    // Its points are only uncovered, they do not grow as scatter points do.
    expect(_drawing(t).filled(_a).last.transform, Matrix4.identity());
    expect(
      line.clips.single.getBounds(),
      rectMoreOrLessEquals(
        Rect.fromLTWH(0, 0, plotSize(t).width * _ease.transform(.5), 300),
        epsilon: .01,
      ),
    );
    expect(_drawing(t).labels, hasLength(axes));
    expect(_drawing(t).labels.first.clips, isEmpty);
    await t.pump(_half);
    expect(_drawing(t).stroked(3).single.clips, isEmpty);
  });

  testWidgets('volume and moving average are uncovered with their candles; '
      'reduced motion shows them at once', (t) async {
    Widget chart() => IslandChart(
      key: UniqueKey(),
      initialCandleFeatures: IslandChartCandleFeature.values.toSet(),
      data: IslandChartData.candle(
        series: [
          IslandChartCandleSeries(
            name: '果价',
            color: _a,
            data: [
              for (var i = 0; i < 7; i++)
                IslandChartCandle(
                  open: 10,
                  close: 12.0 + i,
                  low: 8,
                  high: 20,
                  volume: 100,
                ),
            ],
          ),
        ],
      ),
    );
    final average = ChartColors.light.movingAverage.toARGB32();
    // The key above the plot is a line too; it has no clip.
    List<_Drawn> averages() => [
      for (final s in _drawing(t).stroked(2))
        if (s.paint.color.toARGB32() == average && s.bounds.height > 0) s,
    ];
    await _start(t, chart());
    expect(averages(), isEmpty);
    expect(_drawing(t).filled(_a), isEmpty);
    await t.pump(_half);
    final wipe = Rect.fromLTWH(
      0,
      0,
      plotSize(t).width * _ease.transform(.5),
      300,
    );
    // Seven candles and seven volumes.
    expect(_drawing(t).filled(_a), hasLength(14));
    for (final shape in [averages().single, ..._drawing(t).filled(_a)]) {
      expect(
        shape.clips.single.getBounds(),
        rectMoreOrLessEquals(wipe, epsilon: .01),
      );
    }
    await t.pump(_half);
    expect(averages().single.clips, isEmpty);
    await t.pumpAndSettle();
    expect(t.hasRunningAnimations, isFalse);

    await t.pumpWidget(_host(chart(), reduced: true));
    await t.pump();
    expect(averages().single.clips, isEmpty);
    expect(_drawing(t).filled(_a), hasLength(14));
    await t.tap(find.text('绘制趋势线'));
    await t.pump();
    await t.pump();
    expect(find.bySemanticsLabel(RegExp('^选择起点')), findsOneWidget);
    expect(t.hasRunningAnimations, isFalse);
  });

  testWidgets('pies are uncovered clockwise from twelve o\'clock, outer '
      'labels included, the ring total stays', (t) async {
    await _start(
      t,
      IslandChart(data: _data(IslandChartType.ring), showLabels: true),
    );
    expect(_drawing(t).labels, hasLength(2));
    await t.pump(_half);
    final drawing = _drawing(t);
    final w = plotSize(t).width;
    final sweep = drawing.filled(_a).single.clips.single;
    final edge = math.pi * 2 * _ease.transform(.5);
    // The far corner of the plot is inside once its angle is passed.
    for (final radius in [10.0, 120.0, Offset(w / 2, 150).distance * .98]) {
      for (final (angle, shown) in [
        (.02, true),
        (edge - .02, true),
        (edge + .02, false),
        (math.pi * 2 - .02, false),
      ]) {
        expect(
          sweep.contains(
            Offset(
              w / 2 + radius * math.sin(angle),
              150 - radius * math.cos(angle),
            ),
          ),
          shown,
          reason: 'radius $radius angle $angle',
        );
      }
    }
    expect(drawing.labels, hasLength(5));
    expect(drawing.labels.take(2).expand((l) => l.clips), isEmpty);
    expect(drawing.labels.last.clips, hasLength(1));
  });

  testWidgets('funnel stages follow one another and grow downwards; their '
      'text is readable throughout', (t) async {
    await _start(t, IslandChart(data: _data(IslandChartType.funnel)));
    expect(_drawing(t).labels, hasLength(3));
    expect(_drawing(t).layers, isEmpty);
    await t.pump(_half);
    final half = _drawing(t);
    await t.pump(_half);
    final full = _drawing(t);
    // Each stage takes 0.7 of the time; the last starts 0.3 in.
    for (final (color, delay) in [(_a, 0.0), (_b, .15), (_c, .3)]) {
      final from = half.filled(color).single.bounds;
      final to = full.filled(color).single.bounds;
      expect(from.top, closeTo(to.top, .01));
      expect(from.width, closeTo(to.width, .01));
      expect(
        from.height,
        closeTo(to.height * _ease.transform((.5 - delay) / .7), .01),
      );
    }
  });

  testWidgets('words grow in turn from .55 of their size, opaque', (t) async {
    await _start(t, IslandChart(data: _data(IslandChartType.word)));
    expect(_drawing(t).layers, isEmpty);
    List<double> sizes() => [
      for (final label in _drawing(t).labels) label.transform.storage[0],
    ];
    expect(sizes(), everyElement(closeTo(.55, 1e-9)));
    await t.pump(_half);
    final now = sizes();
    for (final (i, delay) in [0.0, .15, .3].indexed) {
      final p = _ease.transform((.5 - delay) / .7);
      expect(now[i], closeTo(.55 + .45 * p, 1e-6));
    }
    // About the word's own centre, which is the middle of its paragraph box.
    final first = _drawing(t).labels.first;
    final word = t.getSemantics(find.bySemanticsLabel('到访，广场，36'));
    expect(word, isNotNull);
    final centre = markRect(t, '到访，广场，36').center;
    final moved = MatrixUtils.transformPoint(first.transform, centre);
    expect(moved.dx, closeTo(centre.dx, .01));
    expect(moved.dy, closeTo(centre.dy, .01));
    await t.pump(_half);
    expect(sizes(), everyElement(1));
  });

  testWidgets('map regions take their colour in turn from the border tone; '
      'their names are readable throughout', (t) async {
    await _start(
      t,
      IslandChart(data: _data(IslandChartType.map), showLabels: true),
    );
    List<Color> fills() => [
      for (final s in _drawing(t).shapes)
        if (s.paint.style == PaintingStyle.fill) s.paint.color,
    ];
    expect(_drawing(t).labels, hasLength(2));
    expect(_drawing(t).layers, isEmpty);
    const blank = Color(0xffe8e2d6);
    expect(
      [for (final fill in fills()) fill.toARGB32()],
      [blank.toARGB32(), blank.toARGB32()],
    );

    await t.pump(_half);
    final half = fills();
    await t.pump(_half);
    final full = fills();
    for (final (i, delay) in [0.0, .3].indexed) {
      final p = _ease.transform((.5 - delay) / .7);
      expect(half[i].r, closeTo(blank.r + (full[i].r - blank.r) * p, 1e-6));
      expect(half[i].a, closeTo(1 + (full[i].a - 1) * p, 1e-6));
    }
    expect(full.first.withValues(alpha: 1).toARGB32(), _a.toARGB32());
  });

  testWidgets('value labels are readable from the first frame', (t) async {
    for (final type in [IslandChartType.column, IslandChartType.scatter]) {
      await _update(t, const SizedBox());
      await _update(
        t,
        IslandChart(data: _data(type), showLabels: true, showAxes: false),
      );
      final waiting = _drawing(t);
      expect(waiting.labels, hasLength(3));
      expect(waiting.layers, isEmpty);
      await t.pumpAndSettle();
      expect('${_drawing(t).labels}', '${waiting.labels}');
    }
  });

  testWidgets('an active reading casts its shadow from the grown part only', (
    t,
  ) async {
    await _start(t, IslandChart(data: _data(IslandChartType.column)));
    final g = await mouse(t);
    await g.moveTo(plotPoint(t, markRect(t, '到访，广场，36').center));
    await t.pump();
    await t.pump(_half);

    final drawing = _drawing(t);
    final shadow = drawing.shapes.singleWhere(
      (s) => s.paint.maskFilter != null,
    );
    expect(
      shadow.bounds.height,
      closeTo(drawing.filled(_c).single.bounds.height, .01),
    );
  });

  testWidgets('a chart below the viewport waits without ticking, plays when '
      'first shown and never again', (t) async {
    final scroll = ScrollController();
    addTearDown(scroll.dispose);
    Widget page(IslandChartData data, {bool loading = false}) =>
        _below(IslandChart(data: data, loading: loading), scroll);
    const none = IslandChartData.column(series: const []);
    final data = _data(IslandChartType.column);
    await t.pumpWidget(page(none, loading: true));
    await t.pumpWidget(page(none));
    await t.pumpWidget(page(data));
    await t.pump(_ms(1));
    expect(_ticking, 0);
    await t.pump(const Duration(seconds: 2));
    expect(_drawing(t).filled(_a), isEmpty);
    expect(_ticking, 0);

    scroll.jumpTo(900);
    await t.pump();
    await t.pump();
    await t.pump(_half);
    final half = _drawing(t).filled(_c).single.bounds.height;
    await t.pump(_half);
    final full = _drawing(t).filled(_c).single.bounds.height;
    expect(half, closeTo(full * _ease.transform(.5), .01));
    await t.pump(_ms(1));
    expect(_ticking, 0);

    for (final offset in [0.0, 900.0]) {
      scroll.jumpTo(offset);
      await t.pump();
      await t.pump(_ms(1));
      expect(_ticking, 0);
      expect(_drawing(t).filled(_c).single.bounds.height, full);
    }
    await t.pumpWidget(
      page(
        const IslandChartData.column(
          series: [
            IslandChartSeries(
              name: '到访',
              data: [IslandChartValue(20, color: _a)],
            ),
          ],
        ),
      ),
    );
    await t.pump(_ms(1));
    expect(_ticking, 0);
    expect(_drawing(t).filled(_a).single.bounds.height, closeTo(228, .01));
  });

  testWidgets('data that leaves before the chart was shown keeps the drawing '
      'for the data that follows', (t) async {
    final scroll = ScrollController();
    addTearDown(scroll.dispose);
    Widget page(IslandChartData data) =>
        _below(IslandChart(data: data), scroll);
    await t.pumpWidget(page(_data(IslandChartType.column)));
    await t.pumpWidget(page(const IslandChartData.column(series: [])));
    scroll.jumpTo(900);
    await t.pump();
    await t.pump(const Duration(seconds: 2));
    expect(_ticking, 0);
    await t.pumpWidget(page(_data(IslandChartType.column)));
    await t.pump();
    expect(_drawing(t).filled(_a), isEmpty);
    expect(_ticking, 1);
    await t.pumpAndSettle();
    expect(_drawing(t).filled(_a), hasLength(1));
  });

  testWidgets('scrolled away while drawing, the chart is complete and stops '
      'ticking', (t) async {
    final scroll = ScrollController(initialScrollOffset: 900);
    addTearDown(scroll.dispose);
    await t.pumpWidget(
      _below(IslandChart(data: _data(IslandChartType.column)), scroll),
    );
    await t.pump();
    await t.pump(_half);
    expect(_ticking, 1);
    scroll.jumpTo(0);
    await t.pump();
    await t.pump(_ms(1));
    expect(_ticking, 0);
    expect(_drawing(t).filled(_c).single.bounds.height, closeTo(205.2, .01));
  });

  testWidgets('a legend change or a resize does not repeat the drawing; '
      'another kind, another chart and the end of loading do', (t) async {
    await _start(t, IslandChart(data: _data(IslandChartType.line)));
    await t.pumpAndSettle();
    await t.tap(find.text('到访'));
    await t.pumpAndSettle();
    await t.tap(find.text('恢复全部图例'));
    await t.pump();
    expect(_drawing(t).stroked(3).single.clips, isEmpty);
    await t.pumpAndSettle();
    await t.pumpWidget(
      _host(IslandChart(data: _data(IslandChartType.line)), width: 400),
    );
    expect(_drawing(t).stroked(3).single.clips, isEmpty);

    await _update(t, IslandChart(data: _data(IslandChartType.bar)));
    expect(_drawing(t).filled(_a), isEmpty);
    await t.pumpAndSettle();
    expect(_drawing(t).filled(_a), hasLength(1));
    await _update(
      t,
      IslandChart(key: UniqueKey(), data: _data(IslandChartType.bar)),
    );
    expect(_drawing(t).filled(_a), isEmpty);
    await t.pumpAndSettle();
    await _update(
      t,
      IslandChart(data: _data(IslandChartType.bar), loading: true),
    );
    await _update(t, IslandChart(data: _data(IslandChartType.bar)));
    expect(_drawing(t).filled(_a), isEmpty);
    await t.pumpAndSettle();
  });

  for (final (name, chart, reduced) in [
    (
      'animated: false',
      IslandChart(
        data: _data(IslandChartType.column),
        animated: false,
        entryDuration: _ms(1800),
      ),
      false,
    ),
    (
      'entryDuration zero',
      IslandChart(
        data: _data(IslandChartType.line),
        entryDuration: Duration.zero,
      ),
      false,
    ),
    ('gauge duration zero', _gauge(60, needle: Duration.zero), false),
    ('arc duration zero', _arcs([60], arc: Duration.zero), false),
    (
      'entryDuration zero over a gauge duration',
      _gauge(60, entry: Duration.zero, needle: _ms(900)),
      false,
    ),
    (
      'reduced motion',
      IslandChart(
        data: _data(IslandChartType.column),
        entryDuration: _ms(1800),
      ),
      true,
    ),
  ]) {
    testWidgets('$name paints the finished chart in the first frame', (
      t,
    ) async {
      await _update(t, chart, reduced: reduced);
      final first = '${_drawing(t)}';
      await t.pump(_ms(1));
      expect(_ticking, 0);
      await t.pump(const Duration(seconds: 2));
      expect('${_drawing(t)}', first);
      expect(_drawing(t).labels, isNotEmpty);
      expect(
        _drawing(t).shapes.where(
          (s) => s.filled(_a) || s.paint.color.toARGB32() == _a.toARGB32(),
        ),
        isNotEmpty,
      );
    });
  }

  testWidgets('reduced motion or animated: false completes a running drawing '
      'and needle', (t) async {
    final data = _data(IslandChartType.column);
    for (final reduced in [true, false]) {
      await _update(t, const SizedBox());
      await _start(t, IslandChart(data: data));
      await t.pump(_half);
      await _update(
        t,
        IslandChart(data: data, animated: reduced),
        reduced: reduced,
      );
      expect(_drawing(t).filled(_c).single.bounds.height, closeTo(205.2, .01));
      await t.pump(_ms(1));
      expect(_ticking, 0);
    }
    await _update(t, _gauge(20));
    await t.pumpAndSettle();
    await _update(t, _gauge(80));
    await t.pump();
    await t.pump(_ms(100));
    await _update(t, _gauge(80), reduced: true);
    expect(_needle(t), closeTo(.8, 1e-6));
    await t.pump(_ms(1));
    expect(_ticking, 0);
  });

  testWidgets('focus or a press completes the drawing, hover does not', (
    t,
  ) async {
    final data = _data(IslandChartType.column);
    double height() => _drawing(t).filled(_c).firstOrNull?.bounds.height ?? 0;
    await _start(t, IslandChart(data: data));
    await t.pump(_half);
    final g = await mouse(t);
    await g.moveTo(plotPoint(t, markRect(t, '到访，海岸，24').center));
    await t.pump();
    expect(height(), lessThan(200));
    await t.sendKeyEvent(LogicalKeyboardKey.tab);
    await t.pump();
    expect(height(), closeTo(205.2, .01));

    await _update(t, const SizedBox());
    final events = <IslandChartDataEvent>[];
    await _start(t, IslandChart(data: data, onDataActivate: events.add));
    await t.pump(_half);
    final press = await t.startGesture(
      plotPoint(t, markRect(t, '到访，海岸，24').center),
    );
    await t.pump();
    expect(height(), closeTo(205.2, .01));
    await press.up();
    await t.pumpAndSettle();
    expect(events.single.value, 24);
  });

  testWidgets('a press on a chart without data leaves its drawing to come', (
    t,
  ) async {
    await _update(t, const IslandChart(data: IslandChartData.line(series: [])));
    await t.pumpAndSettle();
    await t.tapAt(plotPoint(t, const Offset(4, 4)));
    await t.pumpAndSettle();
    await _update(t, IslandChart(data: _data(IslandChartType.line)));
    expect(_drawing(t).stroked(3), isEmpty);
    await t.pumpAndSettle();
  });

  for (final (min, max, start) in [
    (-25.0, 75.0, .25),
    (-80.0, -20.0, 1.0),
    (10.0, 30.0, 0.0),
  ]) {
    testWidgets('needle and gauge arc set out from zero on $min..$max', (
      t,
    ) async {
      await _start(t, _gauge((min + max) / 2, min: min, max: max));
      expect(_needle(t), closeTo(start, 1e-6));
      expect(_arc(t), closeTo(start, 1e-3));
      await t.pump(_half);
      final at = start + (.5 - start) * _ease.transform(.5);
      expect(_needle(t), closeTo(at, 1e-6));
      expect(_arc(t), closeTo(at, 1e-3));
      await t.pump(_half);
      expect(_needle(t), closeTo(.5, 1e-6));
      expect(_arc(t), closeTo(.5, 1e-3));
    });
  }

  testWidgets('a new reading turns the needle and its arc for 350ms from '
      'where they are, while the text reads it at once', (t) async {
    final semantics = t.ensureSemantics();
    await _update(t, _gauge(-10));
    await t.pumpAndSettle();
    await semanticTap(t, '转速，1，-10');
    expect(_needle(t), closeTo(0, 1e-6));
    expect(_arc(t), 0);
    await _update(t, _gauge(125));
    expect(find.text('125'), findsOneWidget);
    expect(_needle(t), closeTo(0, 1e-6));
    await t.pump();
    await t.pump(_ms(175));
    final half = _ease.transform(.5);
    expect(_needle(t), closeTo(half, 1e-6));
    expect(_arc(t), closeTo(half, 1e-3));
    await _update(t, _gauge(50));
    expect(_needle(t), closeTo(half, 1e-6), reason: 'no jump on reversal');
    await t.pump();
    await t.pump(_ms(175));
    expect(_needle(t), closeTo(half + (.5 - half) * half, 1e-6));
    await t.pump(_ms(174));
    expect(_needle(t), isNot(closeTo(.5, 1e-9)));
    await t.pump(_ms(1));
    expect(_needle(t), closeTo(.5, 1e-9));
    await t.pump(_ms(1));
    expect(_ticking, 0);
    semantics.dispose();
  });

  testWidgets('arcs fill from an empty track, move on their own reading and '
      'vanish at zero', (t) async {
    await _start(t, _arcs([40, 60]));
    expect(_arc(t), 0);
    expect(_arc(t, _b), 0);
    await t.pump(_half);
    expect(_arc(t), closeTo(.4 * _ease.transform(.5), 1e-3));
    await t.pumpAndSettle();
    await _update(t, _arcs([0, 60]));
    await t.pump();
    await t.pump(_ms(175));
    expect(_arc(t), closeTo(.4 * (1 - _ease.transform(.5)), 1e-3));
    expect(_arc(t, _b), closeTo(.6, 1e-3));
    await t.pump(_ms(175));
    expect(_arc(t), 0);
    // An arc that joins shows its reading at once, as a new SVG node does.
    await _update(t, _arcs([0]));
    await t.pumpAndSettle();
    await _update(t, _arcs([0, 70]));
    expect(_arc(t, _b), closeTo(.7, 1e-3));
    // Nothing travels, so no clock runs for it or for the arc that left.
    await t.pump();
    expect(_ticking, 0);
    await _update(t, _arcs([0]));
    await t.pump();
    expect(_ticking, 0);
  });

  testWidgets('a reading that changes during the drawing goes on as an '
      'update; the same reading does not disturb it', (t) async {
    for (final chart in [
      (double v) => _gauge(v, entry: _ms(1800)),
      (double v) => _arcs([v], entry: _ms(1800)),
    ]) {
      await _update(t, const SizedBox());
      await _start(t, chart(25));
      await t.pump(_ms(900));
      final half = _ease.transform(.5);
      expect(_arc(t), closeTo(.25 * half, 1e-3));
      await _update(t, chart(25));
      await t.pump(_ms(450));
      final later = .25 * _ease.transform(.75);
      expect(_arc(t), closeTo(later, 1e-3));
      await _update(t, chart(78));
      await t.pump();
      await t.pump(_ms(175));
      expect(_arc(t), closeTo(later + (.78 - later) * half, 1e-3));
      await t.pump(_ms(175));
      expect(_arc(t), closeTo(.78, 1e-3));
      await t.pump(_ms(1));
      expect(_ticking, 0);
    }
  });

  testWidgets('a reading that changes before the chart was shown is the one '
      'its drawing goes to', (t) async {
    final scroll = ScrollController();
    addTearDown(scroll.dispose);
    await t.pumpWidget(_below(_gauge(25), scroll));
    await t.pumpWidget(_below(_gauge(60), scroll));
    await t.pump(const Duration(seconds: 1));
    expect(_needle(t), closeTo(0, 1e-6));
    scroll.jumpTo(900);
    await t.pump();
    await t.pump();
    await t.pump(_half);
    expect(_needle(t), closeTo(.6 * _ease.transform(.5), 1e-6));
    await t.pumpAndSettle();
  });

  testWidgets('a reading that changes out of sight is shown without ticking', (
    t,
  ) async {
    final scroll = ScrollController(initialScrollOffset: 900);
    addTearDown(scroll.dispose);
    await t.pumpWidget(_below(_gauge(25), scroll));
    await t.pumpAndSettle();
    scroll.jumpTo(0);
    await t.pump();
    await t.pumpWidget(_below(_gauge(75), scroll));
    expect(_ticking, 0);
    await t.pump(_ms(1));
    expect(_ticking, 0);
    expect(_needle(t), closeTo(.75, 1e-6));
  });

  for (final (name, chart, entry, update) in [
    ('defaults', (double v) => _gauge(v), 800, 350),
    ('a gauge duration', (double v) => _gauge(v, needle: _ms(500)), 500, 500),
    ('an arc duration', (double v) => _arcs([v], arc: _ms(500)), 500, 500),
    (
      'both durations',
      (double v) => _gauge(v, entry: _ms(1200), needle: _ms(500)),
      1200,
      500,
    ),
    (
      'the arc duration on a gauge',
      (double v) => _gauge(v, arc: Duration.zero),
      800,
      350,
    ),
    (
      'the gauge duration on arcs',
      (double v) => _arcs([v], needle: Duration.zero),
      800,
      350,
    ),
    (
      'a drawing without updates',
      (double v) => _gauge(v, entry: _ms(1200), needle: Duration.zero),
      1200,
      0,
    ),
    (
      'updates without a drawing',
      (double v) => _gauge(v, entry: Duration.zero, needle: _ms(500)),
      0,
      500,
    ),
  ]) {
    testWidgets('$name: ${entry}ms to draw, ${update}ms to update', (t) async {
      Future<void> takes(int ms, double to) async {
        await t.pump();
        if (ms > 0) {
          await t.pump(_ms(ms - 1));
          expect(_ticking, 1);
          await t.pump(_ms(1));
        }
        expect(_arc(t), closeTo(to, 1e-3));
        await t.pump(_ms(1));
        expect(_ticking, 0);
      }

      await _update(t, chart(20));
      await takes(entry, .2);
      await _update(t, chart(80));
      await takes(update, .8);
    });
  }

  testWidgets('a rebuild without a change paints nothing again', (t) async {
    final data = _data(IslandChartType.gauge);
    for (final animated in [true, false]) {
      IslandChart chart() => IslandChart(data: data, animated: animated);
      await _update(t, chart());
      await t.pumpAndSettle();
      await t.pumpWidget(_host(chart()), phase: EnginePhase.layout);
      expect(t.renderObject(chartCanvas).debugNeedsPaint, isFalse);
      await t.pump();
    }
  });

  testWidgets('every step of a drawing, a needle and a hover repaints the '
      'plot', (t) async {
    bool dirty() => t.renderObject(chartCanvas).debugNeedsPaint;
    await _start(t, _gauge(20));
    await t.pump(_half, EnginePhase.layout);
    expect(dirty(), isTrue);
    await t.pumpAndSettle();
    await _update(t, _gauge(80));
    await t.pump();
    expect(dirty(), isFalse);
    await t.pump(_ms(100), EnginePhase.layout);
    expect(dirty(), isTrue);
    await t.pumpAndSettle();
    final g = await mouse(t);
    await _update(t, IslandChart(data: _data(IslandChartType.column)));
    await t.pumpAndSettle();
    await g.moveTo(plotPoint(t, markRect(t, '到访，广场，36').center));
    await t.pump();
    await t.pump();
    expect(dirty(), isFalse);
    await t.pump(_ms(100), EnginePhase.layout);
    expect(dirty(), isTrue);
    await t.pumpAndSettle();
  });

  testWidgets('rebuilds during the drawing do not hold it up', (t) async {
    await _start(t, IslandChart(data: _data(IslandChartType.column)));
    for (var i = 0; i < 8; i++) {
      await _update(t, IslandChart(data: _data(IslandChartType.column)));
      await t.pump(_ms(100));
    }
    expect(_drawing(t).filled(_c).single.bounds.height, closeTo(205.2, .01));
  });

  testWidgets('a press does not cut a needle transition short', (t) async {
    await _update(t, _gauge(20));
    await t.pumpAndSettle();
    await _update(t, _gauge(80));
    await t.pump();
    await t.pump(_ms(175));
    await t.tapAt(plotPoint(t, const Offset(4, 4)));
    await t.pump();
    expect(_needle(t), closeTo(.2 + .6 * _ease.transform(.5), 1e-6));
    await t.pumpAndSettle();
  });

  testWidgets('arcs fill from an empty track on a scale below zero too', (
    t,
  ) async {
    await _start(
      t,
      const IslandChart(
        data: IslandChartData.arcbar(
          min: -50,
          max: 50,
          series: [
            IslandChartSeries(
              name: '水位',
              data: [IslandChartValue(25, color: _a)],
            ),
          ],
        ),
      ),
    );
    expect(_arc(t), 0);
    await t.pumpAndSettle();
    expect(_arc(t), closeTo(.75, 1e-3));
  });

  testWidgets('words left out still count in the stagger, as in the '
      'reference', (t) async {
    await _start(
      t,
      IslandChart(
        data: IslandChartData.word(
          series: IslandChartSeries.values('词', const [36, 24, 0]),
        ),
      ),
    );
    await t.pump(_half);
    final p = _ease.transform((.5 - .15) / .7);
    expect(
      _drawing(t).labels[1].transform.storage[0],
      closeTo(.55 + .45 * p, 1e-6),
    );
    await t.pumpAndSettle();
  });

  testWidgets('a map region without data has its colour from the start', (
    t,
  ) async {
    await _start(
      t,
      IslandChart(
        data: IslandChartData.map(
          series: const IslandChartSeries(
            name: '到访',
            data: [IslandChartValue(12, name: '果园', color: _a)],
          ),
          regions: _regions,
        ),
      ),
    );
    expect(_drawing(t).filled(const Color(0xffeae2ce)), hasLength(1));
    await t.pumpAndSettle();
  });

  testWidgets('a settled chart is no longer measured', (t) async {
    await _update(t, _Measured(child: _gauge(20)));
    await t.pumpAndSettle();
    final measured = t.renderObject<_RenderMeasured>(find.byType(_Measured));
    expect(measured.count, greaterThan(0));
    measured.count = 0;
    for (var i = 0; i < 3; i++) {
      t.binding.scheduleFrame();
      await t.pump();
    }
    expect(measured.count, 0);
  });

  testWidgets('a chart a two-pass layout drops in the frame that built it '
      'starts nothing', (t) async {
    await _update(
      t,
      _TwoPass(
        child: LayoutBuilder(
          builder: (context, constraints) => constraints.maxWidth > 200
              ? _gauge(20)
              : const SizedBox(width: 100, height: 100),
        ),
      ),
    );
    expect(find.byType(IslandChart), findsNothing);
    expect(t.takeException(), isNull);
    await t.pump();
    expect(_ticking, 0);
  });

  test('focus outlines compare by value', () {
    FocusOutline outline({
      OutlinedBorder shape = const StadiumBorder(),
      Color color = _a,
      Color? backing,
      double width = 2,
      double offset = 1,
    }) => FocusOutline(
      shape,
      color,
      backingColor: backing,
      width: width,
      offset: offset,
    );
    expect(outline(), outline());
    expect(outline().hashCode, outline().hashCode);
    for (final other in [
      outline(shape: const CircleBorder()),
      outline(color: _b),
      outline(backing: _b),
      outline(width: 3),
      outline(offset: 3),
    ]) {
      expect(other, isNot(outline()));
    }
  });

  final negativeDuration = isAssertionError.having(
    (e) => e.message,
    'message',
    contains('must not be negative'),
  );

  testWidgets('negative durations are rejected', (t) async {
    final negative = _ms(-1);
    for (final chart in [
      _gauge(1, entry: negative),
      _gauge(1, needle: negative),
      _gauge(1, arc: negative),
    ]) {
      await _update(t, const SizedBox());
      await _update(t, chart);
      expect(t.takeException(), negativeDuration);
    }
  });

  testWidgets('a duration that turns negative is rejected', (t) async {
    await _update(t, _gauge(1));
    await _update(t, _gauge(1, entry: _ms(-1)));
    expect(t.takeException(), negativeDuration);
  });

  testWidgets('a chart removed before or during its drawing leaves nothing '
      'running', (t) async {
    for (final frames in [0, 2]) {
      await _update(t, IslandChart(data: _data(IslandChartType.pie)));
      for (var i = 0; i < frames; i++) {
        await t.pump(_ms(50));
      }
      await _update(t, const SizedBox());
      await t.pump(_ms(1));
      expect(_ticking, 0);
      expect(t.takeException(), isNull);
    }
  });
}
